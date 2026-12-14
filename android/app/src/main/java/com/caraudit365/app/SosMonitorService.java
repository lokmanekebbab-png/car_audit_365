package com.caraudit365.app;

import android.Manifest;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ServiceInfo;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import android.os.VibrationEffect;
import android.os.Vibrator;

/**
 * Détection de chute / choc même quand l'application est fermée.
 * Service de premier plan (notification permanente imposée par Android).
 * Après un choc : si l'application est à l'écran, elle affiche « Tout va
 * bien ? ». Sinon, une notification sonne 30 s avec « Je vais bien » ; sans
 * réponse, l'alerte part (position, photos, SMS au contact d'urgence).
 */
public class SosMonitorService extends Service implements SensorEventListener {
    static final String CH_WATCH = "sos_watch_v1";
    static final String CH_ALERT = "sos_alert_v1";
    private static final int ID_WATCH = 7301;
    private static final int ID_ALERT = 7302;
    static final String ACT_OK = "com.caraudit365.app.SOS_OK";
    static final String ACT_NOW = "com.caraudit365.app.SOS_NOW";
    static final String ACT_CANCEL_SENT = "com.caraudit365.app.SOS_CANCEL_SENT";
    static final String ACT_TEST = "com.caraudit365.app.SOS_TEST";
    static volatile boolean running;
    static final long COUNTDOWN_MS = 30_000;

    // Mêmes seuils que lib/safety/fall_detector.dart
    private static final double G = 9.81;
    private static final double FREE_FALL_BELOW = 0.35 * G;
    private static final long MIN_FREE_FALL_MS = 80;
    private static final double IMPACT_ABOVE = 2.5 * G;
    private static final long IMPACT_WINDOW_MS = 1000;
    private static final double SHOCK_ABOVE = 6 * G;
    private static final long COOLDOWN_MS = 30_000;

    private long freeFallStart = -1, freeFallEnd = -1, lastAlert = -1;
    private final Handler main = new Handler(Looper.getMainLooper());
    private Runnable pendingSend;
    private Runnable buzz;
    private String lastUploadId;
    private PowerManager.WakeLock wake;

    // ------------------------------------------------------------ démarrage

    static boolean canRun(Context ctx) {
        return SosSender.config(ctx).usable();
    }

