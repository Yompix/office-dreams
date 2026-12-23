package com.yompix.echo;

import android.app.Activity;
import android.content.Context;
import android.graphics.*;
import android.media.*;
import android.net.Uri;
import android.os.Build;
import java.io.*;
import java.nio.file.Files;

/** Голосовые и фото. Прослушивание — прямо из памяти, расшифрованных файлов на диске не остаётся. */
final class Notes {
    private static MediaRecorder rec; private static File file; private static long since; private static MediaPlayer play; static String playing; static Runnable changed = () -> { };
    static boolean recording() { return rec != null; } static int seconds() { return (int) ((System.currentTimeMillis() - since) / 1000); }
    @SuppressWarnings("deprecation") static boolean record(Context c) {
        silence(); try { file = new File(c.getCacheDir(), "rec.m4a"); rec = Build.VERSION.SDK_INT >= 31 ? new MediaRecorder(c) : new MediaRecorder(); rec.setAudioSource(MediaRecorder.AudioSource.MIC); rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4); rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC); rec.setAudioChannels(1); rec.setAudioSamplingRate(16000); rec.setAudioEncodingBitRate(24000); rec.setOutputFile(file.getPath()); rec.prepare(); rec.start(); since = System.currentTimeMillis(); return true; }
        catch (Exception e) { App.trace("запись: " + e.getMessage()); drop(); return false; }
    }
    static byte[] finish() { if (rec == null) return null; byte[] b = null; try { rec.stop(); b = Files.readAllBytes(file.toPath()); } catch (Exception e) { /* слишком коротко */ } drop(); return b; }
    static void drop() { if (rec != null) { rec.release(); rec = null; } if (file != null) { file.delete(); file = null; } }

    static void toggle(String id, byte[] b) {
        if (id.equals(playing)) { silence(); changed.run(); return; } silence(); if (b == null) return;
        try { play = new MediaPlayer(); play.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()); play.setDataSource(new MediaDataSource() { public int readAt(long p, byte[] d, int o, int n) { if (p >= b.length) return -1; int k = (int) Math.min(n, b.length - p); System.arraycopy(b, (int) p, d, o, k); return k; } public long getSize() { return b.length; } public void close() { } }); play.setOnCompletionListener(m -> { silence(); changed.run(); }); play.prepare(); play.start(); playing = id; }
        catch (Exception e) { App.trace("не играет: " + e.getMessage()); silence(); } changed.run();
    }
    static void silence() { if (play != null) { play.release(); play = null; } playing = null; }

    /** Уменьшает фото и заново сохраняет: место съёмки и модель камеры из файла пропадают. */
    static byte[] photo(Activity a, Uri u) throws IOException {
        Bitmap b; if (Build.VERSION.SDK_INT >= 28) b = ImageDecoder.decodeBitmap(ImageDecoder.createSource(a.getContentResolver(), u), (d, i, s) -> { d.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE); int m = Math.max(i.getSize().getWidth(), i.getSize().getHeight()); if (m > 1600) d.setTargetSize(Math.max(1, i.getSize().getWidth() * 1600 / m), Math.max(1, i.getSize().getHeight() * 1600 / m)); });
        else { BitmapFactory.Options o = new BitmapFactory.Options(); o.inJustDecodeBounds = true; try (InputStream s = a.getContentResolver().openInputStream(u)) { BitmapFactory.decodeStream(s, null, o); } o.inSampleSize = Math.max(1, Integer.highestOneBit(Math.max(o.outWidth, o.outHeight) / 1200)); o.inJustDecodeBounds = false; try (InputStream s = a.getContentResolver().openInputStream(u)) { b = BitmapFactory.decodeStream(s, null, o); } if (b == null) throw new IOException("не картинка"); }
        for (int q = 82; ; q -= 12) { ByteArrayOutputStream o = new ByteArrayOutputStream(); b.compress(Bitmap.CompressFormat.JPEG, q, o); if (o.size() < 300_000) return o.toByteArray(); if (q < 40) { b = Bitmap.createScaledBitmap(b, Math.max(1, b.getWidth() * 2 / 3), Math.max(1, b.getHeight() * 2 / 3), true); q = 82; } }
    }
}
