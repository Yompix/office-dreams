package com.yompix.echo.core;

import com.yompix.echo.core.Model.*;
import java.io.IOException;
import java.util.*;
import javax.crypto.Cipher;
import javax.crypto.spec.*;
import org.signal.libsignal.protocol.*;
import org.signal.libsignal.protocol.fingerprint.NumericFingerprintGenerator;
import org.signal.libsignal.protocol.kdf.HKDF;
import org.signal.libsignal.protocol.message.*;

/**
 * Мессенджер целиком, без Android. Каждое сообщение шифруется протоколом Signal (свой ключ на каждое сообщение),
 * затем кладётся в конверт, запечатанный ключом получателя: посредники не видят ни текста, ни отправителя.
 */
public final class Engine implements Mesh.Sink {
    public interface Listener {
        void message(Msg m); void changed(); void call(Call c); void voice(byte[] frame);
        default void log(String s) { }
    }
    public static final class Call { public static final int OUT = 0, IN = 1, TALK = 2, END = 3; public String peer, why = ""; public int state; public long since; byte[] id, key, tx, rx; int seq, got = -1; boolean caller; public int lost; }

    static final int GROUP_MAX = 16, TEXT = 1, MEDIA = 2, RECEIPT = 3, PROFILE = 4, GROUP = 5, CALL = 6, LEAVE = 7;
    private static final int ASK = 0, REPLY = 1, VIA_GROUP = 2, RESET = 3;
    private static final int OFFER = 0, ACCEPT = 1, HANG = 2, BUSY = 3;
    private static final long TOKEN_LIFE = 15 * 60_000L, GIVE_UP = 14 * 86400_000L, DAY = 86400_000L;
    private static final byte[] NONE = new byte[16]; private static final String SEAL = "echo/1/envelope";

    private final Store db; private final Listener ui; private final java.util.function.LongSupplier clock; private final Keys keys; private final Mesh mesh;
    private final Map<String, Long> tokens = new HashMap<>(), resets = new HashMap<>(); private Call call; private long lastClean; private String myId;

    public Engine(Store db, Listener ui, java.util.function.LongSupplier clock) { this.db = db; this.ui = ui; this.clock = clock; keys = new Keys(db); mesh = new Mesh(db, this, clock); if (keys.ready()) myId = idOf(pub()); }
    public static String idOf(byte[] key) { return Bin.hex(Arrays.copyOf(Bin.sha(Bin.utf("echo/1/id"), key), 16)); }
    private byte[] pub() { return keys.getIdentityKeyPair().getPublicKey().serialize(); }
    private long now() { return clock.getAsLong(); }

    // ---- я ----
    public synchronized boolean ready() { return keys.ready(); }
    public synchronized void create(String name) { if (!keys.ready()) keys.create(); myId = idOf(pub()); rename(name); }
    public synchronized void rename(String name) { db.put("me", "name", Bin.utf(Model.cut(name))); for (Contact c : contacts()) if (c.state == Contact.READY) push(c, new Bin.W().u8(PROFILE).str(name()).done(), null); }
    public synchronized String name() { byte[] b = db.get("me", "name"); return b == null ? "" : new String(b, java.nio.charset.StandardCharsets.UTF_8); }
    public String myId() { return myId; }

    /** Код для друга: мой ключ и одноразовый пропуск на 15 минут — по нему друг подтверждает, что видел мой экран. */
    public synchronized String qr() { byte[] t = Bin.random(16); tokens.put(Bin.hex(t), now() + TOKEN_LIFE); return "ECHO1:" + Base64.getUrlEncoder().withoutPadding().encodeToString(new Bin.W().bytes(pub()).raw(t).str(name()).done()); }

    /** Прочитал код друга. Возвращает друга или null, если это не наш код. */
    public synchronized Contact scan(String s) {
        try {
            if (s == null || !s.startsWith("ECHO1:")) return null; Bin.R r = new Bin.R(Base64.getUrlDecoder().decode(s.substring(6))); byte[] k = r.bytes(), t = r.raw(16); String n = Model.cut(r.str()); new IdentityKey(k); String id = idOf(k);
            if (id.equals(myId)) return null; Contact c = contact(id); byte[] ask = c == null ? new byte[0] : c.ask; if (c == null) { c = fresh(id, k, n); }
            c.verified = true; c.blocked = false; if (c.state == Contact.ASKS) c.state = Contact.WAIT; save(c); if (ask.length > 0) accept(id); else hello(c, ASK, t); ui.changed(); return contact(id);
        } catch (IOException | IllegalArgumentException | InvalidKeyException e) { return null; }
    }
    private Contact fresh(String id, byte[] k, String n) { Contact c = new Contact(); c.id = id; c.key = k; c.name = n.isEmpty() ? "Друг" : n; return c; }

