package com.caraudit365.app;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.ImageFormat;
import android.hardware.camera2.CameraAccessException;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.hardware.camera2.params.StreamConfigurationMap;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.Looper;
import android.util.Size;
import android.view.Surface;

import androidx.annotation.NonNull;

import java.io.File;
import java.io.FileOutputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/**
 * Alerte après un choc : une photo avec la caméra avant puis une avec la
 * caméra arrière, sans aperçu à l'écran (Camera2). Seulement si
 * l'utilisateur a donné son accord et la permission caméra.
 */
final class SosCamera {
    interface Done {
        void done(List<String> paths);
    }

    private static final long WARMUP_MS = 900;      // exposition automatique
    private static final long TIMEOUT_MS = 6000;    // par caméra
    private static final int MAX_WIDTH = 1600;

    private final Context ctx;
    private final Done done;
    private final List<String> paths = new ArrayList<>();
    private final Handler main = new Handler(Looper.getMainLooper());
    private HandlerThread thread;
    private Handler bg;

    private SosCamera(Context ctx, Done done) {
        this.ctx = ctx.getApplicationContext();
        this.done = done;
    }

    static void captureBoth(Context ctx, Done done) {
        if (ctx.checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            done.done(new ArrayList<>());
            return;
        }
        new SosCamera(ctx, done).start();
    }

    private void start() {
        thread = new HandlerThread("sos-camera");
        thread.start();
        bg = new Handler(thread.getLooper());
        bg.post(() -> shoot(CameraCharacteristics.LENS_FACING_FRONT, "front",
                () -> shoot(CameraCharacteristics.LENS_FACING_BACK, "back", this::finish)));
    }

    private void finish() {
        final List<String> out = new ArrayList<>(paths);
        thread.quitSafely();
        main.post(() -> done.done(out));
    }

