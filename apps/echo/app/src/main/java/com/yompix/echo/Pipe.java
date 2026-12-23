package com.yompix.echo;

import com.yompix.echo.core.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.*;

/** Соединение-поток с одним соседом (Wi-Fi или Bluetooth): приветствие, кадры с длиной, пульс раз в 6 секунд. */
final class Pipe implements Link {
    private static final int SILENCE = 25_000; private final Closeable s; private final LinkedBlockingQueue<byte[]> q = new LinkedBlockingQueue<>(); private volatile long heard = System.nanoTime(); private volatile boolean dead; private final long born = System.nanoTime(); volatile boolean up;
    Pipe(Closeable s) { this.s = s; }
    @Override public int pending() { return q.size(); } @Override public void send(byte[] f) { if (!dead && q.size() < 2000) q.add(f); }
    void close() { dead = true; try { s.close(); } catch (IOException | RuntimeException e) { /* закрыт */ } q.add(new byte[0]); }
    /** Молчит дольше 25 секунд — сосед ушёл. */
    void check() { if ((System.nanoTime() - heard) / 1_000_000 > SILENCE) close(); }

    /** Работает, пока жива связь. peer — кого ждём, null — любого. */
    void work(InputStream in, OutputStream out, String my, String peer, Map<String, Pipe> links, String where) throws IOException {
        String id = null; try {
            DataOutputStream o = new DataOutputStream(new BufferedOutputStream(out, 4096)); DataInputStream i = new DataInputStream(new BufferedInputStream(in, 4096));
            o.write(my.getBytes(StandardCharsets.US_ASCII)); o.flush(); byte[] h = new byte[16]; i.readFully(h); id = new String(h, StandardCharsets.US_ASCII);
            if (!id.matches("[0-9a-f]{16}") || id.equals(my) || peer != null && !id.startsWith(peer) || links.putIfAbsent(id, this) != null) return; up = true; App.trace("соединились: " + where);
            Thread w = new Thread(() -> { try { while (!dead) { byte[] f = q.poll(6, TimeUnit.SECONDS); if (f == null) { o.writeInt(0); o.flush(); continue; } if (f.length == 0) return; o.writeInt(f.length); o.write(f); if (q.isEmpty()) { o.flush(); App.me.net.execute(() -> App.me.engine.drain()); } } } catch (IOException | InterruptedException e) { /* связь пропала */ } finally { close(); } }, "pipe-out"); w.setDaemon(true); w.start();
            App.me.net.execute(() -> App.me.engine.up(this)); while (!dead) { int n = i.readInt(); heard = System.nanoTime(); if (n == 0) continue; if (n < 0 || n > 500_000) return; byte[] f = new byte[n]; for (int k = 0; k < n; ) { int r = i.read(f, k, n - k); if (r < 0) return; k += r; heard = System.nanoTime(); } App.me.net.execute(() -> App.me.engine.frame(this, f)); }
        } finally { close(); if (up) { links.remove(id, this); App.trace("связь закончилась: " + where); App.me.net.execute(() -> App.me.engine.down(this)); } }
    }
}