    // ---- друзья ----
    public synchronized Contact contact(String id) { return id == null ? null : Contact.unpack(db.get("con", id)); }
    private void save(Contact c) { db.put("con", c.id, c.pack()); }
    public synchronized List<Contact> contacts() { List<Contact> r = new ArrayList<>(); for (String k : db.keys("con")) { Contact c = contact(k); if (c != null && !c.blocked) r.add(c); } return r; }
    public synchronized void accept(String id) { Contact c = contact(id); if (c == null || c.ask.length == 0) return; byte[] a = c.ask; c.ask = new byte[0]; save(c); start(c, a); hello(contact(id), REPLY, NONE); ui.changed(); }
    public synchronized void block(String id) { Contact c = contact(id); if (c == null) return; if (call != null && call.peer.equals(id)) hang(); c.blocked = true; c.state = Contact.WAIT; c.verified = false; c.ask = new byte[0]; save(c); db.del("ses", id); clear(id); dropOut(id); ui.changed(); }
    public synchronized void verify(String id, boolean v) { Contact c = contact(id); if (c == null) return; c.verified = v; save(c); ui.changed(); }
    /** 60 цифр: одинаковы у обоих — значит, между вами никого нет. */
    public synchronized String safety(String id) { try { Contact c = contact(id); return new NumericFingerprintGenerator(5200).createFor(2, Bin.unhex(myId), keys.getIdentityKeyPair().getPublicKey(), Bin.unhex(id), new IdentityKey(c.key)).getDisplayableFingerprint().getDisplayText(); } catch (InvalidKeyException e) { return ""; } }

    private void hello(Contact c, int kind, byte[] token) {
        long at = now(); byte[] was = db.get("me", "hello"); try { if (was != null) at = Math.max(at, new Bin.R(was).i64() + 1); } catch (IOException e) { /* пусто */ } db.put("me", "hello", new Bin.W().i64(at).done());   // всегда новее прошлой, даже если часы перевели
        byte[] body = new Bin.W().i64(at).bytes(pub()).str(name()).u8(kind).raw(token).bytes(Keys.pack(keys.bundle(now()))).done();
        byte[] sig = keys.getIdentityKeyPair().getPrivateKey().calculateSignature(signed(c.key, body)); envelope(c, new Bin.W().u8(1).bytes(body).raw(sig).done());
        db.put("hi", c.id, new Bin.W().i64(now()).u8(kind).raw(token).done());
    }
    private static byte[] signed(byte[] to, byte[] body) { return new Bin.W().str("echo/1/hello").bytes(to).bytes(body).done(); }

    private void gotHello(Bin.R r) throws IOException, InvalidKeyException {
        byte[] body = r.bytes(), sig = r.rest(); Bin.R b = new Bin.R(body); long ts = b.i64(); byte[] k = b.bytes(); String n = Model.cut(b.str()); int kind = b.u8(); byte[] token = b.raw(16), bundle = b.bytes();
        if (!new IdentityKey(k).getPublicKey().verifySignature(signed(pub(), body), sig)) return; String id = idOf(k); if (id.equals(myId)) return;
        Contact c = contact(id); if (c != null && (c.blocked && !fresh(token) || ts <= c.hello)) return;
        boolean met = kind == ASK && fresh(token); if (c == null) { c = fresh(id, k, n); c.state = Contact.ASKS; } c.hello = ts; if (met) { c.verified = true; c.blocked = false; }
        boolean friend = met || c.state != Contact.ASKS || kind == VIA_GROUP && sharesGroup(token, id);
        if (!friend) { if (kind != ASK) return; c.ask = bundle; save(c); ui.changed(); return; }
        if (kind == VIA_GROUP && c.state == Contact.ASKS) c.viaGroup = true;
        boolean answer = kind != REPLY; save(c); start(c, bundle); if (answer) hello(contact(id), REPLY, NONE); ui.changed();
    }
    private boolean fresh(byte[] t) { Long till = tokens.get(Bin.hex(t)); return till != null && till > now(); }