    /** Une photo avec la caméra demandée, puis [next] (toujours appelé une fois). */
    private void shoot(int facing, String name, Runnable next) {
        final boolean[] over = {false};
        final Object[] res = new Object[3]; // device, session, readers
        final Runnable end = () -> {
            if (over[0]) return;
            over[0] = true;
            try {
                if (res[1] != null) ((CameraCaptureSession) res[1]).close();
            } catch (Exception ignored) {
            }
            try {
                if (res[0] != null) ((CameraDevice) res[0]).close();
            } catch (Exception ignored) {
            }
            if (res[2] != null) for (ImageReader r : (ImageReader[]) res[2]) r.close();
            bg.post(next);
        };
        bg.postDelayed(end, TIMEOUT_MS);
        try {
            CameraManager cm = (CameraManager) ctx.getSystemService(Context.CAMERA_SERVICE);
            String id = null;
            CameraCharacteristics cc = null;
            for (String c : cm.getCameraIdList()) {
                CameraCharacteristics ch = cm.getCameraCharacteristics(c);
                Integer f = ch.get(CameraCharacteristics.LENS_FACING);
                if (f != null && f == facing) {
                    id = c;
                    cc = ch;
                    break;
                }
            }
            if (id == null) {
                end.run();
                return;
            }
            StreamConfigurationMap map = cc.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP);
            Size jpegSize = pick(map.getOutputSizes(ImageFormat.JPEG), MAX_WIDTH);
            Size yuvSize = pick(map.getOutputSizes(ImageFormat.YUV_420_888), 640);
            if (jpegSize == null || yuvSize == null) {
                end.run();
                return;
            }
            Integer sensor = cc.get(CameraCharacteristics.SENSOR_ORIENTATION);
            final int orientation = sensor == null ? 0 : sensor;
            final ImageReader jpeg = ImageReader.newInstance(
                    jpegSize.getWidth(), jpegSize.getHeight(), ImageFormat.JPEG, 2);
            final ImageReader preview = ImageReader.newInstance(
                    yuvSize.getWidth(), yuvSize.getHeight(), ImageFormat.YUV_420_888, 3);
            res[2] = new ImageReader[]{jpeg, preview};
            preview.setOnImageAvailableListener(r -> {
                Image im = r.acquireLatestImage();
                if (im != null) im.close();
            }, bg);
            jpeg.setOnImageAvailableListener(r -> {
                Image im = r.acquireLatestImage();
                if (im == null) return;
                try {
                    ByteBuffer buf = im.getPlanes()[0].getBuffer();
                    byte[] bytes = new byte[buf.remaining()];
                    buf.get(bytes);
                    File dir = new File(ctx.getCacheDir(), "sos");
                    //noinspection ResultOfMethodCallIgnored
                    dir.mkdirs();
                    File f = new File(dir, name + "_" + System.currentTimeMillis() + ".jpg");
                    try (OutputStream o = new FileOutputStream(f)) {
                        o.write(bytes);
                    }
                    paths.add(f.getAbsolutePath());
                } catch (Exception ignored) {
                } finally {
                    im.close();
                }
                end.run();
            }, bg);

            //noinspection MissingPermission
            cm.openCamera(id, new CameraDevice.StateCallback() {
                @Override
                public void onOpened(@NonNull CameraDevice device) {
                    res[0] = device;
                    if (over[0]) {
                        device.close();
                        return;
                    }
                    try {
                        //noinspection deprecation
                        device.createCaptureSession(
                                Arrays.asList(preview.getSurface(), jpeg.getSurface()),
                                new CameraCaptureSession.StateCallback() {
                                    @Override
                                    public void onConfigured(@NonNull CameraCaptureSession s) {
                                        res[1] = s;
                                        if (over[0]) return;
                                        try {
                                            CaptureRequest.Builder p =
                                                    device.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);
                                            p.addTarget(preview.getSurface());
                                            p.set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO);
                                            s.setRepeatingRequest(p.build(), null, bg);
                                            bg.postDelayed(() -> still(device, s, jpeg.getSurface(),
                                                    orientation, over, end), WARMUP_MS);
                                        } catch (Exception e) {
                                            end.run();
                                        }
                                    }

                                    @Override
                                    public void onConfigureFailed(@NonNull CameraCaptureSession s) {
                                        end.run();
                                    }
                                }, bg);
                    } catch (Exception e) {
                        end.run();
                    }
                }

                @Override
                public void onDisconnected(@NonNull CameraDevice device) {
                    res[0] = device;
                    end.run();
                }

                @Override
                public void onError(@NonNull CameraDevice device, int error) {
                    res[0] = device;
                    end.run();
                }
            }, bg);
        } catch (CameraAccessException | SecurityException | IllegalArgumentException e) {
            end.run();
        } catch (Exception e) {
            end.run();
        }
    }

    private void still(CameraDevice device, CameraCaptureSession s, Surface target,
                       int orientation, boolean[] over, Runnable end) {
        if (over[0]) return;
        try {
            CaptureRequest.Builder b = device.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE);
            b.addTarget(target);
            b.set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO);
            b.set(CaptureRequest.JPEG_ORIENTATION, orientation);
            b.set(CaptureRequest.JPEG_QUALITY, (byte) 80);
            s.capture(b.build(), null, bg);
        } catch (Exception e) {
            end.run();
        }
    }

    /** Plus grande taille dont la largeur ne dépasse pas [max] (sinon la plus petite). */
    private static Size pick(Size[] sizes, int max) {
        if (sizes == null || sizes.length == 0) return null;
        Size best = null, smallest = null;
        for (Size z : sizes) {
            int w = Math.max(z.getWidth(), z.getHeight());
            if (smallest == null || w < Math.max(smallest.getWidth(), smallest.getHeight())) smallest = z;
            if (w <= max && (best == null
                    || (long) z.getWidth() * z.getHeight() > (long) best.getWidth() * best.getHeight())) {
                best = z;
            }
        }
        return best != null ? best : smallest;
    }
}
