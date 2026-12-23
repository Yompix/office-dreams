package com.yompix.echo;

import android.content.Context;
import android.media.*;
import android.media.audiofx.*;
import android.os.*;
import com.yompix.echo.core.*;
import java.nio.ByteBuffer;
import java.util.concurrent.*;

/** Звук звонка: микрофон → AMR-WB 23,85 кбит/с → шифр → сосед. Размер кадра всегда одинаковый, по нему речь не угадать. */
final class Ring {
    private static final int RATE = 16000, FRAME = 640; private static final String MIME = "audio/amr-wb"; private final Context c; private final AudioManager am; private volatile boolean on, mute; private final LinkedBlockingDeque<byte[]> in = new LinkedBlockingDeque<>(); private Ringtone tone; private ToneGenerator beep; private Vibrator vib;
    Ring(Context c) { this.c = c; am = c.getSystemService(AudioManager.class); vib = c.getSystemService(Vibrator.class); }
    boolean muted() { return mute; } void mute(boolean m) { mute = m; }
    @SuppressWarnings("deprecation") boolean loud() { return am.isSpeakerphoneOn(); } @SuppressWarnings("deprecation") void loud(boolean v) { am.setSpeakerphoneOn(v); }

    /** Главный поток. */
    void state(Engine.Call k, int s) {
        quiet(); if (s == Engine.Call.IN) { if (am.getRingerMode() == AudioManager.RINGER_MODE_NORMAL) try { tone = RingtoneManager.getRingtone(c, RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)); if (tone != null) { if (Build.VERSION.SDK_INT >= 28) tone.setLooping(true); tone.play(); } } catch (RuntimeException e) { tone = null; } if (am.getRingerMode() != AudioManager.RINGER_MODE_SILENT) vib.vibrate(VibrationEffect.createWaveform(new long[]{0, 700, 900}, 0)); }
        else if (s == Engine.Call.OUT) try { beep = new ToneGenerator(AudioManager.STREAM_VOICE_CALL, 60); beep.startTone(ToneGenerator.TONE_SUP_RINGTONE); } catch (RuntimeException e) { beep = null; }
        else if (s == Engine.Call.TALK) { mute = false; in.clear(); on = true; am.setMode(AudioManager.MODE_IN_COMMUNICATION); loud(false); new Thread(this::mic, "mic").start(); new Thread(this::speaker, "speaker").start(); }
        else { on = false; loud(false); am.setMode(AudioManager.MODE_NORMAL); }
    }
    private void quiet() { if (tone != null) { tone.stop(); tone = null; } if (beep != null) { beep.release(); beep = null; } vib.cancel(); }
    void play(byte[] f) { if (!on) return; in.add(f); while (in.size() > 12) in.poll(); }   // отстали больше чем на полсекунды — догоняем

    private void mic() {
        android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_URGENT_AUDIO); AudioRecord r = null; MediaCodec e = null; AcousticEchoCanceler ec = null; NoiseSuppressor ns = null;
        try {
            r = new AudioRecord(MediaRecorder.AudioSource.VOICE_COMMUNICATION, RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, Math.max(FRAME * 8, AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)));
            if (AcousticEchoCanceler.isAvailable()) { ec = AcousticEchoCanceler.create(r.getAudioSessionId()); if (ec != null) ec.setEnabled(true); } if (NoiseSuppressor.isAvailable()) { ns = NoiseSuppressor.create(r.getAudioSessionId()); if (ns != null) ns.setEnabled(true); }
            MediaFormat f = MediaFormat.createAudioFormat(MIME, RATE, 1); f.setInteger(MediaFormat.KEY_BIT_RATE, 23850); e = MediaCodec.createEncoderByType(MIME); e.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE); e.start(); r.startRecording(); byte[] b = new byte[FRAME], two = new byte[122]; int have = 0; long pts = 0; MediaCodec.BufferInfo i = new MediaCodec.BufferInfo();
            while (on) { int n = 0; while (n < FRAME && on) { int k = r.read(b, n, FRAME - n); if (k <= 0) throw new IllegalStateException("микрофон " + k); n += k; } if (mute) java.util.Arrays.fill(b, (byte) 0); int x = e.dequeueInputBuffer(20_000); if (x >= 0) { ByteBuffer q = e.getInputBuffer(x); q.clear(); q.put(b); e.queueInputBuffer(x, 0, FRAME, pts, 0); pts += 20_000; }
                int o; while ((o = e.dequeueOutputBuffer(i, 0)) >= 0) { ByteBuffer q = e.getOutputBuffer(o); q.position(i.offset); int left = i.size; while (left >= 61) { q.get(two, have, 61); left -= 61; have += 61; if (have == 122) { App.me.engine.say(two.clone()); have = 0; } } e.releaseOutputBuffer(o, false); } }
        } catch (Exception x) { App.trace("микрофон: " + x.getClass().getSimpleName() + " " + x.getMessage()); }
        finally { if (ec != null) ec.release(); if (ns != null) ns.release(); if (r != null) r.release(); if (e != null) e.release(); }
    }
    private void speaker() {
        android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_URGENT_AUDIO); AudioTrack t = null; MediaCodec d = null;
        try {
            t = new AudioTrack.Builder().setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()).setAudioFormat(new AudioFormat.Builder().setSampleRate(RATE).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).setEncoding(AudioFormat.ENCODING_PCM_16BIT).build()).setBufferSizeInBytes(Math.max(FRAME * 6, AudioTrack.getMinBufferSize(RATE, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT))).build();
            d = MediaCodec.createDecoderByType(MIME); d.configure(MediaFormat.createAudioFormat(MIME, RATE, 1), null, null, 0); d.start(); t.play(); MediaCodec.BufferInfo i = new MediaCodec.BufferInfo(); long pts = 0; byte[] pcm = new byte[FRAME * 8]; boolean fill = true;
            while (on) { if (fill && in.size() < 3) { Thread.sleep(10); continue; } fill = false; byte[] f = in.poll(80, TimeUnit.MILLISECONDS); if (f == null) { fill = true; continue; }   // запас ~120 мс против рывков связи
                for (int k = 0; k + 61 <= f.length; k += 61) { int x = d.dequeueInputBuffer(20_000); if (x >= 0) { ByteBuffer q = d.getInputBuffer(x); q.clear(); q.put(f, k, 61); d.queueInputBuffer(x, 0, 61, pts, 0); pts += 20_000; } int o; while ((o = d.dequeueOutputBuffer(i, 5000)) >= 0) { ByteBuffer q = d.getOutputBuffer(o); q.position(i.offset); int n = Math.min(i.size, pcm.length); q.get(pcm, 0, n); d.releaseOutputBuffer(o, false); t.write(pcm, 0, n); } } }
        } catch (Exception x) { App.trace("динамик: " + x.getClass().getSimpleName() + " " + x.getMessage()); }
        finally { if (t != null) t.release(); if (d != null) d.release(); }
    }
}
