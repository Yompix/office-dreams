package com.yompix.echo.core;

import com.yompix.echo.core.Model.*;
import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;

/** Второй «телефон» для проверки приложения: подключается к Lan.java. Команды — строками в стандартный ввод. */
public final class Peer implements Engine.Listener {
    static Engine e; static int voice; static final ExecutorService net = Executors.newSingleThreadExecutor(); static void say(String s) { System.out.println(s); System.out.flush(); }
    public void message(Msg m) { say("MSG " + (m.chat.startsWith("g") ? "group " : "") + m.kind + " " + m.text + (m.kind == 0 ? "" : " bytes=" + e.blob(m.id).length)); } public void changed() { } public void log(String s) { say("LOG " + s); }
    public void call(Engine.Call c) { say("CALL state=" + c.state + " " + c.why); } public void voice(byte[] f) { if (voice++ % 50 == 0) say("VOICE " + voice + " size=" + f.length); byte[] g = f.clone(); net.execute(() -> e.say(g)); }
    public static void main(String[] a) throws Exception {
        e = new Engine(new Store.Memory(), new Peer(), System::currentTimeMillis); e.create(a[1]); Socket s = new Socket("127.0.0.1", Integer.parseInt(a[0])); s.setTcpNoDelay(true); DataOutputStream o = new DataOutputStream(s.getOutputStream()); DataInputStream i = new DataInputStream(s.getInputStream()); o.write((a.length > 2 ? a[2] : Bin.hex(Bin.random(8))).getBytes()); o.flush(); i.readFully(new byte[16]); LinkedBlockingQueue<byte[]> q = new LinkedBlockingQueue<>();
        Link l = new Link() { public int pending() { return q.size(); } public void send(byte[] f) { q.add(f); } }; Thread w = new Thread(() -> { try { while (true) { byte[] f = q.poll(5, TimeUnit.SECONDS); if (f == null) o.writeInt(0); else { o.writeInt(f.length); o.write(f); } o.flush(); } } catch (Exception x) { say("LINK " + x); } }); w.setDaemon(true); w.start(); e.up(l); say("UP");
        Thread r = new Thread(() -> { try { while (true) { int n = i.readInt(); if (n == 0) continue; byte[] f = new byte[n]; i.readFully(f); net.execute(() -> e.frame(l, f)); } } catch (Exception x) { say("DOWN " + x); } }); r.setDaemon(true); r.start(); Executors.newSingleThreadScheduledExecutor(x -> { Thread t = new Thread(x); t.setDaemon(true); return t; }).scheduleAtFixedRate(e::tick, 1, 1, TimeUnit.SECONDS);
        BufferedReader in = new BufferedReader(new InputStreamReader(System.in)); for (String c; (c = in.readLine()) != null; ) { String[] p = c.split(" ", 2); String id = e.contacts().isEmpty() ? null : e.contacts().get(0).id; try { switch (p[0]) { case "qr": say("QR " + e.qr()); break; case "say": say("SENT " + (e.sendText(id, p[1]) != null)); break; case "group": say("GROUP " + e.makeGroup(p[1], List.of(id)).id); break; case "gsay": e.sendText(e.groups().get(0).id, p[1]); break; case "photo": say("PHOTO " + (e.sendMedia(id, Msg.PHOTO, Files.readAllBytes(Path.of(p[1])), 0) != null)); break; case "voice": say("VOICE " + (e.sendMedia(id, Msg.VOICE, Files.readAllBytes(Path.of(p[1])), 3) != null)); break; case "read": e.read(id); break; case "ring": say("RING " + e.ring(id)); break; case "answer": e.answer(); break; case "hang": e.hang(); break; case "status": List<Msg> m = e.messages(id, null, 50); for (Msg x : m) if (x.mine) say("ST " + x.status + " " + x.text); say("FRIEND " + e.contact(id).name + " ok=" + e.contact(id).verified + " " + e.safety(id)); break; case "quit": System.exit(0); } } catch (Exception x) { say("ERR " + x); } }
        Thread.sleep(Long.MAX_VALUE);
    }
}
