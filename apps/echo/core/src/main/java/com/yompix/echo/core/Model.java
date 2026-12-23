package com.yompix.echo.core;

import java.io.IOException;
import java.util.*;

/** Друзья, группы, сообщения. */
public final class Model {
    private Model() {}

    public static final class Contact {
        public static final int WAIT = 0, READY = 1, ASKS = 2;   // ждём ответа · можно писать · просится в друзья
        public String id, name; public byte[] key; public int state; public boolean verified, viaGroup, blocked; public long hello; public int ttl; public byte[] ask = {};
        byte[] pack() { return new Bin.W().u8(1).str(id).str(name).bytes(key).u8(state).u8((verified ? 1 : 0) | (viaGroup ? 2 : 0) | (blocked ? 4 : 0)).i64(hello).i32(ttl).bytes(ask).done(); }
        static Contact unpack(byte[] b) { if (b == null) return null; try { Bin.R r = new Bin.R(b); r.u8(); Contact c = new Contact(); c.id = r.str(); c.name = r.str(); c.key = r.bytes(); c.state = r.u8(); int f = r.u8(); c.verified = (f & 1) != 0; c.viaGroup = (f & 2) != 0; c.blocked = (f & 4) != 0; c.hello = r.i64(); c.ttl = r.i32(); c.ask = r.bytes(); return c; } catch (IOException e) { return null; } }
    }
    public static final class Group {
        public String id, name, owner; public int version, ttl; public boolean left; public final LinkedHashMap<String, byte[]> keys = new LinkedHashMap<>(); public final Map<String, String> names = new HashMap<>();
        byte[] pack() { Bin.W w = new Bin.W().u8(1).str(id).str(name).str(owner).i32(version).i32(ttl).u8(left ? 1 : 0).i32(keys.size()); for (String k : keys.keySet()) w.bytes(keys.get(k)).str(names.getOrDefault(k, "")); return w.done(); }
        static Group unpack(byte[] b) throws IOException { Bin.R r = new Bin.R(b); r.u8(); Group g = new Group(); g.id = r.str(); g.name = cut(r.str()); g.owner = r.str(); g.version = r.i32(); g.ttl = r.i32(); g.left = r.u8() == 1; for (int n = r.count(Engine.GROUP_MAX); n > 0; n--) { byte[] k = r.bytes(); String id = Engine.idOf(k); g.keys.put(id, k); g.names.put(id, cut(r.str())); } return g; }
    }
    public static final class Msg {
        public static final int TEXT = 0, VOICE = 1, PHOTO = 2, NOTE = 3;   // NOTE — служебная строка: звонок, «добавил в группу»
        public static final int QUEUED = 0, SENT = 1, DELIVERED = 2, READ = 3, FAILED = 4;
        public String id, chat, from, text = ""; public long ts, expire; public int kind, dur, status, ttl; public boolean mine, seen;
        String key() { return String.format(Locale.ROOT, "%015d", ts) + id; }
        byte[] pack() { return new Bin.W().u8(1).str(id).str(chat).str(from).str(text).i64(ts).i64(expire).i32(kind).i32(dur).i32(status).i32(ttl).u8((mine ? 1 : 0) | (seen ? 2 : 0)).done(); }
        static Msg unpack(byte[] b) { if (b == null) return null; try { Bin.R r = new Bin.R(b); r.u8(); Msg m = new Msg(); m.id = r.str(); m.chat = r.str(); m.from = r.str(); m.text = r.str(); m.ts = r.i64(); m.expire = r.i64(); m.kind = r.i32(); m.dur = r.i32(); m.status = r.i32(); m.ttl = r.i32(); int f = r.u8(); m.mine = (f & 1) != 0; m.seen = (f & 2) != 0; return m; } catch (IOException e) { return null; } }
    }
    public static final class Chat { public String id, name; public boolean group; public Msg last; public int unread; public Contact contact; }

    static String cut(String s) { s = s.replaceAll("[\\p{Cntrl}\\u200E\\u200F\\u202A-\\u202E\\u2066-\\u2069]", " ").trim(); return s.length() > 40 ? s.substring(0, 40) : s; }
}
