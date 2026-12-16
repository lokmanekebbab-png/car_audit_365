package com.caraudit365.app;

import android.annotation.SuppressLint;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.RandomAccessFile;
import java.util.HashMap;
import java.util.Map;

/**
 * Enregistre le son du moteur pour le diagnostic IA : WAV PCM 16 bits mono
 * 16 kHz (format lu par Gemini et ChatGPT). Micro « non traité »
 * (UNPROCESSED si disponible, sinon VOICE_RECOGNITION) : pas de réduction de
 * bruit qui effacerait les bruits mécaniques.
 */
final class EngineRecorder {
    static final int RATE = 16000;
    private AudioRecord rec;
    private Thread thread;
    private volatile boolean running;
    private volatile double level;
    private File file;
    private long startedAt;
    private int maxBytes;

    @SuppressLint("MissingPermission")
    boolean start(File dir, int maxSeconds) {
        stop(true);
        int min = AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT);
        if (min <= 0) return false;
        int buf = Math.max(min, RATE / 5 * 2);
        AudioRecord r = null;
        for (int src : new int[]{MediaRecorder.AudioSource.UNPROCESSED,
                MediaRecorder.AudioSource.VOICE_RECOGNITION, MediaRecorder.AudioSource.MIC}) {
            try {
                r = new AudioRecord(src, RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, buf);
                if (r.getState() == AudioRecord.STATE_INITIALIZED) break;
                r.release();
            } catch (Exception e) {
                if (r != null) r.release();
            }
            r = null;
        }
        if (r == null) return false;
        file = new File(dir, "engine_" + System.currentTimeMillis() + ".wav");
        maxBytes = Math.max(1, maxSeconds) * RATE * 2;
        final AudioRecord ar = r;
        final File f = file;
        try {
            ar.startRecording();
        } catch (Exception e) {
            ar.release();
            return false;
        }
        rec = ar;
        running = true;
        startedAt = System.currentTimeMillis();
        thread = new Thread(() -> {
            byte[] data = new byte[buf];
            int total = 0;
            try (FileOutputStream out = new FileOutputStream(f)) {
                out.write(new byte[44]); // en-tête écrit à la fin
                while (running && total < maxBytes) {
                    int n = ar.read(data, 0, Math.min(data.length, maxBytes - total));
                    if (n <= 0) continue;
                    out.write(data, 0, n);
                    total += n;
                    long sum = 0;
                    for (int i = 0; i + 1 < n; i += 2) {
                        int s = (short) ((data[i] & 0xff) | (data[i + 1] << 8));
                        sum += (long) s * s;
                    }
                    level = Math.min(1.0, Math.sqrt(sum / (double) Math.max(1, n / 2)) / 8000.0);
                }
            } catch (IOException ignored) {
            }
            running = false;
        }, "engine-recorder");
        thread.start();
        return true;
    }

    double level() {
        return running ? level : 0;
    }

    boolean isRunning() {
        return running;
    }

    /** Arrête ; renvoie {path, ms} ou null (annulé / trop court). */
    Map<String, Object> stop(boolean cancel) {
        AudioRecord r = rec;
        rec = null;
        if (r == null) return null;
        running = false;
        try {
            if (thread != null) thread.join(1500);
        } catch (InterruptedException ignored) {
        }
        try {
            r.stop();
        } catch (Exception ignored) {
        }
        r.release();
        long ms = System.currentTimeMillis() - startedAt;
        if (cancel || file == null || file.length() < 44 + RATE) { // moins d'une demi-seconde
            if (file != null) file.delete();
            return null;
        }
        try {
            writeHeader(file);
        } catch (IOException e) {
            file.delete();
            return null;
        }
        Map<String, Object> m = new HashMap<>();
        m.put("path", file.getAbsolutePath());
        m.put("ms", (int) Math.min(ms, (file.length() - 44) * 1000L / (RATE * 2)));
        return m;
    }

    private static void writeHeader(File f) throws IOException {
        long dataLen = f.length() - 44;
        try (RandomAccessFile raf = new RandomAccessFile(f, "rw")) {
            byte[] h = new byte[44];
            put(h, 0, "RIFF");
            le32(h, 4, dataLen + 36);
            put(h, 8, "WAVE");
            put(h, 12, "fmt ");
            le32(h, 16, 16);
            h[20] = 1; // PCM
            h[22] = 1; // mono
            le32(h, 24, RATE);
            le32(h, 28, RATE * 2L);
            h[32] = 2;
            h[34] = 16;
            put(h, 36, "data");
            le32(h, 40, dataLen);
            raf.seek(0);
            raf.write(h);
        }
    }

    private static void put(byte[] b, int at, String s) {
        for (int i = 0; i < 4; i++) b[at + i] = (byte) s.charAt(i);
    }

    private static void le32(byte[] b, int at, long v) {
        for (int i = 0; i < 4; i++) b[at + i] = (byte) ((v >> (8 * i)) & 0xff);
    }
}
