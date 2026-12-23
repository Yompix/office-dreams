package com.yompix.echo.core;

import java.io.IOException;
import java.util.*;

/**
 * Цепочка: каждый телефон хранит чужие запечатанные конверты трое суток и отдаёт их всем, кого встретит.
 * Прочитать конверт или узнать отправителя посредник не может. Вызывать только под замком Engine.
 */
final class Mesh {
    static final int INV = 1, WANT = 2, PKT = 3, AUDIO = 4;
    static final long LIFE = 72 * 3600_000L, SKEW = 24 * 3600_000L;
    static final int MAX = 400_000, HOPS = 12, AUDIO_HOPS = 3; static final long ROOM = 40_000_000L, PER_LINK = 15_000_000L;

    interface Sink { boolean mine(Packet p); void taken(String id); void audio(byte[] call, int dir, int seq, byte[] data); }

    static final class Packet {
        final byte[] hint, sealed; final long created; final int ttl; final String id;
        Packet(byte[] hint, long created, byte[] sealed, int ttl) { this.hint = hint; this.created = created; this.sealed = sealed; this.ttl = ttl; id = Bin.hex(Arrays.copyOf(Bin.sha(hint, new Bin.W().i64(created).done(), sealed), 16)); }
        byte[] pack(int t) { return new Bin.W().u8(1).u8(t).raw(hint).i64(created).bytes(sealed).done(); }
        static Packet unpack(byte[] b) throws IOException { Bin.R r = new Bin.R(b); if (r.u8() != 1) throw new IOException("версия"); int t = r.u8(); byte[] h = r.raw(8); long c = r.i64(); return new Packet(h, c, r.bytes(), Math.min(t, HOPS)); }
    }
    private static final class Peer { final LinkedHashSet<String> queue = new LinkedHashSet<>(), asked = new LinkedHashSet<>(); long got, since; }
    private static final class Meta { final long created; final int size; Meta(long c, int s) { created = c; size = s; } }

    private final Store db; private final Sink sink; private final java.util.function.LongSupplier clock;
    private final Map<Link, Peer> peers = new LinkedHashMap<>(); private final LinkedHashMap<String, Meta> have = new LinkedHashMap<>(); private long bytes;
    private final Map<String, Integer> lastSeq = new LinkedHashMap<>(); private final Map<String, Link> route = new HashMap<>();
    boolean calling;   // во время звонка большие файлы ждут

    Mesh(Store db, Sink sink, java.util.function.LongSupplier clock) {
        this.db = db; this.sink = sink; this.clock = clock;
        for (String id : db.keys("pkt")) try { byte[] b = db.get("pkt", id); keep(id, Packet.unpack(b).created, b.length); } catch (IOException e) { db.del("pkt", id); }
        clean();
    }
    private void keep(String id, long c, int n) { have.put(id, new Meta(c, n)); bytes += n; }
    int links() { return peers.size(); }
    boolean holds(String id) { return have.containsKey(id); }

    void up(Link l) { if (peers.containsKey(l)) return; Peer p = new Peer(); p.since = clock.getAsLong(); peers.put(l, p); List<String> ids = new ArrayList<>(have.keySet()); for (int i = 0; i < ids.size(); i += 1000) l.send(ids(INV, ids.subList(i, Math.min(ids.size(), i + 1000)))); }
    void down(Link l) { peers.remove(l); route.values().removeIf(x -> x == l); }

    /** Свой новый конверт. */
    String send(Packet p) { store(p, HOPS); return p.id; }
    void forget(String id) { Meta m = have.remove(id); if (m != null) { bytes -= m.size; db.del("pkt", id); } }

    private void store(Packet p, int ttl) {
        byte[] b = p.pack(ttl); db.put("pkt", p.id, b); db.put("seen", p.id, new Bin.W().i64(p.created).done()); keep(p.id, p.created, b.length);
        for (Map.Entry<Link, Peer> e : peers.entrySet()) if (!e.getValue().asked.contains(p.id)) e.getKey().send(ids(INV, List.of(p.id)));
        while (bytes > ROOM) forget(have.keySet().iterator().next());
    }
    private static byte[] ids(int type, List<String> l) { Bin.W w = new Bin.W().u8(type).i32(l.size()); for (String s : l) w.raw(Bin.unhex(s)); return w.done(); }

