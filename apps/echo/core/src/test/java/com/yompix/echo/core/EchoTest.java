package com.yompix.echo.core;

import static org.junit.Assert.*;
import com.yompix.echo.core.Model.*;
import java.util.*;
import org.junit.*;

/** Несколько «телефонов» в одной программе с настоящим шифрованием libsignal. */
public class EchoTest {
    static long time; static final ArrayDeque<Runnable> net = new ArrayDeque<>(); static final List<byte[]> air = new ArrayList<>(); static int dropAudio;
    static class Phone implements Engine.Listener {
        final Store.Memory db = new Store.Memory(); Engine e = new Engine(db, this, () -> time); final List<Msg> got = new ArrayList<>(); final List<byte[]> voice = new ArrayList<>(); final List<String> log = new ArrayList<>(); final Map<Phone, L> links = new HashMap<>(); Engine.Call last; int lastState = -1;
        Phone(String n) { e.create(n); }
        public void message(Msg m) { got.add(m); } public void changed() { } public void call(Engine.Call c) { last = c; lastState = c.state; } public void voice(byte[] f) { voice.add(f); } public void log(String s) { log.add(s); }
        String text() { return got.get(got.size() - 1).text; }
        int status(Msg m) { for (Msg x : e.messages(m.chat, null, 1000)) if (x.id.equals(m.id)) return x.status; return -1; }
    }
    static class L implements Link { final Phone to; L back; boolean on = true; L(Phone t) { to = t; } public int pending() { return 0; } public void send(byte[] f) { air.add(f); net.add(() -> { if (on) for (byte[] c : Chunker.split(f)) { byte[] j = in.join(c); if (j != null) to.e.frame(back, j); } }); } final Chunker in = new Chunker(); }
    static void link(Phone a, Phone b) { L x = new L(b), y = new L(a); x.back = y; y.back = x; a.links.put(b, x); b.links.put(a, y); a.e.up(x); b.e.up(y); run(); }
    static void cut(Phone a, Phone b) { L x = a.links.remove(b), y = b.links.remove(a); x.on = y.on = false; a.e.down(x); b.e.down(y); }
    static void run() { while (!net.isEmpty()) net.poll().run(); }
    static void wait(long ms, Phone... p) { time += ms; for (Phone x : p) x.e.tick(); run(); }
    static void friends(Phone a, Phone b) { assertNotNull(a.e.scan(b.e.qr())); run(); assertEquals(Contact.READY, a.e.contact(b.e.myId()).state); assertEquals(Contact.READY, b.e.contact(a.e.myId()).state); }
    static boolean onAir(String s) { byte[] n = Bin.utf(s); for (byte[] f : air) outer: for (int i = 0; i + n.length <= f.length; i++) { for (int j = 0; j < n.length; j++) if (f[i + j] != n[j]) continue outer; return true; } return false; }
    static boolean onAir(byte[] n) { for (byte[] f : air) outer: for (int i = 0; i + n.length <= f.length; i++) { for (int j = 0; j < n.length; j++) if (f[i + j] != n[j]) continue outer; return true; } return false; }
    Phone a, b, c, d;
    @Before public void start() { time = 1_798_000_000_000L; net.clear(); air.clear(); a = new Phone("Аня"); b = new Phone("Боря"); c = new Phone("Вика"); d = new Phone("Гена"); }

    @Test public void oneScanMakesBothFriends() { link(a, b); friends(a, b); assertTrue(a.e.contact(b.e.myId()).verified); assertTrue(b.e.contact(a.e.myId()).verified); assertEquals("Аня", b.e.contact(a.e.myId()).name); assertEquals(a.e.safety(b.e.myId()), b.e.safety(a.e.myId())); assertEquals(60, a.e.safety(b.e.myId()).length()); }

    @Test public void textBothWaysWithReceipts() {
        link(a, b); friends(a, b); Msg m = a.e.sendText(b.e.myId(), "Привет, это секрет"); run(); assertEquals("Привет, это секрет", b.text()); assertEquals(Msg.DELIVERED, a.status(m)); b.e.read(a.e.myId()); run(); assertEquals(Msg.READ, a.status(m));
        b.e.sendText(a.e.myId(), "И тебе"); run(); assertEquals("И тебе", a.text()); for (int i = 0; i < 60; i++) { a.e.sendText(b.e.myId(), "a" + i); b.e.sendText(a.e.myId(), "b" + i); } run(); assertEquals(61, b.got.size()); assertEquals(61, a.got.size());
    }
    @Test public void nothingReadableOnAir() {
        link(a, b); friends(a, b); a.e.sendText(b.e.myId(), "Сверхсекретный текст 777"); run(); assertFalse(onAir("Сверхсекретный")); assertFalse(onAir("777")); assertFalse(onAir("Аня")); assertFalse(onAir("Боря"));
        assertFalse("ключ отправителя виден", onAir(Arrays.copyOfRange(new Keys(a.db).getIdentityKeyPair().getPublicKey().serialize(), 1, 33))); assertFalse("id отправителя виден", onAir(Bin.unhex(a.e.myId()))); assertFalse("id получателя виден", onAir(Bin.unhex(b.e.myId())));
    }
    @Test public void sameTextNeverLooksTheSame() { link(a, b); friends(a, b); air.clear(); a.e.sendText(b.e.myId(), "да"); a.e.sendText(b.e.myId(), "да"); run(); Set<String> s = new HashSet<>(); int n = 0; for (byte[] f : air) if (f[0] == Mesh.PKT) { n++; s.add(Bin.hex(Bin.sha(f))); } assertEquals(n, s.size()); }

