package com.caraudit365.app;

import android.Manifest;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.telephony.SmsManager;

import androidx.annotation.NonNull;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/**
 * Alerte au contact d'urgence quand l'application est fermée : position,
 * photos avant/arrière (lien privé du serveur), puis SMS automatique.
 * Mêmes textes que l'application (lib/safety/sos.dart).
 */
final class SosSender {
    static final String PREFS = "caraudit_sos";

    interface Done {
        void done(boolean smsSent, String uploadId, String body);
    }

    /** Réglages envoyés par l'application (Compte > Contact d'urgence). */
    static final class Config {
        final boolean background;
        final String name;
        final String phone;
        final boolean autoSms;
        final boolean photos;
        final String key;
        final String api;

        Config(SharedPreferences p) {
            background = p.getBoolean("background", false);
            name = p.getString("name", null);
            phone = p.getString("phone", null);
            autoSms = p.getBoolean("autoSms", true);
            photos = p.getBoolean("photos", true);
            key = p.getString("key", null);
            api = p.getString("api", null);
        }

        boolean usable() {
            return background && phone != null && !phone.isEmpty();
        }
    }

    static Config config(Context ctx) {
        return new Config(ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE));
    }

    private SosSender() {
    }

    private static String two(int v) {
        return v < 10 ? "0" + v : String.valueOf(v);
    }

    static String sosSms(Location fix, String photosUrl, Calendar t, boolean test) {
        String hm = two(t.get(Calendar.HOUR_OF_DAY)) + ":" + two(t.get(Calendar.MINUTE));
        StringBuilder b = new StringBuilder(test
                ? "TEST CarAudit365, rien de grave. Simulation de choc a " + hm
                + ". Voici ce que tu recevrais en cas d'accident."
                : "SOS CarAudit365 : choc violent ou chute detecte sur mon telephone a " + hm
                + ", sans reponse de ma part. Appelle-moi. Si je ne reponds pas, appelle le 14 ou le 17.");
        if (fix != null) {
            b.append(String.format(Locale.US, " Position : https://maps.google.com/?q=%.5f,%.5f (+/- %d m)",
                    fix.getLatitude(), fix.getLongitude(), Math.round(fix.getAccuracy())));
        } else {
            b.append(" Position indisponible.");
        }
        if (photosUrl != null) b.append(" Photos : ").append(photosUrl);
        return b.toString();
    }

    static String cancelSms(boolean photosDeleted, Calendar t) {
        return "CarAudit365 : fausse alerte, je vais bien ("
                + two(t.get(Calendar.HOUR_OF_DAY)) + ":" + two(t.get(Calendar.MINUTE)) + ")."
                + (photosDeleted ? " Les photos ont ete supprimees." : "");
    }

    static boolean sendSms(Context ctx, String number, String body) {
        if (number == null || !number.matches("\\+?[0-9]{6,16}")) return false;
        if (ctx.checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
            return false;
        }
        try {
            SmsManager sm = Build.VERSION.SDK_INT >= 31
                    ? ctx.getSystemService(SmsManager.class)
                    : SmsManager.getDefault();
            if (sm == null) return false;
            ArrayList<String> parts = sm.divideMessage(body);
            if (parts.size() > 1) {
                sm.sendMultipartTextMessage(number, null, parts, null, null);
            } else {
                sm.sendTextMessage(number, null, body, null, null);
            }
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    /** Déroulé complet. [done] est appelé sur le fil principal. */
    static void send(Context ctx, boolean test, Done done) {
        final Context app = ctx.getApplicationContext();
        final Config c = config(app);
        final Calendar at = Calendar.getInstance();
        final Handler main = new Handler(Looper.getMainLooper());
        locate(app, fix -> {
            Runnable finish = () -> {
                String body = sosSms(fix, null, at, test);
                boolean ok = c.autoSms && sendSms(app, c.phone, body);
                done.done(ok, null, body);
            };
            if (!c.photos) {
                finish.run();
                return;
            }
            SosCamera.captureBoth(app, paths -> new Thread(() -> {
                String[] up = null;
                try {
                    // Plusieurs adresses du serveur (domaine, puis workers.dev
                    // bloqué par certains opérateurs en 4G) : la 1re qui marche.
                    if (!paths.isEmpty() && c.key != null && c.api != null) {
                        for (String base : apis(c)) {
                            try {
                                up = upload(c, base, paths, fix, at);
                                if (up != null) break;
                            } catch (Exception ignored) {
                            }
                        }
                    }
                } catch (Exception ignored) {
                }
                for (String p : paths) {
                    //noinspection ResultOfMethodCallIgnored
                    new File(p).delete();
                }
                final String[] u = up;
                String body = sosSms(fix, u == null ? null : u[1], at, test);
                boolean ok = c.autoSms && sendSms(app, c.phone, body);
                main.post(() -> done.done(ok, u == null ? null : u[0], body));
            }).start());
        });
    }

    /** « Je vais bien » après l'envoi : SMS au contact + suppression des photos. */
    static void cancel(Context ctx, String uploadId) {
        final Context app = ctx.getApplicationContext();
        final Config c = config(app);
        new Thread(() -> {
            boolean deleted = false;
            if (uploadId != null && c.key != null && c.api != null) {
                for (String base : apis(c)) {
                    try {
                        HttpURLConnection h = (HttpURLConnection) new URL(
                                base + "/sos/" + uploadId).openConnection();
                        h.setRequestMethod("DELETE");
                        h.setRequestProperty("x-sos-key", c.key);
                        h.setConnectTimeout(10000);
                        h.setReadTimeout(10000);
                        deleted = h.getResponseCode() == 200;
                        h.disconnect();
                        break;
                    } catch (Exception ignored) {
                    }
                }
            }
            sendSms(app, c.phone, cancelSms(deleted, Calendar.getInstance()));
        }).start();
    }

    /** Adresses du serveur, séparées par des virgules dans le réglage "api". */
    private static List<String> apis(Config c) {
        List<String> out = new java.util.ArrayList<>();
        for (String a : c.api.split(",")) {
            String t = a.trim().replaceAll("/+$", "");
            if (!t.isEmpty()) out.add(t);
        }
        // Réglage enregistré par une ancienne version (workers.dev seul).
        if (out.size() == 1 && out.get(0).endsWith(".workers.dev")) {
            out.add(0, "https://api.caraudit365.com");
        }
        return out;
    }

    /** Envoie les photos. Renvoie {id, url} ou null. */
    private static String[] upload(Config c, String base, List<String> paths, Location fix, Calendar at) throws Exception {
        String boundary = "sos" + UUID.randomUUID().toString().replace("-", "");
        HttpURLConnection h = (HttpURLConnection) new URL(base + "/sos").openConnection();
        h.setRequestMethod("POST");
        h.setDoOutput(true);
        h.setConnectTimeout(15000);
        h.setReadTimeout(25000);
        h.setRequestProperty("x-sos-key", c.key);
        h.setRequestProperty("content-type", "multipart/form-data; boundary=" + boundary);
        ByteArrayOutputStream body = new ByteArrayOutputStream();
        java.text.SimpleDateFormat iso = new java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US);
        iso.setTimeZone(java.util.TimeZone.getTimeZone("UTC"));
        field(body, boundary, "at", iso.format(at.getTime()));
        if (fix != null) {
            field(body, boundary, "lat", String.format(Locale.US, "%.6f", fix.getLatitude()));
            field(body, boundary, "lng", String.format(Locale.US, "%.6f", fix.getLongitude()));
            field(body, boundary, "accuracy", String.valueOf(Math.round(fix.getAccuracy())));
        }
        for (String p : paths) {
            String slot = new File(p).getName().startsWith("front") ? "front" : "back";
            body.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"" + slot
                    + "\"; filename=\"" + slot + ".jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
                    .getBytes(StandardCharsets.UTF_8));
            try (InputStream in = new FileInputStream(p)) {
                byte[] buf = new byte[64 * 1024];
                int n;
                while ((n = in.read(buf)) > 0) body.write(buf, 0, n);
            }
            body.write("\r\n".getBytes(StandardCharsets.UTF_8));
        }
        body.write(("--" + boundary + "--\r\n").getBytes(StandardCharsets.UTF_8));
        h.setFixedLengthStreamingMode(body.size());
        try (OutputStream o = h.getOutputStream()) {
            body.writeTo(o);
        }
        if (h.getResponseCode() != 200) {
            h.disconnect();
            return null;
        }
        ByteArrayOutputStream res = new ByteArrayOutputStream();
        try (InputStream in = h.getInputStream()) {
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) res.write(buf, 0, n);
        }
        h.disconnect();
        JSONObject j = new JSONObject(res.toString("UTF-8"));
        return new String[]{j.getString("id"), j.getString("url")};
    }

    private static void field(ByteArrayOutputStream b, String boundary, String name, String value) throws Exception {
        b.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"" + name + "\"\r\n\r\n"
                + value + "\r\n").getBytes(StandardCharsets.UTF_8));
    }

    interface FixDone {
        void done(Location fix);
    }

    /** Dernière position récente, sinon une nouvelle (12 s au plus). */
    @SuppressWarnings("MissingPermission")
    static void locate(Context ctx, FixDone done) {
        boolean ok = ctx.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                || ctx.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED;
        LocationManager lm = (LocationManager) ctx.getSystemService(Context.LOCATION_SERVICE);
        if (!ok || lm == null) {
            done.done(null);
            return;
        }
        Location best = null;
        try {
            for (String p : lm.getProviders(true)) {
                Location l = lm.getLastKnownLocation(p);
                if (l != null && (best == null || l.getTime() > best.getTime())) best = l;
            }
        } catch (Exception e) {
            done.done(null);
            return;
        }
        if (best != null && System.currentTimeMillis() - best.getTime() < 2 * 60 * 1000) {
            done.done(best);
            return;
        }
        String provider = lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ? LocationManager.GPS_PROVIDER
                : lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) ? LocationManager.NETWORK_PROVIDER : null;
        if (provider == null) {
            done.done(best);
            return;
        }
        final Location fallback = best;
        final boolean[] over = {false};
        final LocationListener[] holder = new LocationListener[1];
        holder[0] = new LocationListener() {
            @Override
            public void onLocationChanged(@NonNull Location l) {
                if (over[0]) return;
                over[0] = true;
                lm.removeUpdates(this);
                done.done(l);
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
        } catch (Exception e) {
            done.done(fallback);
            return;
        }
        new Handler(Looper.getMainLooper()).postDelayed(() -> {
            if (over[0]) return;
            over[0] = true;
            lm.removeUpdates(holder[0]);
            done.done(fallback);
        }, 12000);
    }
}