    /**
     * Android 10+ : sans permission de position, startForeground échoue ; le
     * service s'arrêterait sans passer au premier plan et Android fermerait
     * toute l'application (ForegroundServiceDidNotStartInTimeException).
     */
    static boolean hasForegroundType(Context ctx) {
        if (Build.VERSION.SDK_INT < 29) return true;
        return ctx.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)
                == PackageManager.PERMISSION_GRANTED
                || ctx.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
                == PackageManager.PERMISSION_GRANTED
                || ctx.checkSelfPermission(Manifest.permission.CAMERA)
                == PackageManager.PERMISSION_GRANTED;
    }

    /** Échec du passage au premier plan : on s'arrête sans faire planter l'appli. */
    private void bail() {
        // Android ferme l'appli si un service lancé par startForegroundService()
        // s'arrête sans être passé au premier plan : on y passe brièvement.
        try {
            Notification n = watchNotification();
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(ID_WATCH, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE);
            } else {
                startForeground(ID_WATCH, n);
            }
        } catch (Exception ignored) {
        }
        try {
            if (Build.VERSION.SDK_INT >= 24) stopForeground(STOP_FOREGROUND_REMOVE);
            else stopForeground(true);
        } catch (Exception ignored) {
        }
        running = false;
        stopSelf();
    }

    static void start(Context ctx) {
        if (!canRun(ctx) || !hasForegroundType(ctx)) return;
        Intent i = new Intent(ctx, SosMonitorService.class);
        try {
            if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i);
            else ctx.startService(i);
        } catch (Exception ignored) {
            // Android refuse parfois le démarrage depuis l'arrière-plan :
            // il reprendra à la prochaine ouverture de l'application.
        }
    }

    static void stop(Context ctx) {
        ctx.stopService(new Intent(ctx, SosMonitorService.class));
    }

    @Override
    public void onCreate() {
        super.onCreate();
        channels(this);
        if (!goForeground()) {
            bail();
            return;
        }
        SensorManager sm = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
        Sensor s = sm == null ? null : sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
        if (s == null) {
            bail();
            return;
        }
        // 50 mesures/s, livrées par paquets (batterie) : le délai d'alerte
        // de 30 s rend ce retard sans importance.
        sm.registerListener(this, s, 20_000, 2_000_000);
        running = true;
    }

    /** Simulation (bouton « Tester l'alerte appli fermée »). */
    static boolean test(Context ctx, int delaySeconds) {
        if (!canRun(ctx) || !hasForegroundType(ctx)) return false;
        Intent i = new Intent(ctx, SosMonitorService.class).setAction(ACT_TEST)
                .putExtra("delay", Math.max(3, Math.min(delaySeconds, 60)));
        try {
            if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i);
            else ctx.startService(i);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private boolean goForeground() {
        Notification n = watchNotification();
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                int type = 0;
                if (granted(Manifest.permission.ACCESS_FINE_LOCATION)
                        || granted(Manifest.permission.ACCESS_COARSE_LOCATION)) {
                    type |= ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION;
                }
                if (Build.VERSION.SDK_INT >= 30 && SosSender.config(this).photos
                        && granted(Manifest.permission.CAMERA)) {
                    type |= ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA;
                }
                if (type == 0) return false;
                try {
                    startForeground(ID_WATCH, n, type);
                } catch (Exception e) {
                    // Caméra refusée en arrière-plan (ex. après redémarrage) :
                    // on continue avec la position seule.
                    startForeground(ID_WATCH, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION);
                }
            } else {
                startForeground(ID_WATCH, n);
            }
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private boolean granted(String p) {
        return checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED;
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        // Chaque startForegroundService() exige un startForeground() : on le
        // refait à chaque démarrage (sans effet visible s'il est déjà actif).
        if (!running || !goForeground()) {
            if (!running) return START_NOT_STICKY;
            bail();
            return START_NOT_STICKY;
        }
        String a = intent == null ? null : intent.getAction();
        if (ACT_TEST.equals(a)) {
            int delay = intent.getIntExtra("delay", 10);
            main.postDelayed(() -> onFall(true), delay * 1000L);
        } else if (ACT_OK.equals(a)) {
            cancelCountdown();
            ((NotificationManager) getSystemService(NOTIFICATION_SERVICE)).cancel(ID_ALERT);
        } else if (ACT_NOW.equals(a)) {
            if (pendingSend != null) {
                Runnable r = pendingSend;
                cancelCountdown();
                r.run();
            }
        } else if (ACT_CANCEL_SENT.equals(a)) {
            SosSender.cancel(this, lastUploadId);
            lastUploadId = null;
            notifyAlert(getString(R.string.sos_cancel_sent_title),
                    getString(R.string.sos_cancel_sent_body, name()), false, null);
        }
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        SensorManager sm = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
        if (sm != null) sm.unregisterListener(this);
        cancelCountdown();
        running = false;
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    // ------------------------------------------------------------- détection

    @Override
    public void onSensorChanged(SensorEvent e) {
        float x = e.values[0], y = e.values[1], z = e.values[2];
        double m = Math.sqrt(x * x + y * y + z * z);
        if (detect(m, e.timestamp / 1_000_000L)) main.post(() -> onFall(false));
    }

    @Override
    public void onAccuracyChanged(Sensor sensor, int accuracy) {
    }

    private boolean detect(double m, long t) {
        if (lastAlert >= 0 && t - lastAlert < COOLDOWN_MS) return false;
        if (m < FREE_FALL_BELOW) {
            if (freeFallStart < 0) freeFallStart = t;
            freeFallEnd = -1;
            return false;
        }
        if (freeFallStart >= 0 && freeFallEnd < 0) {
            if (t - freeFallStart >= MIN_FREE_FALL_MS) freeFallEnd = t;
            else freeFallStart = -1;
        }
        boolean fell = freeFallEnd >= 0 && t - freeFallEnd <= IMPACT_WINDOW_MS && m > IMPACT_ABOVE;
        if (freeFallEnd >= 0 && t - freeFallEnd > IMPACT_WINDOW_MS) {
            freeFallStart = -1;
            freeFallEnd = -1;
        }
        if (fell || m > SHOCK_ABOVE) {
            lastAlert = t;
            freeFallStart = -1;
            freeFallEnd = -1;
            return true;
        }
        return false;
    }

    private void onFall(boolean test) {
        // Application à l'écran : c'est elle qui affiche « Tout va bien ? ».
        if (MainActivity.deliverFall(test)) return;
        if (pendingSend != null) return;
        if (wake == null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "caraudit:sos");
            wake.setReferenceCounted(false);
        }
        wake.acquire(COUNTDOWN_MS + 90_000);
        final long deadline = System.currentTimeMillis() + COUNTDOWN_MS;
        notifyCountdown(deadline, test);
        pendingSend = () -> {
            pendingSend = null;
            stopBuzz();
            notifyAlert(getString(R.string.sos_sending_title),
                    getString(R.string.sos_sending_body, name()), true, null);
            SosSender.send(this, test, (sent, uploadId, body) -> {
                lastUploadId = uploadId;
                if (sent) {
                    notifyAlert(getString(R.string.sos_sent_title, name()),
                            getString(uploadId != null ? R.string.sos_sent_body_photos : R.string.sos_sent_body),
                            false, cancelSentAction());
                } else {
                    // SMS impossible : on ouvre le SMS pré-rempli au toucher.
                    Intent sms = new Intent(Intent.ACTION_SENDTO,
                            Uri.parse("smsto:" + SosSender.config(this).phone));
                    sms.putExtra("sms_body", body);
                    sms.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    PendingIntent pi = PendingIntent.getActivity(this, 11, sms,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
                    notifyAlertTap(getString(R.string.sos_failed_title),
                            getString(R.string.sos_failed_body, name()), pi);
                }
                if (wake != null && wake.isHeld()) wake.release();
            });
        };
        main.postDelayed(pendingSend, COUNTDOWN_MS);
        startBuzz();
    }

    private void cancelCountdown() {
        if (pendingSend != null) main.removeCallbacks(pendingSend);
        pendingSend = null;
        stopBuzz();
        if (wake != null && wake.isHeld()) wake.release();
    }

    private void startBuzz() {
        final Vibrator v = (Vibrator) getSystemService(VIBRATOR_SERVICE);
        if (v == null) return;
        buzz = new Runnable() {
            @Override
            public void run() {
                if (Build.VERSION.SDK_INT >= 26) {
                    v.vibrate(VibrationEffect.createWaveform(new long[]{0, 600, 300, 600}, -1));
                } else {
                    v.vibrate(new long[]{0, 600, 300, 600}, -1);
                }
                main.postDelayed(this, 4000);
            }
        };
        main.post(buzz);
    }

    private void stopBuzz() {
        if (buzz != null) main.removeCallbacks(buzz);
        buzz = null;
    }

    private String name() {
        String n = SosSender.config(this).name;
        return n == null ? "" : n;
    }

    // ---------------------------------------------------------- notifications

    static void channels(Context ctx) {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationManager nm = (NotificationManager) ctx.getSystemService(NOTIFICATION_SERVICE);
        NotificationChannel w = new NotificationChannel(CH_WATCH,
                ctx.getString(R.string.sos_channel_watch), NotificationManager.IMPORTANCE_MIN);
        w.setShowBadge(false);
        nm.createNotificationChannel(w);
        NotificationChannel a = new NotificationChannel(CH_ALERT,
                ctx.getString(R.string.sos_channel_alert), NotificationManager.IMPORTANCE_HIGH);
        a.enableVibration(true);
        a.setBypassDnd(true);
        a.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
        nm.createNotificationChannel(a);
    }

    private PendingIntent openApp() {
        Intent i = getPackageManager().getLaunchIntentForPackage(getPackageName());
        if (i == null) i = new Intent(this, MainActivity.class);
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        return PendingIntent.getActivity(this, 10, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private PendingIntent self(String action, int code) {
        Intent i = new Intent(this, SosMonitorService.class).setAction(action);
        return PendingIntent.getService(this, code, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private Notification.Builder builder(String channel) {
        Notification.Builder b = Build.VERSION.SDK_INT >= 26
                ? new Notification.Builder(this, channel)
                : new Notification.Builder(this);
        return b.setSmallIcon(R.mipmap.ic_launcher).setContentIntent(openApp());
    }

    private Notification watchNotification() {
        return builder(CH_WATCH)
                .setContentTitle(getString(R.string.sos_watch_title))
                .setContentText(getString(R.string.sos_watch_body, name()))
                .setOngoing(true)
                .setPriority(Notification.PRIORITY_MIN)
                .build();
    }

    private void notifyCountdown(long deadline, boolean test) {
        Notification.Builder b = builder(CH_ALERT)
                .setContentTitle((test ? "SIMULATION – " : "") + getString(R.string.sos_countdown_title))
                .setContentText(getString(R.string.sos_countdown_body, name()))
                .setStyle(new Notification.BigTextStyle()
                        .bigText(getString(R.string.sos_countdown_body, name())))
                .setCategory(Notification.CATEGORY_ALARM)
                .setPriority(Notification.PRIORITY_MAX)
                .setOngoing(true)
                .setWhen(deadline)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setTimeoutAfter(COUNTDOWN_MS + 5000)
                .addAction(new Notification.Action.Builder(null,
                        getString(R.string.sos_action_ok), self(ACT_OK, 1)).build())
                .addAction(new Notification.Action.Builder(null,
                        getString(R.string.sos_action_now), self(ACT_NOW, 2)).build());
        if (Build.VERSION.SDK_INT >= 24) b.setChronometerCountDown(true);
        ((NotificationManager) getSystemService(NOTIFICATION_SERVICE)).notify(ID_ALERT, b.build());
    }

    private Notification.Action cancelSentAction() {
        return new Notification.Action.Builder(null,
                getString(R.string.sos_action_cancel_sent, name()), self(ACT_CANCEL_SENT, 3)).build();
    }

    private void notifyAlert(String title, String body, boolean ongoing, Notification.Action action) {
        Notification.Builder b = builder(CH_ALERT)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new Notification.BigTextStyle().bigText(body))
                .setOngoing(ongoing)
                .setOnlyAlertOnce(true)
                .setAutoCancel(!ongoing);
        if (action != null) b.addAction(action);
        ((NotificationManager) getSystemService(NOTIFICATION_SERVICE)).notify(ID_ALERT, b.build());
    }

    private void notifyAlertTap(String title, String body, PendingIntent tap) {
        Notification n = builder(CH_ALERT)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new Notification.BigTextStyle().bigText(body))
                .setContentIntent(tap)
                .setAutoCancel(true)
                .build();
        ((NotificationManager) getSystemService(NOTIFICATION_SERVICE)).notify(ID_ALERT, n);
    }
}
