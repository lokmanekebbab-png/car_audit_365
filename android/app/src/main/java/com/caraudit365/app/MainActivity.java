package com.caraudit365.app;

import android.Manifest;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.MediaRecorder;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodChannel;

/**
 * Canal "caraudit/safety" : appels d'urgence (composeur), SMS et partage
 * pré-remplis, position GPS. Canal "caraudit/accel" : accéléromètre pour la
 * détection de chute. Seule exception : l'alerte au contact d'urgence,
 * envoyée par SMS sans réponse après un choc, si l'utilisateur l'a activée.
 */
public class MainActivity extends FlutterActivity {
    private static final String SAFETY = "caraudit/safety";
    private static final String ACCEL = "caraudit/accel";
    private static final int REQ_LOCATION = 4210;
    private static final int REQ_NOTIF = 4211;
    private static final int REQ_SOS = 4212;
    private static final int REQ_MIC = 4214;
    private static final int REQ_ENGINE_MIC = 4215;
    private MethodChannel.Result pendingEngineMic;
    private int pendingEngineSeconds;
    private final EngineRecorder engineRecorder = new EngineRecorder();
    private MethodChannel.Result pendingMic;
    private MediaRecorder recorder;
    private File recFile;
    private long recStartedAt;
    private MediaPlayer voicePlayer;
    private static final long FRESH_MS = 2 * 60 * 1000;
    private static final long FIX_TIMEOUT_MS = 12000;

    private MethodChannel.Result pendingLocation;
    private MethodChannel.Result pendingCapture;
    private File captureFile;
    private static final int REQ_CAPTURE = 4212;
    private static final int REQ_CAPTURE_PERM = 4213;
    private boolean captureVideo;
    private int captureMaxSeconds;
    private MethodChannel.Result pendingSos;
    private MethodChannel safetyChannel;
    private boolean resumed;
    private static java.lang.ref.WeakReference<MainActivity> current;

    /**
     * Choc détecté par le service : si l'application est à l'écran, elle
     * affiche elle-même « Tout va bien ? ». Renvoie false sinon.
     */
    static boolean deliverFall(boolean test) {
        MainActivity a = current == null ? null : current.get();
        if (a == null || !a.resumed || a.safetyChannel == null) return false;
        Map<String, Object> args = new HashMap<>();
        args.put("test", test);
        a.safetyChannel.invokeMethod("fallDetected", args);
        return true;
    }

    @Override
    protected void onResume() {
        super.onResume();
        resumed = true;
        current = new java.lang.ref.WeakReference<>(this);
        // Relance la surveillance (ex. après un redémarrage du téléphone).
        SosMonitorService.start(this);
    }