    @Test public void chainThroughStrangers() { link(a, b); friends(a, b); cut(a, b); link(a, c); link(c, d); link(d, b); Msg m = a.e.sendText(b.e.myId(), "через двоих"); run(); assertEquals("через двоих", b.text()); assertEquals(Msg.DELIVERED, a.status(m)); assertEquals(0, c.got.size() + d.got.size()); }
    @Test public void strangerCarriesItInPocket() { link(a, b); friends(a, b); cut(a, b); Msg m = a.e.sendText(b.e.myId(), "потом"); assertEquals(Msg.QUEUED, a.status(m)); link(a, c); assertEquals(Msg.SENT, a.status(m)); cut(a, c); wait(5 * 3600_000L, a, b, c); link(c, b); assertEquals("потом", b.text()); cut(c, b); link(c, a); assertEquals(Msg.DELIVERED, a.status(m)); }
    @Test public void survivesRestart() { link(a, b); friends(a, b); cut(a, b); a.e.sendText(b.e.myId(), "до перезапуска"); a.e = new Engine(a.db, a, () -> time); b.e = new Engine(b.db, b, () -> time); link(a, b); assertEquals("до перезапуска", b.text()); a.e.sendText(b.e.myId(), "после"); run(); assertEquals("после", b.text()); }
    @Test public void weekApartStillArrivesOnce() { link(a, b); friends(a, b); cut(a, b); Msg m = a.e.sendText(b.e.myId(), "неделя"); for (int i = 0; i < 7; i++) wait(86400_000L, a, b); link(a, b); wait(61_000, a, b); assertEquals(1, b.got.size()); assertEquals(Msg.DELIVERED, a.status(m)); }
    @Test public void givesUpHonestly() { link(a, b); friends(a, b); cut(a, b); Msg m = a.e.sendText(b.e.myId(), "никогда"); for (int i = 0; i < 16; i++) wait(86400_000L, a); assertEquals(Msg.FAILED, a.status(m)); }

    @Test public void photoAndVoice() { link(a, b); friends(a, b); byte[] p = Bin.random(250_000), v = Bin.random(60_000); assertNotNull(a.e.sendMedia(b.e.myId(), Msg.PHOTO, p, 0)); a.e.sendMedia(b.e.myId(), Msg.VOICE, v, 12); run(); assertEquals(2, b.got.size()); assertArrayEquals(p, b.e.blob(b.got.get(0).id)); assertArrayEquals(v, b.e.blob(b.got.get(1).id)); assertEquals(12, b.got.get(1).dur); assertNull(a.e.sendMedia(b.e.myId(), Msg.PHOTO, new byte[500_000], 0)); }

    @Test public void strangerMustBeAccepted() {
        String old = b.e.qr(); time += 16 * 60_000L; link(a, b); assertNotNull(a.e.scan(old)); run(); Contact x = b.e.contact(a.e.myId()); assertEquals(Contact.ASKS, x.state); assertFalse(x.verified); a.e.sendText(b.e.myId(), "ку"); run(); assertEquals(0, b.got.size()); assertNull(b.e.sendText(a.e.myId(), "нет"));
        b.e.accept(a.e.myId()); run(); assertEquals("ку", b.text()); assertFalse(b.e.contact(a.e.myId()).verified);
    }
    @Test public void blockedIsSilent() { link(a, b); friends(a, b); b.e.block(a.e.myId()); a.e.sendText(b.e.myId(), "эй"); run(); assertEquals(0, b.got.size()); assertTrue(b.e.contacts().isEmpty()); friends(a, b); a.e.sendText(b.e.myId(), "снова"); run(); assertEquals("снова", b.text()); }
    @Test public void tamperedAndReplayedPacketsDie() {
        link(a, b); friends(a, b); air.clear(); a.e.sendText(b.e.myId(), "раз"); run(); assertEquals(1, b.got.size()); List<byte[]> pk = new ArrayList<>(); for (byte[] f : air) if (f[0] == Mesh.PKT) pk.add(f); assertFalse(pk.isEmpty()); L evil = new L(c); evil.back = evil; b.e.up(evil);
        for (byte[] f : pk) { b.e.frame(evil, f); for (int i = 1; i < f.length; i += 37) { byte[] g = f.clone(); g[i] ^= 1; b.e.frame(evil, g); } } Random r = new Random(1); for (int i = 0; i < 3000; i++) { byte[] g = new byte[r.nextInt(300)]; r.nextBytes(g); if (g.length > 0) g[0] = (byte) (1 + r.nextInt(4)); b.e.frame(evil, g); } net.clear(); assertEquals(1, b.got.size()); a.e.sendText(b.e.myId(), "два"); run(); assertEquals("два", b.text());
    }
    @Test public void brokenSessionHealsItself() { link(a, b); friends(a, b); b.db.drop("ses"); Msg m = a.e.sendText(b.e.myId(), "сквозь поломку"); run(); assertEquals("сквозь поломку", b.text()); assertEquals(1, b.got.size()); assertEquals(Msg.DELIVERED, a.status(m)); b.e.sendText(a.e.myId(), "ок"); run(); assertEquals("ок", a.text()); }

