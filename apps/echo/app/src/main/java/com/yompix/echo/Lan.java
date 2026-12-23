package com.yompix.echo;

import android.content.Context;
import android.net.wifi.WifiManager;
import com.yompix.echo.core.*;
import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.*;

/** Телефоны в одной сети Wi-Fi или у раздающего точку доступа (интернет не нужен). Соединяемся только с местными адресами. */
final class Lan {
    private static final int PORT = 47810, MAX = 8; private final Context c; private final String my = Bin.hex(Bin.random(8)); private volatile boolean on; private ServerSocket srv; private DatagramSocket udp; private WifiManager.MulticastLock ml; private final Map<String, L> links = new ConcurrentHashMap<>();
    Lan(Context c) { this.c = c; }
    String state() { return links.size() + " подключено"; }
    void start() {
        on = true; ml = c.getApplicationContext().getSystemService(WifiManager.class).createMulticastLock("echo"); ml.setReferenceCounted(false); try { ml.acquire(); } catch (RuntimeException e) { /* не критично */ }
        try { srv = new ServerSocket(0); udp = new DatagramSocket(null); udp.setReuseAddress(true); udp.setBroadcast(true); udp.bind(new InetSocketAddress(PORT)); } catch (IOException e) { App.trace("Wi-Fi: " + e.getMessage()); return; }
        if (BuildConfig.DEBUG) App.trace("port " + srv.getLocalPort());
        run("lan-in", () -> { while (on) { Socket s = srv.accept(); if (!near(s.getInetAddress()) || links.size() >= MAX) { s.close(); continue; } run("lan-link", () -> new L(s).work(null)); } });
        run("lan-hear", () -> { byte[] b = new byte[64]; while (on) { DatagramPacket p = new DatagramPacket(b, b.length); udp.receive(p); String[] x = new String(b, 0, p.getLength(), StandardCharsets.US_ASCII).split(" "); if (x.length != 3 || !x[0].equals("ECHO1") || !x[1].matches("[0-9a-f]{16}") || !x[2].matches("[0-9]{1,5}") || !near(p.getAddress())) continue; if (my.compareTo(x[1]) < 0 && !links.containsKey(x[1]) && links.size() < MAX) join(x[1], p.getAddress(), Integer.parseInt(x[2])); } });
        run("lan-say", () -> { byte[] b = ("ECHO1 " + my + " " + srv.getLocalPort()).getBytes(StandardCharsets.US_ASCII); while (on) { for (NetworkInterface i : Collections.list(NetworkInterface.getNetworkInterfaces())) if (i.isUp() && !i.isLoopback()) for (InterfaceAddress a : i.getInterfaceAddresses()) if (a.getBroadcast() != null && near(a.getAddress())) try { udp.send(new DatagramPacket(b, b.length, a.getBroadcast(), PORT)); } catch (IOException e) { /* сеть пропала */ } Thread.sleep(4000); } });
    }
    private static boolean near(InetAddress a) { return a.isSiteLocalAddress() || a.isLinkLocalAddress() || BuildConfig.DEBUG && a.isLoopbackAddress(); }
    private final Set<String> joining = ConcurrentHashMap.newKeySet();
    private void join(String id, InetAddress a, int port) { if (port < 1 || port > 65535 || !joining.add(id)) return; run("lan-link", () -> { try { Socket s = new Socket(); s.connect(new InetSocketAddress(a, port), 4000); new L(s).work(id); } finally { joining.remove(id); } }); }
    void stop() { on = false; try { srv.close(); } catch (Exception e) { /* закрыт */ } if (udp != null) udp.close(); for (L l : links.values()) l.close(); if (ml.isHeld()) ml.release(); }
    private interface Job { void run() throws Exception; }
    private void run(String n, Job j) { Thread t = new Thread(() -> { try { j.run(); } catch (Exception e) { if (on && !n.equals("lan-link")) App.trace(n + ": " + e.getClass().getSimpleName()); } }, n); t.setDaemon(true); t.start(); }

    private final class L implements Link {
        final Socket s; final LinkedBlockingQueue<byte[]> q = new LinkedBlockingQueue<>(); String id; L(Socket s) { this.s = s; }
        public int pending() { return q.size(); } public void send(byte[] f) { if (q.size() < 2000) q.add(f); }
        void close() { try { s.close(); } catch (IOException e) { /* закрыт */ } q.add(new byte[0]); }
        void work(String peer) throws IOException {
            boolean up = false; try {
                s.setTcpNoDelay(true); s.setSoTimeout(20_000); DataOutputStream o = new DataOutputStream(new BufferedOutputStream(s.getOutputStream())); DataInputStream i = new DataInputStream(new BufferedInputStream(s.getInputStream()));
                o.write(my.getBytes(StandardCharsets.US_ASCII)); o.flush(); byte[] h = new byte[16]; i.readFully(h); id = new String(h, StandardCharsets.US_ASCII); if (!id.matches("[0-9a-f]{16}") || id.equals(my) || peer != null && !peer.equals(id) || links.putIfAbsent(id, this) != null) return; up = true; App.trace("рядом телефон в этой же сети Wi-Fi");
                run("lan-link", () -> { try { while (true) { byte[] f = q.poll(6, TimeUnit.SECONDS); if (f == null) { o.writeInt(0); o.flush(); continue; } if (f.length == 0) return; o.writeInt(f.length); o.write(f); if (q.isEmpty()) { o.flush(); App.me.net.execute(() -> App.me.engine.drain()); } } } finally { s.close(); } });
                App.me.net.execute(() -> App.me.engine.up(this)); while (on) { int n = i.readInt(); if (n == 0) continue; if (n < 0 || n > 500_000) return; byte[] f = new byte[n]; i.readFully(f); App.me.net.execute(() -> App.me.engine.frame(this, f)); }
            } finally { close(); if (up) { links.remove(id, this); App.me.net.execute(() -> App.me.engine.down(this)); } }
        }
    }
}