    /** Начинает новую цепочку ключей и отправляет всё, что ждало. */
    private void start(Contact c, byte[] bundle) {
        try { new SessionBuilder(keys, addr(c.id), addr(myId)).process(Keys.unpack(bundle, new IdentityKey(c.key)), java.time.Instant.ofEpochMilli(now())); }
        catch (InvalidKeyException | UntrustedIdentityException | IOException e) { ui.log("ключи не подошли"); return; }
        c.state = Contact.READY; c.ask = new byte[0]; save(c); push(c, new Bin.W().u8(PROFILE).str(name()).done(), null);
        for (String k : db.keys("out")) if (k.startsWith(c.id)) { Out o = out(k); if (o != null) { if (!o.pkt.isEmpty()) mesh.forget(o.pkt); o.pkt = encrypt(c, o.body); o.at = now(); db.put("out", k, o.pack()); } }
    }
    private static SignalProtocolAddress addr(String id) { return new SignalProtocolAddress(id, 1); }

    // ---- конверты ----
    private static byte[] hint(byte[] key, long day) { return Arrays.copyOf(Bin.hmac(key, new Bin.W().str("echo/1/hint").i64(day).done()), 8); }
    private String envelope(Contact c, byte[] inside) {
        try { long at = now() / 60_000 * 60_000; byte[] h = hint(c.key, at / DAY), aad = new Bin.W().raw(h).i64(at).done(); byte[] s = new IdentityKey(c.key).getPublicKey().seal(Bin.pad(inside), SEAL, aad); return mesh.send(new Mesh.Packet(h, at, s, Mesh.HOPS)); }
        catch (InvalidKeyException e) { throw new IllegalStateException(e); }
    }
    private String encrypt(Contact c, byte[] body) {
        try { CiphertextMessage m = new SessionCipher(keys, addr(myId), addr(c.id)).encrypt(Bin.pad(body), java.time.Instant.ofEpochMilli(now())); return envelope(c, new Bin.W().u8(2).raw(Bin.unhex(myId)).u8(m.getType()).raw(m.serialize()).done()); }
        catch (NoSessionException | UntrustedIdentityException e) { return ""; }
    }

    private static final class Out { String msg, pkt = ""; long first, at; byte[] body;
        byte[] pack() { return new Bin.W().str(msg).str(pkt).i64(first).i64(at).bytes(body).done(); } }
    private Out out(String k) { byte[] b = db.get("out", k); if (b == null) return null; try { Bin.R r = new Bin.R(b); Out o = new Out(); o.msg = r.str(); o.pkt = r.str(); o.first = r.i64(); o.at = r.i64(); o.body = r.bytes(); return o; } catch (IOException e) { return null; } }
    /** msg != null — сообщение ждёт подтверждения и отправляется снова, пока не дойдёт. */
    private void push(Contact c, byte[] body, String msg) {
        if (msg == null) { if (c.state == Contact.READY) encrypt(c, body); return; }
        Out o = new Out(); o.msg = msg; o.first = o.at = now(); o.body = body; if (c.state == Contact.READY) o.pkt = encrypt(c, body); db.put("out", c.id + msg, o.pack()); if (!o.pkt.isEmpty()) db.put("pk2", o.pkt, Bin.utf(msg));
    }
    private void dropOut(String peer) { for (String k : db.keys("out")) if (k.startsWith(peer)) { Out o = out(k); if (o != null) mesh.forget(o.pkt); db.del("out", k); } }

