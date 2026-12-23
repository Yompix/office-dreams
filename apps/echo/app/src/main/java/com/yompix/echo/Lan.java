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
    private static final int PORT = 47810, MAX = 8; private final Context c; private final String my = Bin.hex(Bin.random(8)); private volatile boolean on; private ServerSocket srv; private DatagramSocket udp; private WifiManager.MulticastLock ml; private final Map<String, Pipe> links = new ConcurrentHashMap<>(); private final Set<Pipe> all = ConcurrentHashMap.newKeySet();
    Lan(Context c) { this.c = c; }
    String state() { return links.size() + " подключено"; }
    void start() {
        on = true; ml = c.getApplicationContext().getSystemService(WifiManager.class).createMulticastLock("echo"); ml.setReferenceCounted(false); try { ml.acquire(); } catch (RuntimeException e) { /* не критично */ }
        try { srv = new ServerSocket(0); udp = new DatagramSocket(null); udp.setReuseAddress(true); udp.setBroadcast(true); udp.bind(new InetSocketAddress(PORT)); } catch (IOException e) { App.trace("Wi-Fi: " + e.getMessage()); return; }
        if (BuildConfig.DEBUG) App.trace("port " + srv.getLocalPort());
        run("lan-in", () -> { while (on) { Socket s = srv.accept(); if (!near(s.getInetAddress()) || links.size() >= MAX) { s.close(); continue; } run("lan-link", () -> talk(s, null)); } });
        run("lan-hear", () -> { byte[] b = new byte[64]; while (on) { DatagramPacket p = new DatagramPacket(b, b.length); udp.receive(p); String[] x = new String(b, 0, p.getLength(), StandardCharsets.US_ASCII).split(" "); if (x.length != 3 || !x[0].equals("ECHO1") || !x[1].matches("[0-9a-f]{16}") || !x[2].matches("[0-9]{1,5}") || !near(p.getAddress())) continue; if (my.compareTo(x[1]) < 0 && !links.containsKey(x[1]) && links.size() < MAX) join(x[1], p.getAddress(), Integer.parseInt(x[2])); } });
        run("lan-say", () -> { byte[] b = ("ECHO1 " + my + " " + srv.getLocalPort()).getBytes(StandardCharsets.US_ASCII); while (on) { for (NetworkInterface i : Collections.list(NetworkInterface.getNetworkInterfaces())) if (i.isUp() && !i.isLoopback()) for (InterfaceAddress a : i.getInterfaceAddresses()) if (a.getBroadcast() != null && near(a.getAddress())) try { udp.send(new DatagramPacket(b, b.length, a.getBroadcast(), PORT)); } catch (IOException e) { /* сеть пропала */ } Thread.sleep(4000); } });
    }
    private static boolean near(InetAddress a) { return a.isSiteLocalAddress() || a.isLinkLocalAddress() || BuildConfig.DEBUG && a.isLoopbackAddress(); }
    private final Set<String> joining = ConcurrentHashMap.newKeySet();
    private void join(String id, InetAddress a, int port) { if (port < 1 || port > 65535 || !joining.add(id)) return; run("lan-link", () -> { try { Socket s = new Socket(); s.connect(new InetSocketAddress(a, port), 4000); talk(s, id); } finally { joining.remove(id); } }); }
    void stop() { on = false; try { srv.close(); } catch (Exception e) { /* закрыт */ } if (udp != null) udp.close(); for (Pipe l : all) l.close(); if (ml.isHeld()) ml.release(); }
    private interface Job { void run() throws Exception; }
    private void run(String n, Job j) { Thread t = new Thread(() -> { try { j.run(); } catch (Exception e) { if (on && !n.equals("lan-link")) App.trace(n + ": " + e.getClass().getSimpleName()); } }, n); t.setDaemon(true); t.start(); }

    void check() { for (Pipe p : all) p.check(); }
    private void talk(Socket s, String peer) throws IOException { Pipe p = new Pipe(s); all.add(p); try { s.setTcpNoDelay(true); p.work(s.getInputStream(), s.getOutputStream(), my, peer, links, "через общую сеть Wi-Fi"); } finally { all.remove(p); } }
}