    @Override
    protected void onPause() {
        resumed = false;
        super.onPause();
    }
    private SensorEventListener accelListener;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        createPushChannels();
        safetyChannel = new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), SAFETY);
        safetyChannel.setMethodCallHandler((call, result) -> {
                    switch (call.method) {
                        case "dial":
                            result.success(start(new Intent(Intent.ACTION_DIAL,
                                    Uri.parse("tel:" + call.argument("number")))));
                            break;
                        case "sms": {
                            String to = call.argument("number");
                            Intent i = new Intent(Intent.ACTION_SENDTO,
                                    Uri.parse("smsto:" + (to == null ? "" : to)));
                            i.putExtra("sms_body", (String) call.argument("body"));
                            result.success(start(i));
                            break;
                        }
                        case "share": {
                            Intent i = sendIntent((String) call.argument("text"),
                                    call.argument("files"));
                            result.success(start(Intent.createChooser(i, null)));
                            break;
                        }
                        case "whatsapp":
                            result.success(whatsapp((String) call.argument("text"),
                                    call.argument("files")));
                            break;
                        case "openMedia": {
                            // Ouvre une vidéo/photo privée du carnet : copie en cache/media.
                            byte[] data = call.argument("bytes");
                            String name = call.argument("name");
                            String mime = call.argument("mime");
                            boolean ok = false;
                            if (data != null && name != null && name.matches("[A-Za-z0-9_.-]{1,80}")) {
                                try {
                                    File dir = new File(getCacheDir(), "media");
                                    dir.mkdirs();
                                    File f = new File(dir, name);
                                    try (OutputStream o = new FileOutputStream(f)) { o.write(data); }
                                    Uri uri = FileProvider.getUriForFile(this,
                                            getPackageName() + ".incident", f);
                                    Intent v = new Intent(Intent.ACTION_VIEW);
                                    v.setDataAndType(uri, mime == null ? "*/*" : mime);
                                    v.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                                    ok = start(v);
                                } catch (IOException e) {
                                    ok = false;
                                }
                            }
                            result.success(ok);
                            break;
                        }
                        case "videoInfo": {
                            // Reels : durée + image d'aperçu (JPEG) d'une vidéo locale.
                            final String path = call.argument("path");
                            new Thread(() -> {
                                final Map<String, Object> out = videoInfo(path);
                                runOnUiThread(() -> result.success(out));
                            }).start();
                            break;
                        }
                        case "pickFile": {
                            if (pendingFile != null) pendingFile.success(null);
                            pendingFile = result;
                            Intent pick = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                            pick.addCategory(Intent.CATEGORY_OPENABLE);
                            String mime = call.argument("mime");
                            pick.setType(mime == null ? "application/pdf" : mime);
                            try {
                                startActivityForResult(pick, REQ_FILE);
                            } catch (ActivityNotFoundException e) {
                                pendingFile = null;
                                result.success(null);
                            }
                            break;
                        }
                        case "ringStart":
                            ringStart(Boolean.TRUE.equals(call.argument("incoming")));
                            result.success(null);
                            break;
                        case "fullScreenAllowed": {
                            boolean ok = true;
                            if (Build.VERSION.SDK_INT >= 34) {
                                android.app.NotificationManager nm = (android.app.NotificationManager)
                                        getSystemService(Context.NOTIFICATION_SERVICE);
                                ok = nm == null || nm.canUseFullScreenIntent();
                            }
                            result.success(ok);
                            break;
                        }
                        case "openFullScreenSettings":
                            if (Build.VERSION.SDK_INT >= 34) {
                                result.success(start(new Intent(
                                        android.provider.Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                                        Uri.parse("package:" + getPackageName()))));
                            } else {
                                result.success(false);
                            }
                            break;
                        case "callEnded":
                            callActive = false;
                            ringStop();
                            showOverLock(false);
                            result.success(null);
                            break;
                        case "ringStop":
                            ringStop();
                            result.success(null);
                            break;
                        case "jingle":
                            playJingle();
                            result.success(null);
                            break;
                        case "openUrl": {
                            String u = call.argument("url");
                            result.success(u != null && (u.startsWith("https://") || u.startsWith("tel:"))
                                    && start(new Intent(Intent.ACTION_VIEW, Uri.parse(u))));
                            break;
                        }
                        case "recStart":
                            recStart(result);
                            break;
                        case "engineRecStart": {
                            // Son du moteur pour le diagnostic IA (WAV 16 kHz).
                            Integer max = call.argument("maxSeconds");
                            engineRecStart(max == null ? 30 : max, result);
                            break;
                        }
                        case "engineRecStop": {
                            Boolean cancel = call.argument("cancel");
                            result.success(engineRecorder.stop(cancel != null && cancel));
                            break;
                        }
                        case "engineRecLevel": {
                            Map<String, Object> m = new HashMap<>();
                            m.put("level", engineRecorder.level());
                            m.put("running", engineRecorder.isRunning());
                            result.success(m);
                            break;
                        }
                        case "recStop":
                            result.success(recStop(false));
                            break;
                        case "recCancel":
                            recStop(true);
                            result.success(true);
                            break;
                        case "playAudio":
                            result.success(playAudio((byte[]) call.argument("bytes")));
                            break;
                        case "stopAudio":
                            stopAudio();
                            result.success(true);
                            break;
                        case "location":
                            location(result);
                            break;
                        case "sosPermissions":
                            sosPermissions(Boolean.TRUE.equals(call.argument("sms")),
                                    Boolean.TRUE.equals(call.argument("camera")), result);
                            break;
                        case "sendSms":
                            result.success(sendSms((String) call.argument("number"),
                                    (String) call.argument("body")));
                            break;
                        case "capturePhotos":
                            SosCamera.captureBoth(this, result::success);
                            break;
                        case "sosConfigure": {
                            // Réglages de l'alerte appli fermée (service Android).
                            boolean bg = Boolean.TRUE.equals(call.argument("background"));
                            getSharedPreferences(SosSender.PREFS, MODE_PRIVATE).edit()
                                    .putBoolean("background", bg)
                                    .putString("name", call.argument("name"))
                                    .putString("phone", call.argument("phone"))
                                    .putBoolean("autoSms", !Boolean.FALSE.equals(call.argument("autoSms")))
                                    .putBoolean("photos", !Boolean.FALSE.equals(call.argument("photos")))
                                    .putString("key", call.argument("key"))
                                    .putString("api", call.argument("api"))
                                    .commit();
                            SosMonitorService.stop(this);
                            if (bg) SosMonitorService.start(this);
                            result.success(bg && SosMonitorService.canRun(this));
                            break;
                        }
                        case "sosTestBackground": {
                            Number d = call.argument("delay");
                            result.success(SosMonitorService.test(this, d == null ? 10 : d.intValue()));
                            break;
                        }
                        case "batterySettings": {
                            // Réglage « optimisation de la batterie » (certaines
                            // marques arrêtent les services en arrière-plan).
                            Intent i = new Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS);
                            result.success(start(i));
                            break;
                        }
                        case "batteryOptimized": {
                            android.os.PowerManager pm = (android.os.PowerManager) getSystemService(POWER_SERVICE);
                            result.success(pm != null && !pm.isIgnoringBatteryOptimizations(getPackageName()));
                            break;
                        }
                        case "scheduleReminder": {
                            Number at = call.argument("at");
                            ReminderReceiver.schedule(this, call.argument("id"),
                                    at == null ? 0 : at.longValue(),
                                    call.argument("title"), call.argument("body"));
                            result.success(true);
                            break;
                        }
                        case "cancelReminder":
                            ReminderReceiver.cancel(this, call.argument("id"));
                            result.success(true);
                            break;
                        case "captureRear": {
                            Boolean video = call.argument("video");
                            Number max = call.argument("maxSeconds");
                            captureRear(video != null && video,
                                    max == null ? 60 : max.intValue(), result);
                            break;
                        }
                        case "notifPermission":
                            ReminderReceiver.ensureChannel(this);
                            if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(
                                    "android.permission.POST_NOTIFICATIONS")
                                    != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(new String[]{
                                        "android.permission.POST_NOTIFICATIONS"}, REQ_NOTIF);
                            }
                            result.success(true);
                            break;
                        default:
                            result.notImplemented();
                    }
                });

        new EventChannel(engine.getDartExecutor().getBinaryMessenger(), ACCEL)
                .setStreamHandler(new EventChannel.StreamHandler() {
                    @Override
                    public void onListen(Object args, EventChannel.EventSink sink) {
                        SensorManager sm = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
                        Sensor s = sm == null ? null : sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
                        if (s == null) {
                            sink.endOfStream();
                            return;
                        }
                        accelListener = new SensorEventListener() {
                            @Override
                            public void onSensorChanged(SensorEvent e) {
                                float x = e.values[0], y = e.values[1], z = e.values[2];
                                sink.success(Math.sqrt(x * x + y * y + z * z));
                            }

                            @Override
                            public void onAccuracyChanged(Sensor sensor, int accuracy) {
                            }
                        };
                        sm.registerListener(accelListener, s, SensorManager.SENSOR_DELAY_GAME);
                    }

                    @Override
                    public void onCancel(Object args) {
                        SensorManager sm = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
                        if (sm != null && accelListener != null) sm.unregisterListener(accelListener);
                        accelListener = null;
                    }
                });
    }

    private boolean start(Intent i) {
        try {
            startActivity(i);
            return true;
        } catch (ActivityNotFoundException e) {
            return false;
        }
    }

    /**
     * Intention d'envoi : texte seul, ou texte + photos / vidéos copiées dans
     * le cache (dossier incident/) et partagées via FileProvider.
     */
    private Intent sendIntent(String text, List<String> files) {
        ArrayList<Uri> uris = new ArrayList<>();
        java.util.HashSet<String> types = new java.util.HashSet<>();
        if (files != null) {
            File dir = new File(getCacheDir(), "incident");
            //noinspection ResultOfMethodCallIgnored
            dir.mkdirs();
            for (String path : files) {
                try {
                    File src = new File(path);
                    File dst = new File(dir, src.getName());
                    if (!dst.getCanonicalPath().equals(src.getCanonicalPath())) copy(src, dst);
                    uris.add(FileProvider.getUriForFile(this, getPackageName() + ".incident", dst));
                    String n = src.getName().toLowerCase(Locale.ROOT);
                    if (n.endsWith(".mp4") || n.endsWith(".3gp") || n.endsWith(".mov") || n.endsWith(".webm")) {
                        types.add("video/*");
                    } else if (n.endsWith(".pdf")) {
                        types.add("application/pdf");
                    } else if (n.endsWith(".wav") || n.endsWith(".m4a")) {
                        types.add("audio/*");
                    } else {
                        types.add("image/*");
                    }
                } catch (Exception ignored) {
                }
            }
        }
        Intent i;
        if (uris.isEmpty()) {
            i = new Intent(Intent.ACTION_SEND);
            i.setType("text/plain");
        } else if (uris.size() == 1) {
            i = new Intent(Intent.ACTION_SEND);
            i.putExtra(Intent.EXTRA_STREAM, uris.get(0));
        } else {
            i = new Intent(Intent.ACTION_SEND_MULTIPLE);
            i.putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris);
        }
        if (!uris.isEmpty()) {
            i.setType(types.size() == 1 ? types.iterator().next() : "*/*");
            i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        }
        i.putExtra(Intent.EXTRA_TEXT, text);
        return i;
    }

    private static void copy(File src, File dst) throws IOException {
        try (InputStream in = new FileInputStream(src); OutputStream out = new FileOutputStream(dst)) {
            byte[] buf = new byte[64 * 1024];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
        }
    }

    /** Ouvre WhatsApp (ou WhatsApp Business) avec le message et les médias. */
    private boolean whatsapp(String text, List<String> files) {
        for (String pkg : new String[]{"com.whatsapp", "com.whatsapp.w4b"}) {
            Intent i = sendIntent(text, files);
            i.setPackage(pkg);
            if (start(i)) return true;
        }
        // WhatsApp absent : lien wa.me (navigateur ou WhatsApp Web).
        return start(new Intent(Intent.ACTION_VIEW,
                Uri.parse("https://wa.me/?text=" + Uri.encode(text))));
    }

    private boolean granted(String p) {
        return checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED;
    }

    private Map<String, Object> sosPermissionState() {
        Map<String, Object> m = new HashMap<>();
        m.put("sms", granted(Manifest.permission.SEND_SMS));
        m.put("camera", granted(Manifest.permission.CAMERA));
        m.put("location", hasLocationPermission());
        return m;
    }

    /** Alerte contact d'urgence : SMS, caméra et position, demandés ensemble. */
    private void sosPermissions(boolean sms, boolean camera, MethodChannel.Result result) {
        List<String> ask = new ArrayList<>();
        if (sms && !granted(Manifest.permission.SEND_SMS)) ask.add(Manifest.permission.SEND_SMS);
        if (camera && !granted(Manifest.permission.CAMERA)) ask.add(Manifest.permission.CAMERA);
        if (Build.VERSION.SDK_INT >= 33 && !granted("android.permission.POST_NOTIFICATIONS")) {
            ask.add("android.permission.POST_NOTIFICATIONS");
        }
        if (!hasLocationPermission()) {
            ask.add(Manifest.permission.ACCESS_FINE_LOCATION);
            ask.add(Manifest.permission.ACCESS_COARSE_LOCATION);
        }
        if (ask.isEmpty()) {
            result.success(sosPermissionState());
            return;
        }
        if (pendingSos != null) pendingSos.success(sosPermissionState());
        pendingSos = result;
        requestPermissions(ask.toArray(new String[0]), REQ_SOS);
    }

    /**
     * Envoie le SMS d'alerte directement (sans ouvrir l'application SMS).
     * Seulement avec la permission SEND_SMS accordée par l'utilisateur.
     */
    private String sendSms(String number, String body) {
        if (number == null || body == null || !number.matches("\\+?[0-9]{6,16}")) return "error";
        if (!granted(Manifest.permission.SEND_SMS)) return "no_permission";
        try {
            android.telephony.SmsManager sm = Build.VERSION.SDK_INT >= 31
                    ? getSystemService(android.telephony.SmsManager.class)
                    : android.telephony.SmsManager.getDefault();
            if (sm == null) return "error";
            ArrayList<String> parts = sm.divideMessage(body);
            if (parts.size() > 1) {
                sm.sendMultipartTextMessage(number, null, parts, null, null);
            } else {
                sm.sendTextMessage(number, null, body, null, null);
            }
            return "sent";
        } catch (Exception e) {
            return "error";
        }
    }

    private boolean hasLocationPermission() {
        if (Build.VERSION.SDK_INT < 23) return true;
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                || checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    private void location(MethodChannel.Result result) {
        if (hasLocationPermission()) {
            fetchLocation(result);
            return;
        }
        if (pendingLocation != null) pendingLocation.success(error("busy"));
        pendingLocation = result;
        requestPermissions(new String[]{
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION}, REQ_LOCATION);
    }

    /**
     * Ouvre l'appareil photo du téléphone directement sur la caméra ARRIÈRE
     * (extras reconnus par Samsung, Xiaomi, Oppo, Huawei, Pixel…). La photo
     * ou la vidéo est écrite dans le cache de l'app ; on renvoie son chemin.
     */
    private void captureRear(boolean video, int maxSeconds, MethodChannel.Result result) {
        if (pendingCapture != null) {
            pendingCapture.success(null);
            pendingCapture = null;
        }
        // CAMERA est déclarée (SOS) : Android exige alors l'autorisation
        // avant d'ouvrir l'appareil photo, même par intention.
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            pendingCapture = result;
            captureVideo = video;
            captureMaxSeconds = maxSeconds;
            requestPermissions(new String[]{Manifest.permission.CAMERA}, REQ_CAPTURE_PERM);
            return;
        }
        launchCapture(video, maxSeconds, result);
    }

    private void launchCapture(boolean video, int maxSeconds, MethodChannel.Result result) {
        try {
            File dir = new File(getCacheDir(), "media");
            //noinspection ResultOfMethodCallIgnored
            dir.mkdirs();
            captureFile = new File(dir, "capture_" + System.currentTimeMillis() + (video ? ".mp4" : ".jpg"));
            Uri uri = FileProvider.getUriForFile(this, getPackageName() + ".incident", captureFile);
            Intent i = new Intent(video ? android.provider.MediaStore.ACTION_VIDEO_CAPTURE
                    : android.provider.MediaStore.ACTION_IMAGE_CAPTURE);
            i.putExtra(android.provider.MediaStore.EXTRA_OUTPUT, uri);
            i.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION | Intent.FLAG_GRANT_READ_URI_PERMISSION);
            // Caméra arrière.
            i.putExtra("android.intent.extras.CAMERA_FACING", 0);
            i.putExtra("android.intent.extras.LENS_FACING_BACK", 1);
            i.putExtra("android.intent.extra.USE_FRONT_CAMERA", false);
            i.putExtra("camerafacing", "rear");
            i.putExtra("default_camera", "0");
            if (video) {
                i.putExtra(android.provider.MediaStore.EXTRA_DURATION_LIMIT, maxSeconds);
            }
            pendingCapture = result;
            startActivityForResult(i, REQ_CAPTURE);
        } catch (Exception e) {
            pendingCapture = null;
            result.error("camera", String.valueOf(e), null);
        }
    }

    @Override
    @SuppressWarnings("deprecation")
    protected void onActivityResult(int code, int resultCode, Intent data) {
        super.onActivityResult(code, resultCode, data);
        if (code == REQ_FILE) {
            onFilePicked(resultCode, data);
            return;
        }
        if (code != REQ_CAPTURE || pendingCapture == null) return;
        MethodChannel.Result r = pendingCapture;
        pendingCapture = null;
        File f = captureFile;
        captureFile = null;
        if (resultCode == RESULT_OK && f != null && f.exists() && f.length() > 0) {
            r.success(f.getAbsolutePath());
        } else {
            if (f != null) //noinspection ResultOfMethodCallIgnored
                f.delete();
            r.success(null);
        }
    }

    // ------------------------------------- Son du moteur (diagnostic IA)

    private void engineRecStart(int maxSeconds, MethodChannel.Result result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            if (pendingEngineMic != null) pendingEngineMic.success(false);
            pendingEngineMic = result;
            pendingEngineSeconds = maxSeconds;
            requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO}, REQ_ENGINE_MIC);
            return;
        }
        result.success(engineRecorder.start(getCacheDir(), Math.max(3, Math.min(60, maxSeconds))));
    }

    // ---------------------------------------------- Messages vocaux (chat)

    /** Démarre l'enregistrement d'un message vocal (AAC, fichier du cache). */
    private void recStart(MethodChannel.Result result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            if (pendingMic != null) pendingMic.success(false);
            pendingMic = result;
            requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO}, REQ_MIC);
            return;
        }
        recStop(true);
        try {
            recFile = new File(getCacheDir(), "voice_" + System.currentTimeMillis() + ".m4a");
            MediaRecorder r = Build.VERSION.SDK_INT >= 31 ? new MediaRecorder(this) : new MediaRecorder();
            r.setAudioSource(MediaRecorder.AudioSource.MIC);
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4);
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);
            r.setAudioEncodingBitRate(64000);
            r.setAudioSamplingRate(44100);
            r.setMaxDuration(5 * 60 * 1000);
            r.setOutputFile(recFile.getAbsolutePath());
            r.prepare();
            r.start();
            recorder = r;
            recStartedAt = System.currentTimeMillis();
            result.success(true);
        } catch (Exception e) {
            recorder = null;
            result.success(false);
        }
    }

    /** Arrête l'enregistrement ; renvoie {path, ms} ou null (annulé / trop court). */
    private Map<String, Object> recStop(boolean cancel) {
        MediaRecorder r = recorder;
        recorder = null;
        if (r == null) return null;
        long ms = System.currentTimeMillis() - recStartedAt;
        boolean ok = true;
        try {
            r.stop();
        } catch (RuntimeException e) {
            ok = false; // enregistrement trop court
        }
        r.release();
        if (cancel || !ok || ms < 700 || recFile == null) {
            if (recFile != null) recFile.delete();
            return null;
        }
        Map<String, Object> m = new HashMap<>();
        m.put("path", recFile.getAbsolutePath());
        m.put("ms", (int) ms);
        return m;
    }

    /** Lit un message vocal déchiffré (copie temporaire dans le cache privé). */
    private boolean playAudio(byte[] data) {
        stopAudio();
        if (data == null) return false;
        try {
            File f = new File(getCacheDir(), "voice_play.m4a");
            try (OutputStream o = new FileOutputStream(f)) { o.write(data); }
            MediaPlayer p = new MediaPlayer();
            p.setDataSource(f.getAbsolutePath());
            p.setOnCompletionListener(mp -> stopAudio());
            p.prepare();
            p.start();
            voicePlayer = p;
            return true;
        } catch (IOException | RuntimeException e) {
            return false;
        }
    }

    private void stopAudio() {
        MediaPlayer p = voicePlayer;
        voicePlayer = null;
        if (p != null) {
            try {
                p.stop();
            } catch (RuntimeException ignored) {
            }
            p.release();
        }
    }

    @Override
    public void onRequestPermissionsResult(int code, @NonNull String[] perms, @NonNull int[] grants) {
        super.onRequestPermissionsResult(code, perms, grants);
        if (code == REQ_CAPTURE_PERM && pendingCapture != null) {
            MethodChannel.Result r = pendingCapture;
            pendingCapture = null;
            if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
                launchCapture(captureVideo, captureMaxSeconds, r);
            } else {
                r.error("denied", "camera permission denied", null);
            }
            return;
        }
        if (code == REQ_ENGINE_MIC && pendingEngineMic != null) {
            MethodChannel.Result r = pendingEngineMic;
            pendingEngineMic = null;
            if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                engineRecStart(pendingEngineSeconds, r);
            } else {
                r.success(false);
            }
            return;
        }
        if (code == REQ_MIC && pendingMic != null) {
            MethodChannel.Result r = pendingMic;
            pendingMic = null;
            if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                recStart(r);
            } else {
                r.success(false);
            }
            return;
        }
        if (code == REQ_SOS && pendingSos != null) {
            MethodChannel.Result r = pendingSos;
            pendingSos = null;
            r.success(sosPermissionState());
            return;
        }
        if (code != REQ_LOCATION || pendingLocation == null) return;
        MethodChannel.Result r = pendingLocation;
        pendingLocation = null;
        if (hasLocationPermission()) {
            fetchLocation(r);
        } else {
            r.success(error("denied"));
        }
    }

    @SuppressWarnings("MissingPermission")
    private void fetchLocation(MethodChannel.Result result) {
        LocationManager lm = (LocationManager) getSystemService(Context.LOCATION_SERVICE);
        if (lm == null) {
            result.success(error("unavailable"));
            return;
        }
        Location best = null;
        try {
            for (String p : lm.getProviders(true)) {
                Location l = lm.getLastKnownLocation(p);
                if (l != null && (best == null || l.getTime() > best.getTime())) best = l;
            }
        } catch (SecurityException e) {
            result.success(error("denied"));
            return;
        }
        if (best != null && System.currentTimeMillis() - best.getTime() < FRESH_MS) {
            result.success(toMap(best));
            return;
        }
        String provider = lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
                ? LocationManager.GPS_PROVIDER
                : lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
                ? LocationManager.NETWORK_PROVIDER : null;
        if (provider == null) {
            result.success(best != null ? toMap(best) : error("disabled"));
            return;
        }
        final Location fallback = best;
        final Handler handler = new Handler(Looper.getMainLooper());
        final boolean[] done = {false};
        final LocationListener[] holder = new LocationListener[1];
        holder[0] = new LocationListener() {
            @Override
            public void onLocationChanged(@NonNull Location l) {
                if (done[0]) return;
                done[0] = true;
                lm.removeUpdates(this);
                result.success(toMap(l));
            }

            @Override
            public void onStatusChanged(String p, int s, Bundle b) {
            }

            @Override
            public void onProviderEnabled(@NonNull String p) {
            }

            @Override
            public void onProviderDisabled(@NonNull String p) {
            }
        };
        try {
            lm.requestLocationUpdates(provider, 0L, 0f, holder[0], Looper.getMainLooper());
        } catch (SecurityException e) {
            result.success(error("denied"));
            return;
        }
        handler.postDelayed(() -> {
            if (done[0]) return;
            done[0] = true;
            lm.removeUpdates(holder[0]);
            result.success(fallback != null ? toMap(fallback) : error("timeout"));
        }, FIX_TIMEOUT_MS);
    }

    private static Map<String, Object> toMap(Location l) {
        Map<String, Object> m = new HashMap<>();
        m.put("lat", l.getLatitude());
        m.put("lng", l.getLongitude());
        m.put("accuracy", (double) l.getAccuracy());
        m.put("time", l.getTime());
        return m;
    }

    private static Map<String, Object> error(String code) {
        Map<String, Object> m = new HashMap<>();
        m.put("error", code);
        return m;
    }

    /**
     * Signature sonore : jouée dans tous les modes (normal, vibreur, silencieux).
     * Elle passe par le flux « média », que le mode silencieux ne coupe pas.
     * Si le volume média est à zéro, on utilise le flux « alarme ».
     */
    private void playJingle() {
        try {
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            boolean mediaMuted = am != null && am.getStreamVolume(AudioManager.STREAM_MUSIC) == 0;
            MediaPlayer mp = new MediaPlayer();
            mp.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(mediaMuted ? AudioAttributes.USAGE_ALARM : AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build());
            android.content.res.AssetFileDescriptor fd =
                    getResources().openRawResourceFd(R.raw.caraudit_jingle);
            mp.setDataSource(fd.getFileDescriptor(), fd.getStartOffset(), fd.getLength());
            fd.close();
            mp.setOnCompletionListener(MediaPlayer::release);
            mp.prepare();
            mp.start();
        } catch (Exception ignored) {
            // Le son est un plus : aucune erreur ne doit bloquer le démarrage.
        }
    }

    // ---- Appels : sonnerie (entrant) ou tonalité d'attente (sortant) ----
    private android.media.Ringtone ringtone;
    private android.media.ToneGenerator ringback;
    private final Handler ringHandler = new Handler(Looper.getMainLooper());
    private Runnable ringLoop;

    /** Appel entrant : l'appli passe par-dessus l'écran verrouillé et l'allume. */
    private void showOverLock(boolean on) {
        try {
            if (Build.VERSION.SDK_INT >= 27) {
                setShowWhenLocked(on);
                setTurnScreenOn(on);
            } else {
                int f = android.view.WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                        | android.view.WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON;
                if (on) getWindow().addFlags(f); else getWindow().clearFlags(f);
            }
            int keep = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON;
            if (on) getWindow().addFlags(keep); else getWindow().clearFlags(keep);
        } catch (Exception ignored) {
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        if (isCallIntent(getIntent())) { showOverLock(true); overLockTimeout(); }
        super.onCreate(savedInstanceState);
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        if (isCallIntent(intent)) { showOverLock(true); overLockTimeout(); }
        super.onNewIntent(intent);
    }

    private boolean callActive = false;

    /** Ouvert depuis la notification mais l'appel n'est jamais arrivé :
     *  l'appli ne reste pas par-dessus l'écran verrouillé. */
    private void overLockTimeout() {
        ringHandler.postDelayed(() -> { if (!callActive) showOverLock(false); }, 50000);
    }

    private static boolean isCallIntent(Intent i) {
        return i != null && "caraudit.CALL".equals(i.getAction());
    }

    private void ringStart(boolean incoming) {
        ringStop();
        if (incoming) {
            callActive = true;
            showOverLock(true);
            CallMessagingService.cancelIncomingCall(this);
        }
        try {
            if (incoming) {
                Uri u = android.media.RingtoneManager.getActualDefaultRingtoneUri(
                        this, android.media.RingtoneManager.TYPE_RINGTONE);
                ringtone = android.media.RingtoneManager.getRingtone(this, u);
                if (ringtone != null) {
                    if (Build.VERSION.SDK_INT >= 28) ringtone.setLooping(true);
                    ringtone.play();
                }
                android.os.Vibrator v = (android.os.Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
                if (v != null) {
                    long[] pattern = {0, 800, 1200};
                    if (Build.VERSION.SDK_INT >= 26) {
                        v.vibrate(android.os.VibrationEffect.createWaveform(pattern, 0));
                    } else {
                        v.vibrate(pattern, 0);
                    }
                }
            } else {
                ringback = new android.media.ToneGenerator(AudioManager.STREAM_VOICE_CALL, 60);
                ringLoop = new Runnable() {
                    @Override public void run() {
                        if (ringback == null) return;
                        ringback.startTone(android.media.ToneGenerator.TONE_SUP_RINGTONE, 1500);
                        ringHandler.postDelayed(this, 4000);
                    }
                };
                ringHandler.post(ringLoop);
            }
        } catch (Exception ignored) {
        }
    }

    private void ringStop() {
        CallMessagingService.cancelIncomingCall(this);
        try {
            if (ringtone != null) ringtone.stop();
        } catch (Exception ignored) {
        }
        ringtone = null;
        if (ringLoop != null) ringHandler.removeCallbacks(ringLoop);
        ringLoop = null;
        if (ringback != null) {
            try { ringback.release(); } catch (Exception ignored) { }
            ringback = null;
        }
        android.os.Vibrator v = (android.os.Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
        if (v != null) v.cancel();
    }

    // Canaux des notifications push : appels (sonnerie, priorité max) et
    // le reste (messages, amis, commandes).
    private Map<String, Object> videoInfo(String path) {
        if (path == null) return null;
        android.media.MediaMetadataRetriever r = new android.media.MediaMetadataRetriever();
        try {
            r.setDataSource(path);
            Map<String, Object> m = new HashMap<>();
            String d = r.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_DURATION);
            m.put("durationMs", d == null ? 0 : Long.parseLong(d));
            android.graphics.Bitmap b = r.getFrameAtTime(500000,
                    android.media.MediaMetadataRetriever.OPTION_CLOSEST_SYNC);
            if (b != null) {
                int w = b.getWidth(), h = b.getHeight();
                float k = Math.min(1f, 720f / Math.max(w, h));
                if (k < 1f) b = android.graphics.Bitmap.createScaledBitmap(b,
                        Math.max(1, Math.round(w * k)), Math.max(1, Math.round(h * k)), true);
                java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
                b.compress(android.graphics.Bitmap.CompressFormat.JPEG, 80, o);
                m.put("thumb", o.toByteArray());
                m.put("width", b.getWidth());
                m.put("height", b.getHeight());
            }
            return m;
        } catch (Exception e) {
            return null;
        } finally {
            try { r.release(); } catch (Exception ignored) { }
        }
    }

    private void createPushChannels() {
        if (Build.VERSION.SDK_INT < 26) return;
        android.app.NotificationManager nm =
                (android.app.NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        if (nm.getNotificationChannel("caraudit_calls") == null) {
            android.app.NotificationChannel c = new android.app.NotificationChannel(
                    "caraudit_calls", "Appels", android.app.NotificationManager.IMPORTANCE_HIGH);
            c.setDescription("Appels vocaux et vidéo entrants");
            c.setSound(android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_RINGTONE),
                    new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build());
            c.enableVibration(true);
            c.setVibrationPattern(new long[]{0, 800, 1200, 800, 1200});
            c.setLockscreenVisibility(android.app.Notification.VISIBILITY_PUBLIC);
            nm.createNotificationChannel(c);
        }
        if (nm.getNotificationChannel("caraudit_default") == null) {
            android.app.NotificationChannel d = new android.app.NotificationChannel(
                    "caraudit_default", "Messages et activité", android.app.NotificationManager.IMPORTANCE_HIGH);
            d.setDescription("Messages, demandes d'ami, commandes");
            nm.createNotificationChannel(d);
        }
    }

    // ---- Choix d'un document (PDF) pour la messagerie ----
    private static final int REQ_FILE = 4220;
    private static final int MAX_FILE = 25 * 1024 * 1024;
    private MethodChannel.Result pendingFile;

    private void onFilePicked(int resultCode, Intent data) {
        MethodChannel.Result r = pendingFile;
        pendingFile = null;
        if (r == null) return;
        if (resultCode != RESULT_OK || data == null || data.getData() == null) {
            r.success(null);
            return;
        }
        Uri uri = data.getData();
        String name = "document.pdf";
        long size = -1;
        try (android.database.Cursor c = getContentResolver().query(uri, null, null, null, null)) {
            if (c != null && c.moveToFirst()) {
                int n = c.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME);
                int z = c.getColumnIndex(android.provider.OpenableColumns.SIZE);
                if (n >= 0) name = c.getString(n);
                if (z >= 0 && !c.isNull(z)) size = c.getLong(z);
            }
        } catch (Exception ignored) {
        }
        Map<String, Object> out = new HashMap<>();
        out.put("name", name);
        if (size > MAX_FILE) {
            out.put("tooLarge", true);
            r.success(out);
            return;
        }
        try (InputStream in = getContentResolver().openInputStream(uri)) {
            java.io.ByteArrayOutputStream buf = new java.io.ByteArrayOutputStream();
            byte[] b = new byte[64 * 1024];
            int k;
            while (in != null && (k = in.read(b)) > 0) {
                buf.write(b, 0, k);
                if (buf.size() > MAX_FILE) {
                    out.put("tooLarge", true);
                    r.success(out);
                    return;
                }
            }
            out.put("bytes", buf.toByteArray());
            r.success(out);
        } catch (Exception e) {
            r.success(null);
        }
    }
}
