package com.caraudit365.app;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.media.AudioAttributes;
import android.net.Uri;
import android.os.Build;

import org.json.JSONObject;

import java.util.Map;

/**
 * Rappels d'échéances du carnet (contrôle technique, assurance, vignette).
 * Programmés avec AlarmManager, gardés dans les préférences pour être
 * reprogrammés après un redémarrage. La notification sonne avec le jingle
 * CarAudit365 sur le flux alarme (audible même en mode silencieux).
 */
public class ReminderReceiver extends BroadcastReceiver {
    static final String ACTION = "com.caraudit365.app.REMINDER";
    static final String CHANNEL = "echeances_v1";
    private static final String PREFS = "caraudit_reminders";

    @Override
    public void onReceive(Context ctx, Intent intent) {
        String a = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(a)
                || "android.intent.action.MY_PACKAGE_REPLACED".equals(a)) {
            rescheduleAll(ctx);
            SosMonitorService.start(ctx);
            return;
        }
        if (!ACTION.equals(a)) return;
        String id = intent.getStringExtra("id");
        show(ctx, id, intent.getStringExtra("title"), intent.getStringExtra("body"));
        if (id != null) prefs(ctx).edit().remove(id).apply();
    }

    private static SharedPreferences prefs(Context ctx) {
        return ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    private static PendingIntent pending(Context ctx, String id, String title, String body) {
        Intent i = new Intent(ctx, ReminderReceiver.class).setAction(ACTION);
        i.setData(Uri.parse("caraudit://reminder/" + Uri.encode(id)));
        i.putExtra("id", id);
        i.putExtra("title", title);
        i.putExtra("body", body);
        return PendingIntent.getBroadcast(ctx, id.hashCode(), i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    static void schedule(Context ctx, String id, long at, String title, String body) {
        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am == null || id == null) return;
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(ctx, id, title, body));
        try {
            JSONObject o = new JSONObject();
            o.put("at", at);
            o.put("title", title);
            o.put("body", body);
            prefs(ctx).edit().putString(id, o.toString()).apply();
        } catch (Exception ignored) {
        }
    }

    static void cancel(Context ctx, String id) {
        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am != null && id != null) am.cancel(pending(ctx, id, null, null));
        if (id != null) prefs(ctx).edit().remove(id).apply();
    }

    private static void rescheduleAll(Context ctx) {
        long now = System.currentTimeMillis();
        for (Map.Entry<String, ?> e : prefs(ctx).getAll().entrySet()) {
            try {
                JSONObject o = new JSONObject(String.valueOf(e.getValue()));
                long at = o.getLong("at");
                if (at <= now) {
                    prefs(ctx).edit().remove(e.getKey()).apply();
                    continue;
                }
                schedule(ctx, e.getKey(), at, o.optString("title"), o.optString("body"));
            } catch (Exception ignored) {
            }
        }
    }

    private static Uri sound(Context ctx) {
        return Uri.parse("android.resource://" + ctx.getPackageName() + "/raw/caraudit_jingle");
    }

    static void ensureChannel(Context ctx) {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null || nm.getNotificationChannel(CHANNEL) != null) return;
        NotificationChannel ch = new NotificationChannel(CHANNEL, "Échéances du carnet",
                NotificationManager.IMPORTANCE_HIGH);
        ch.setDescription("Contrôle technique, assurance et vignette");
        ch.setSound(sound(ctx), new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build());
        ch.enableVibration(true);
        nm.createNotificationChannel(ch);
    }

    @SuppressWarnings("deprecation")
    private static void show(Context ctx, String id, String title, String body) {
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        ensureChannel(ctx);
        Intent open = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
        PendingIntent tap = open == null ? null : PendingIntent.getActivity(ctx, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        Notification.Builder b = Build.VERSION.SDK_INT >= 26
                ? new Notification.Builder(ctx, CHANNEL)
                : new Notification.Builder(ctx)
                        .setSound(sound(ctx), new AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM).build())
                        .setPriority(Notification.PRIORITY_HIGH);
        b.setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title == null ? "CarAudit365" : title)
                .setContentText(body)
                .setStyle(new Notification.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_REMINDER);
        if (tap != null) b.setContentIntent(tap);
        nm.notify(id == null ? 0 : id.hashCode(), b.build());
    }
}