    void frame(Link l, byte[] f) {
        Peer p = peers.get(l); if (p == null || f.length == 0) return;
        try { Bin.R r = new Bin.R(f); switch (r.u8()) {
            case INV: { List<String> need = new ArrayList<>(); for (int n = r.count(5000); n > 0; n--) { String id = Bin.hex(r.raw(16)); if (db.get("seen", id) == null && p.asked.size() < 20000 && p.asked.add(id)) need.add(id); } if (!need.isEmpty()) l.send(ids(WANT, need)); break; }
            case WANT: for (int n = r.count(5000); n > 0; n--) { String id = Bin.hex(r.raw(16)); if (have.containsKey(id)) p.queue.add(id); } drain(l, p); break;
            case PKT: packet(l, p, r.rest()); break;
            case AUDIO: audio(l, r, f); break;
        } } catch (IOException e) { /* мусор от соседа */ }
    }
    private void packet(Link l, Peer p, byte[] b) throws IOException {
        if (b.length > MAX) return; long now = clock.getAsLong(); if (now - p.since > 3600_000L) { p.since = now; p.got = 0; } if ((p.got += b.length) > PER_LINK) return;
        Packet k = Packet.unpack(b); if (!p.asked.contains(k.id) || db.get("seen", k.id) != null || now - k.created > LIFE || k.created - now > SKEW) return;
        if (sink.mine(k)) { db.put("seen", k.id, new Bin.W().i64(k.created).done()); return; }
        if (k.ttl > 1) store(k, k.ttl - 1); else db.put("seen", k.id, new Bin.W().i64(k.created).done());
    }
    private void drain(Link l, Peer p) {
        Iterator<String> i = p.queue.iterator(); while (i.hasNext() && l.pending() < (calling ? 1 : 4)) { String id = i.next(); i.remove(); byte[] b = db.get("pkt", id); if (b == null) continue; l.send(new Bin.W().u8(PKT).raw(b).done()); sink.taken(id); }
    }
    void drain() { for (Map.Entry<Link, Peer> e : new ArrayList<>(peers.entrySet())) drain(e.getKey(), e.getValue()); }

    // ---- голос звонка: идёт сразу, не хранится, до трёх прыжков ----
    void sendAudio(byte[] call, int dir, int seq, byte[] data) { out(null, Bin.hex(call), dir, new Bin.W().u8(AUDIO).u8(AUDIO_HOPS).u8(dir).raw(call).i32(seq).raw(data).done()); }
    private void out(Link from, String call, int dir, byte[] f) {
        Link known = route.get(call + (1 - dir)); if (known != null && peers.containsKey(known) && known != from) { if (known.pending() < 8) known.send(f); return; }
        for (Link x : peers.keySet()) if (x != from && x.pending() < 8) x.send(f);
    }
    private void audio(Link l, Bin.R r, byte[] f) throws IOException {
        int ttl = r.u8(), dir = r.u8(); byte[] call = r.raw(16); int seq = r.i32(); if (dir > 1 || f.length > 2000) return;
        String c = Bin.hex(call), k = c + dir; Integer was = lastSeq.get(k); if (was != null && seq <= was) return;
        sink.audio(call, dir, seq, r.rest()); lastSeq.remove(k); lastSeq.put(k, seq); route.put(k, l);
        if (lastSeq.size() > 64) { String old = lastSeq.keySet().iterator().next(); lastSeq.remove(old); route.remove(old); }
        if (ttl > 1 && peers.size() > 1) { byte[] g = f.clone(); g[1] = (byte) (Math.min(ttl, AUDIO_HOPS) - 1); out(l, c, dir, g); }
    }

    void clean() {
        long now = clock.getAsLong(); for (String id : new ArrayList<>(have.keySet())) if (now - have.get(id).created > LIFE) forget(id);
        for (String id : db.keys("seen")) try { if (now - new Bin.R(db.get("seen", id)).i64() > LIFE + SKEW) db.del("seen", id); } catch (IOException e) { db.del("seen", id); }
    }
}