    @Override public boolean mine(Mesh.Packet p) {
        if (!keys.ready()) return false; long d = p.created / DAY; if (!Arrays.equals(p.hint, hint(pub(), d))) return false;
        byte[] in; try { in = Bin.unpad(keys.getIdentityKeyPair().getPrivateKey().open(p.sealed, SEAL, new Bin.W().raw(p.hint).i64(p.created).done())); } catch (InvalidMessageException | IllegalArgumentException | IOException e) { return false; }
        db.atomic(() -> { try { Bin.R r = new Bin.R(in); int t = r.u8(); if (t == 1) gotHello(r); else if (t == 2) gotSignal(r); } catch (IOException | InvalidKeyException | RuntimeException e) { ui.log("не разобрал конверт: " + e.getClass().getSimpleName()); } });
        return true;
    }
    private void gotSignal(Bin.R r) throws IOException {
        String id = Bin.hex(r.raw(16)); int type = r.u8(); byte[] b = r.rest(); Contact c = contact(id); if (c == null || c.blocked) return; byte[] body;
        try { SessionCipher s = new SessionCipher(keys, addr(myId), addr(id)); body = Bin.unpad(type == CiphertextMessage.PREKEY_TYPE ? s.decrypt(new PreKeySignalMessage(b)) : s.decrypt(new SignalMessage(b))); }
        catch (DuplicateMessageException e) { return; }
        catch (InvalidMessageException | InvalidVersionException | LegacyMessageException | InvalidKeyException | InvalidKeyIdException | NoSessionException | UntrustedIdentityException e) {
            ui.log("не расшифровалось: " + e.getClass().getSimpleName()); Long was = resets.get(id); if (c.state == Contact.READY && (was == null || now() - was > 600_000)) { resets.put(id, now()); hello(c, RESET, NONE); } return; }
        if (c.state == Contact.ASKS) return; if (c.state == Contact.WAIT) { c.state = Contact.READY; save(c); }
        content(c, new Bin.R(body));
    }

    private void content(Contact c, Bin.R r) throws IOException {
        int type = r.u8(); switch (type) {
            case TEXT: case MEDIA: {
                String id = Bin.hex(r.raw(16)); byte[] g = r.raw(16); String gid = Arrays.equals(g, NONE) ? null : "g" + Bin.hex(g); long ts = r.i64(); int ttl = r.i32(); receipt(c, 0, List.of(id));
                if (gid != null) { Group x = group(gid); if (x == null || x.left || !x.keys.containsKey(c.id)) return; } if (db.get("got", c.id + id) != null) return; db.put("got", c.id + id, new Bin.W().i64(now()).done());
                Msg m = new Msg(); m.id = id; m.from = c.id; m.chat = gid == null ? c.id : gid; m.ts = Math.min(ts, now()); m.ttl = ttl; m.status = Msg.DELIVERED;
                if (type == TEXT) m.text = r.str(); else { m.kind = r.u8() == Msg.VOICE ? Msg.VOICE : Msg.PHOTO; m.dur = r.i32(); db.put("blob", id, r.bytes()); }
                put(m); ui.message(m); ui.changed(); break; }
            case RECEIPT: { int read = r.u8(); for (int n = r.count(500); n > 0; n--) delivered(c, Bin.hex(r.raw(16)), read == 1); ui.changed(); break; }
            case PROFILE: { String n = Model.cut(r.str()); if (!n.isEmpty()) { c.name = n; save(c); ui.changed(); } break; }
            case GROUP: gotGroup(c, Group.unpack(r.rest())); break;
            case LEAVE: { Group g = group("g" + Bin.hex(r.raw(16))); if (g != null && !c.id.equals(g.owner) && g.keys.remove(c.id) != null) { save(g); note(g.id, c.name + " выходит из группы"); } break; }
            case CALL: gotCall(c, r); break;
        }
    }
    private void receipt(Contact c, int read, List<String> ids) { Bin.W w = new Bin.W().u8(RECEIPT).u8(read).i32(ids.size()); for (String i : ids) w.raw(Bin.unhex(i)); push(c, w.done(), null); }
    private void delivered(Contact c, String id, boolean read) {
        Out o = out(c.id + id); if (o != null) { if (!o.pkt.isEmpty()) { mesh.forget(o.pkt); db.del("pk2", o.pkt); } db.del("out", c.id + id); }
        String k = str("idx", id); Msg m = k == null ? null : msg(k); if (m == null || !m.mine || !(m.chat.equals(c.id) || m.chat.startsWith("g") && group(m.chat) != null && group(m.chat).keys.containsKey(c.id))) return;
        boolean all = true; if (m.chat.startsWith("g")) { read = false; for (String x : db.keys("out")) if (x.endsWith(id)) all = false; } int s = read ? Msg.READ : all ? Msg.DELIVERED : m.status; if (s > m.status || m.status == Msg.FAILED) { m.status = s; if (read && m.ttl > 0 && m.expire == 0) m.expire = now() + m.ttl * 1000L; db.put("m:" + m.chat, m.key(), m.pack()); }
    }
    @Override public void taken(String pkt) { String id = str("pk2", pkt); if (id == null) return; db.del("pk2", pkt); String k = str("idx", id); Msg m = k == null ? null : msg(k); if (m != null && m.status == Msg.QUEUED) { m.status = Msg.SENT; db.put("m:" + m.chat, m.key(), m.pack()); ui.changed(); } }
    private String str(String t, String k) { byte[] b = db.get(t, k); return b == null ? null : new String(b, java.nio.charset.StandardCharsets.UTF_8); }