    @Test public void groupOfFriendsWhoDontKnowEachOther() {
        link(a, b); link(a, c); link(a, d); friends(a, b); friends(a, c); friends(a, d); Group g = a.e.makeGroup("Наши", List.of(b.e.myId(), c.e.myId())); run(); assertEquals(1, b.e.groups().size()); assertEquals(1, c.e.groups().size()); assertEquals(0, d.e.groups().size());
        Msg m = b.e.sendText(g.id, "всем"); run(); assertEquals("всем", a.text()); assertEquals("всем", c.text()); assertEquals(0, d.got.size()); assertEquals(Msg.DELIVERED, b.status(m)); assertTrue(c.e.contact(b.e.myId()).viaGroup);
        a.e.addToGroup(g.id, List.of(d.e.myId())); run(); c.e.sendText(g.id, "с Геной"); run(); assertEquals("с Геной", d.text()); assertEquals("с Геной", b.text()); assertFalse(b.e.addToGroup(g.id, List.of()));
        c.e.leave(g.id); run(); int n = c.got.size(); a.e.sendText(g.id, "без Вики"); run(); assertEquals("без Вики", b.text()); assertEquals(n, c.got.size());
    }
    @Test public void disappearing() { link(a, b); friends(a, b); a.e.timer(b.e.myId(), 30); Msg m = a.e.sendText(b.e.myId(), "сгорит"); run(); wait(40_000, a, b); assertTrue(b.e.messages(a.e.myId(), null, 9).stream().anyMatch(x -> x.text.equals("сгорит"))); b.e.read(a.e.myId()); run(); wait(31_000, a, b); assertFalse(b.e.messages(a.e.myId(), null, 9).stream().anyMatch(x -> x.text.equals("сгорит"))); assertEquals(-1, a.status(m)); assertTrue(b.db.keys("idx").isEmpty()); }

    @Test public void callThroughOneStranger() {
        link(a, b); friends(a, b); cut(a, b); link(a, c); link(c, b); assertTrue(a.e.ring(b.e.myId())); run(); assertEquals(Engine.Call.IN, b.lastState); b.e.answer(); run(); assertEquals(Engine.Call.TALK, a.lastState); assertEquals(Engine.Call.TALK, b.lastState); air.clear(); byte[] f = Bin.random(61);
        for (int i = 0; i < 100; i++) { a.e.say(f); b.e.say(f); run(); } assertEquals(100, a.voice.size()); assertEquals(100, b.voice.size()); assertArrayEquals(f, b.voice.get(99)); assertFalse(onAir(f)); assertEquals(0, c.voice.size()); a.e.hang(); run(); assertEquals(Engine.Call.END, b.lastState); assertNull(b.e.call()); assertNull(a.e.call());
    }
    @Test public void callBusyMissedAndLost() {
        link(a, b); link(b, c); friends(a, b); friends(c, b); a.e.ring(b.e.myId()); run(); c.e.ring(b.e.myId()); run(); assertEquals("Занято", c.last.why); assertNotNull(b.e.call()); wait(46_000, a, b, c); assertNull(a.e.call()); assertNull(b.e.call()); assertTrue(b.e.messages(a.e.myId(), null, 9).stream().anyMatch(x -> x.text.equals("Пропущенный звонок")));
        a.e.ring(b.e.myId()); run(); b.e.answer(); run(); cut(a, b); wait(16_000, a, b); assertNull(a.e.call()); assertEquals("Связь пропала", b.last.why);
        a.e.ring(b.e.myId()); assertNull("без соседей звонить нельзя", a.e.call());
    }
    @Test public void doubleRingDoesNotHang() { link(a, b); friends(a, b); a.e.ring(b.e.myId()); b.e.ring(a.e.myId()); run(); wait(46_000, a, b); assertNull(a.e.call()); assertNull(b.e.call()); }
}
