package com.caraudit365.app;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.os.Build;
import android.os.PowerManager;
import androidx.annotation.NonNull;
import com.google.firebase.messaging.RemoteMessage;
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService;
import java.util.Map;

/**
 * Réception des notifications push. Remplace le service du plugin
 * firebase_messaging (déclaré à sa place dans le manifeste) et lui passe tout.
 * Pour un appel entrant, affiche en plus une notification d'appel plein écran
 * qui allume l'écran et s'ouvre par-dessus l'écran de verrouillage.
 */
public class CallMessagingService extends FlutterFirebaseMessagingService {
    static final String CHANNEL = "caraudit_calls";
    static final int CALL_NOTIF_ID = 7301;
    static final String EXTRA_CALL = "caraudit_call";

    @Override
    public void onMessageReceived(@NonNull RemoteMessage message) {
        Map<String, String> d = message.getData();
        String kind = d.get("kind");
        if (kind != null && kind.startsWith("call_")) {
            try {
                showIncomingCall(this, d.get("title"), d.get("body"), d.get("ref"));
            } catch (Exception ignored) {
            }
        }
        super.onMessageReceived(message);
    }

    static void ensureChannel(Context ctx) {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null || nm.getNotificationChannel(CHANNEL) != null) return;
        NotificationChannel c = new NotificationChannel(CHANNEL, "Appels", NotificationManager.IMPORTANCE_HIGH);
        c.setDescription("Appels vocaux et vidéo entrants");
        c.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
                new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build());
        c.enableVibration(true);
        c.setVibrationPattern(new long[]{0, 800, 1200, 800, 1200});
        c.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
        c.setBypassDnd(false);
        nm.createNotificationChannel(c);
    }

    static void showIncomingCall(Context ctx, String title, String body, String ref) {
        ensureChannel(ctx);
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        Intent open = new Intent(ctx, MainActivity.class)
                .setAction("caraudit.CALL")
                .putExtra(EXTRA_CALL, ref == null ? "" : ref)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        int flags = PendingIntent.FLAG_UPDATE_CURRENT
                | (Build.VERSION.SDK_INT >= 23 ? PendingIntent.FLAG_IMMUTABLE : 0);
        PendingIntent pi = PendingIntent.getActivity(ctx, CALL_NOTIF_ID, open, flags);

        Notification.Builder b = Build.VERSION.SDK_INT >= 26
                ? new Notification.Builder(ctx, CHANNEL)
                : new Notification.Builder(ctx);
        b.setSmallIcon(ctx.getApplicationInfo().icon)
                .setContentTitle(title == null ? "CarAudit365" : title)
                .setContentText(body == null ? "" : body)
                .setCategory(Notification.CATEGORY_CALL)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setPriority(Notification.PRIORITY_MAX)
                .setOngoing(true)
                .setAutoCancel(true)
                .setContentIntent(pi)
                .setFullScreenIntent(pi, true);
        if (Build.VERSION.SDK_INT >= 26) b.setTimeoutAfter(45000);
        Notification n = b.build();
        n.flags |= Notification.FLAG_INSISTENT; // sonnerie en boucle
        nm.notify(CALL_NOTIF_ID, n);

        // Allume l'écran quelques secondes, même si la notification plein
        // écran n'est pas autorisée sur ce téléphone.
        try {
            PowerManager pm = (PowerManager) ctx.getSystemService(Context.POWER_SERVICE);
            if (pm != null && !pm.isInteractive()) {
                @SuppressWarnings("deprecation")
                PowerManager.WakeLock wl = pm.newWakeLock(PowerManager.FULL_WAKE_LOCK
                        | PowerManager.ACQUIRE_CAUSES_WAKEUP
                        | PowerManager.ON_AFTER_RELEASE, "caraudit:call");
                wl.acquire(10000);
            }
        } catch (Exception ignored) {
        }
    }

    static void cancelIncomingCall(Context ctx) {
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) nm.cancel(CALL_NOTIF_ID);
    }
}