    // ---- переписка ----
    private void put(Msg m) { db.put("m:" + m.chat, m.key(), m.pack()); db.put("idx", m.id, Bin.utf(m.chat + "|" + m.key())); if (!m.mine) db.put("new:" + m.chat, m.id, new byte[0]); if (m.expire > 0) db.put("exp", m.id, new byte[0]); }
    private Msg msg(String idx) { int i = idx.indexOf('|'); return Msg.unpack(db.get("m:" + idx.substring(0, i), idx.substring(i + 1))); }
    private void note(String chat, String text) { Msg m = new Msg(); m.id = Bin.hex(Bin.random(16)); m.chat = chat; m.from = myId; m.mine = true; m.kind = Msg.NOTE; m.ts = now(); m.text = text; m.status = Msg.READ; put(m); ui.changed(); }
    public synchronized List<Msg> messages(String chat, String before, int limit) { List<Msg> r = new ArrayList<>(); for (byte[] b : db.page("m:" + chat, before, limit)) { Msg m = Msg.unpack(b); if (m != null && (m.expire == 0 || m.expire > now())) r.add(m); } return r; }
    public String keyOf(Msg m) { return m.key(); }
    public synchronized byte[] blob(String id) { return db.get("blob", id); }

    public synchronized Msg sendText(String chat, String text) { text = text.trim(); if (text.isEmpty()) return null; if (text.length() > 8000) text = text.substring(0, 8000); return send(chat, Msg.TEXT, text, null, 0); }
    public synchronized Msg sendMedia(String chat, int kind, byte[] data, int dur) { return data.length > Mesh.MAX - 20_000 ? null : send(chat, kind, "", data, dur); }
    private Msg send(String chat, int kind, String text, byte[] data, int dur) {
        Group g = group(chat); Contact c = g == null ? contact(chat) : null; if (g == null && (c == null || c.blocked || c.state == Contact.ASKS) || g != null && g.left) return null;
        Msg m = new Msg(); byte[] id = Bin.random(16); m.id = Bin.hex(id); m.chat = chat; m.from = myId; m.mine = m.seen = true; m.ts = now(); m.kind = kind; m.text = text; m.dur = dur; m.ttl = g == null ? c.ttl : g.ttl; if (g != null && m.ttl > 0) m.expire = m.ts + m.ttl * 1000L;
        Bin.W w = new Bin.W().u8(data == null ? TEXT : MEDIA).raw(id).raw(g == null ? NONE : Bin.unhex(g.id.substring(1))).i64(m.ts).i32(m.ttl); if (data == null) w.str(text); else w.u8(kind).i32(dur).bytes(data); byte[] body = w.done();
        db.atomic(() -> { put(m); if (data != null) db.put("blob", m.id, data); if (c != null) push(c, body, m.id); else for (String x : g.keys.keySet()) { Contact p = contact(x); if (p != null && !p.blocked && !x.equals(myId)) push(p, body, m.id); } });
        ui.changed(); return m;
    }
    public synchronized void read(String chat) {
        List<String> n = db.keys("new:" + chat); if (n.isEmpty()) return; List<String> ids = new ArrayList<>();
        for (String id : n) { String k = str("idx", id); Msg m = k == null ? null : msg(k); if (m == null) continue; m.seen = true; if (m.ttl > 0 && m.expire == 0) { m.expire = now() + m.ttl * 1000L; } db.put("m:" + chat, m.key(), m.pack()); if (m.expire > 0) db.put("exp", id, new byte[0]); ids.add(id); }
        db.drop("new:" + chat); Contact c = contact(chat); if (c != null) for (int i = 0; i < ids.size(); i += 400) receipt(c, 1, ids.subList(i, Math.min(ids.size(), i + 400))); ui.changed();
    }
    public synchronized void delete(Msg m) { db.del("m:" + m.chat, m.key()); db.del("idx", m.id); db.del("blob", m.id); db.del("exp", m.id); db.del("new:" + m.chat, m.id); for (String k : db.keys("out")) if (k.endsWith(m.id)) { Out o = out(k); if (o != null) mesh.forget(o.pkt); db.del("out", k); } ui.changed(); }
    public synchronized void clear(String chat) { for (byte[] b : db.page("m:" + chat, null, Integer.MAX_VALUE)) { Msg m = Msg.unpack(b); if (m != null) { db.del("idx", m.id); db.del("blob", m.id); db.del("exp", m.id); } } db.drop("m:" + chat); db.drop("new:" + chat); ui.changed(); }
    public synchronized void timer(String chat, int seconds) { Contact c = contact(chat); if (c != null) { c.ttl = seconds; save(c); } Group g = group(chat); if (g != null) { g.ttl = seconds; save(g); } ui.changed(); }
    public synchronized List<Chat> chats() {
        List<Chat> r = new ArrayList<>(); for (Contact c : contacts()) { if (c.viaGroup && db.page("m:" + c.id, null, 1).isEmpty()) continue; Chat x = new Chat(); x.id = c.id; x.name = c.name; x.contact = c; r.add(x); }
        for (Group g : groups()) { Chat x = new Chat(); x.id = g.id; x.name = g.name; x.group = true; r.add(x); }
        for (Chat x : r) { List<byte[]> l = db.page("m:" + x.id, null, 1); x.last = l.isEmpty() ? null : Msg.unpack(l.get(0)); x.unread = db.keys("new:" + x.id).size(); }
        r.sort((a, b) -> Long.compare(b.last == null ? 0 : b.last.ts, a.last == null ? 0 : a.last.ts)); return r;
    }

