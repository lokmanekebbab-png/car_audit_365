package com.nextitstep.caraudit;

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
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;

import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodChannel;

/**
 * Canal "caraudit/safety" : appels d'urgence (composeur), SMS et partage
 * pré-remplis, position GPS. Canal "caraudit/accel" : accéléromètre pour la
 * détection de chute. Rien n'est envoyé sans action de l'utilisateur.
 */
public class MainActivity extends FlutterActivity {
    private static final String SAFETY = "caraudit/safety";
    private static final String ACCEL = "caraudit/accel";
    private static final int REQ_LOCATION = 4210;
    private static final long FRESH_MS = 2 * 60 * 1000;
    private static final long FIX_TIMEOUT_MS = 12000;

    private MethodChannel.Result pendingLocation;
    private SensorEventListener accelListener;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), SAFETY)
                .setMethodCallHandler((call, result) -> {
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
                            Intent i = new Intent(Intent.ACTION_SEND);
                            i.setType("text/plain");
                            i.putExtra(Intent.EXTRA_TEXT, (String) call.argument("text"));
                            result.success(start(Intent.createChooser(i, null)));
                            break;
                        }
                        case "location":
                            location(result);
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

    @Override
    public void onRequestPermissionsResult(int code, @NonNull String[] perms, @NonNull int[] grants) {
        super.onRequestPermissionsResult(code, perms, grants);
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
}