    // ---- группы: каждому участнику — своё шифрование ----
    public synchronized Group group(String id) { byte[] b = id == null || !id.startsWith("g") ? null : db.get("grp", id); try { return b == null ? null : Group.unpack(b); } catch (IOException e) { return null; } }
    public synchronized List<Group> groups() { List<Group> r = new ArrayList<>(); for (String k : db.keys("grp")) { Group g = group(k); if (g != null && !g.left) r.add(g); } return r; }
    private void save(Group g) { db.put("grp", g.id, g.pack()); }
    public synchronized Group makeGroup(String name, List<String> ids) {
        Group g = new Group(); g.id = "g" + Bin.hex(Bin.random(16)); g.name = Model.cut(name); g.owner = myId; g.version = 1; g.keys.put(myId, pub()); g.names.put(myId, name()); return grow(g, ids) ? g : null;
    }
    public synchronized boolean addToGroup(String id, List<String> ids) { Group g = group(id); if (g == null || !g.owner.equals(myId)) return false; g.version++; return grow(g, ids); }
    private boolean grow(Group g, List<String> ids) {
        for (String i : ids) { Contact c = contact(i); if (c != null && c.state == Contact.READY) { g.keys.put(i, c.key); g.names.put(i, c.name); } } if (g.keys.size() > GROUP_MAX) return false; save(g); note(g.id, "Группа «" + g.name + "»: " + g.keys.size() + " чел."); share(g); return true;
    }
    private void share(Group g) { byte[] b = new Bin.W().u8(GROUP).raw(g.pack()).done(); for (String i : g.keys.keySet()) { Contact c = contact(i); if (c != null) push(c, b, Bin.hex(Bin.random(16))); } }
    public synchronized void leave(String id) { Group g = group(id); if (g == null) return; byte[] b = new Bin.W().u8(LEAVE).raw(Bin.unhex(id.substring(1))).done(); for (String i : g.keys.keySet()) { Contact c = contact(i); if (c != null) push(c, b, null); } g.left = true; save(g); clear(id); ui.changed(); }
    private void gotGroup(Contact from, Group g) {
        if (!g.id.matches("g[0-9a-f]{32}") || !g.owner.equals(from.id) || !g.keys.containsKey(from.id) || !g.keys.containsKey(myId)) return; Group old = group(g.id); if (old != null && (!old.owner.equals(from.id) || old.version >= g.version || old.left)) return;
        g.ttl = old == null ? 0 : old.ttl; g.left = false; save(g); note(g.id, old == null ? from.name + " добавляет тебя в группу" : "В группе " + g.keys.size() + " чел.");
        for (String i : g.keys.keySet()) if (!i.equals(myId)) { Contact c = contact(i); if (c == null) { c = fresh(i, g.keys.get(i), g.names.get(i)); c.viaGroup = true; save(c); } if (c.state != Contact.READY && !c.blocked) { c.state = Contact.WAIT; save(c); hello(c, VIA_GROUP, Bin.unhex(g.id.substring(1))); } }
    }
    private boolean sharesGroup(byte[] token, String id) { Group g = group("g" + Bin.hex(token)); return g != null && !g.left && g.keys.containsKey(id); }

    // ---- звонки: только когда рядом, до трёх прыжков ----
    public synchronized Call call() { return call; }
    public synchronized boolean ring(String id) { Contact c = contact(id); if (call != null || c == null || c.state != Contact.READY || mesh.links() == 0) return false; call = new Call(); call.peer = id; call.caller = true; call.id = Bin.random(16); call.key = Bin.random(32); call.since = now(); signal(c, OFFER, call.key); ui.call(call); return true; }
    public synchronized void answer() { if (call == null || call.state != Call.IN) return; byte[] k = Bin.random(32); signal(contact(call.peer), ACCEPT, k); talk(call.key, k); }
    public synchronized void hang() { if (call != null) { signal(contact(call.peer), HANG, NONE); end(call.state == Call.IN ? "Отклонён" : call.state == Call.OUT ? "Отменён" : "Завершён"); } }
    private void signal(Contact c, int op, byte[] key) { if (c != null) push(c, new Bin.W().u8(CALL).raw(call.id).u8(op).i64(now()).bytes(key).done(), null); mesh.drain(); }
    private void talk(byte[] a, byte[] b) { byte[] ikm = new byte[64]; System.arraycopy(a, 0, ikm, 0, 32); System.arraycopy(b, 0, ikm, 32, 32); byte[] k = HKDF.deriveSecrets(ikm, call.id, Bin.utf("echo/1/call"), 64), x = Arrays.copyOf(k, 32), y = Arrays.copyOfRange(k, 32, 64); call.tx = call.caller ? x : y; call.rx = call.caller ? y : x; call.key = null; call.state = Call.TALK; call.since = heard = now(); mesh.calling = true; ui.call(call); }
    private long heard;
    private void end(String why) { Call c = call; call = null; mesh.calling = false; if (c == null) return; long s = c.state == Call.TALK ? (now() - c.since) / 1000 : -1; c.why = why; boolean missed = c.state == Call.IN && !why.equals("Отклонён"); c.state = Call.END; c.tx = c.rx = c.key = null; ui.call(c); note(c.peer, missed ? "Пропущенный звонок" : s >= 0 ? String.format(Locale.ROOT, "Звонок %d:%02d", s / 60, s % 60) : "Звонок: " + why.toLowerCase(Locale.ROOT)); mesh.drain(); }
    private void gotCall(Contact c, Bin.R r) throws IOException {
        byte[] id = r.raw(16); int op = r.u8(); long ts = r.i64(); byte[] key = r.bytes(); boolean same = call != null && Arrays.equals(call.id, id) && call.peer.equals(c.id);
        if (op == OFFER) { if (key.length != 32) return; if (Math.abs(now() - ts) > 45_000) { note(c.id, "Пропущенный звонок"); return; } if (call != null) { Call was = call; call = new Call(); call.id = id; signal(c, BUSY, NONE); call = was; return; } call = new Call(); call.peer = c.id; call.id = id; call.key = key; call.state = Call.IN; call.since = now(); ui.call(call); }
        else if (op == ACCEPT && same && call.state == Call.OUT && key.length == 32) talk(call.key, key);
        else if (op == HANG && same) end(call.state == Call.IN ? "Не отвечен" : call.state == Call.OUT ? "Отклонён" : "Завершён");
        else if (op == BUSY && same && call.state == Call.OUT) end("Занято");
    }
    private static byte[] gcm(int mode, byte[] key, byte[] id, int dir, int seq, byte[] d) throws java.security.GeneralSecurityException { Cipher c = Cipher.getInstance("AES/GCM/NoPadding"); c.init(mode, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, new Bin.W().i64(0).i32(seq).done())); c.updateAAD(new Bin.W().raw(id).u8(dir).i32(seq).done()); return c.doFinal(d); }
    /** Кусочек голоса, 20–60 мс. */
    public synchronized void say(byte[] frame) { if (call == null || call.state != Call.TALK) return; int dir = call.caller ? 0 : 1; try { mesh.sendAudio(call.id, dir, call.seq, gcm(Cipher.ENCRYPT_MODE, call.tx, call.id, dir, call.seq, frame)); call.seq++; } catch (java.security.GeneralSecurityException e) { hang(); } }
    @Override public void audio(byte[] id, int dir, int seq, byte[] d) { if (call == null || call.state != Call.TALK || !Arrays.equals(id, call.id) || dir == (call.caller ? 0 : 1) || seq <= call.got) return; try { byte[] f = gcm(Cipher.DECRYPT_MODE, call.rx, id, dir, seq, d); call.lost += seq - call.got - 1; call.got = seq; heard = now(); ui.voice(f); } catch (java.security.GeneralSecurityException e) { /* подделка */ } }

    // ---- связь ----
    public synchronized void up(Link l) { mesh.up(l); ui.changed(); }
    public synchronized void down(Link l) { mesh.down(l); ui.changed(); }
    public synchronized void frame(Link l, byte[] f) { mesh.frame(l, f); }
    public synchronized void drain() { mesh.drain(); }
    public synchronized int near() { return mesh.links(); }

    /** Раз в секунду. */
    public synchronized void tick() {
        mesh.drain(); long t = now();
        if (call != null) { if (call.state != Call.TALK && t - call.since > 45_000) { if (call.state == Call.OUT) { signal(contact(call.peer), HANG, NONE); end("Нет ответа"); } else end("Не отвечен"); } else if (call.state == Call.TALK && t - heard > 15_000) { signal(contact(call.peer), HANG, NONE); end("Связь пропала"); } }
        for (String id : db.keys("exp")) { String k = str("idx", id); Msg m = k == null ? null : msg(k); if (m == null) db.del("exp", id); else if (m.expire > 0 && m.expire <= t) delete(m); }
        if (t - lastClean < 60_000) return; lastClean = t; tokens.values().removeIf(x -> x < t); if (!keys.ready()) return; mesh.clean();
        for (String k : db.keys("out")) { Out o = out(k); if (o == null) { db.del("out", k); continue; } if (t - o.first > GIVE_UP) { fail(o); if (!o.pkt.isEmpty()) mesh.forget(o.pkt); db.del("out", k); continue; }
            Contact c = contact(k.substring(0, 32)); if (c != null && c.state == Contact.READY && (o.pkt.isEmpty() || !mesh.holds(o.pkt))) { o.pkt = encrypt(c, o.body); o.at = t; db.put("out", k, o.pack()); } }
        for (Contact c : contacts()) if (c.state == Contact.WAIT) { byte[] h = db.get("hi", c.id); try { if (h != null) { Bin.R r = new Bin.R(h); if (t - r.i64() > Mesh.LIFE) { int kind = r.u8(); hello(c, kind, r.raw(16)); } } } catch (IOException e) { /* пусто */ } }
        for (String k : db.keys("got")) try { if (t - new Bin.R(db.get("got", k)).i64() > GIVE_UP + 4 * DAY) db.del("got", k); } catch (IOException e) { db.del("got", k); }
        for (String k : db.keys("pk2")) if (!mesh.holds(k)) db.del("pk2", k);
    }
    private void fail(Out o) { String k = str("idx", o.msg); Msg m = k == null ? null : msg(k); if (m != null && m.status < Msg.DELIVERED) { m.status = Msg.FAILED; db.put("m:" + m.chat, m.key(), m.pack()); ui.changed(); } }
}
