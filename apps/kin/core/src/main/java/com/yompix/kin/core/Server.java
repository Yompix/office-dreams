package com.yompix.kin.core;

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicLong;

/** Маленький веб-сервер в телефоне: отдаёт файлы (с докачкой) и принимает (кусками, с докачкой). Всё — только по адресу с секретным ключом. */
public final class Server implements Closeable {
    static final int BLOCK = 256 * 1024; public static final int PORT = 4747; private static final int CONNS = 64;
    public interface Watch { void changed(); void got(String path, long size); }

    /** Кто подключался: для строки «Скачивает: iPhone». */
    public static final class Guest { public final String ip; public volatile String kind = "Устройство"; public volatile long seen; final Map<Item, AtomicLong> took = new ConcurrentHashMap<>(); Guest(String ip) { this.ip = ip; } }
    public static final class Up { public final String path, mime; public final long size; public volatile long got; volatile long last = now(); volatile boolean done; volatile Socket via; Store.Out out; Up(String p, String m, long s) { path = p; mime = m; size = s; } }

    private final ServerSocket ss; private final Store store; private final Watch watch; private final String title; public final String key; private volatile String code; private final byte[] page;
    private final List<Item> items = new CopyOnWriteArrayList<>(); private final Map<String, Guest> guests = new ConcurrentHashMap<>(); private final Map<String, Up> ups = new ConcurrentHashMap<>(); private final Set<Socket> socks = ConcurrentHashMap.newKeySet(); private final ExecutorService pool = Executors.newCachedThreadPool(r -> { Thread t = new Thread(r, "kin"); t.setDaemon(true); return t; });
    public final AtomicLong sent = new AtomicLong(), received = new AtomicLong(); private volatile long active = now(); private volatile boolean closed; private int wrong; private long minute;

    public Server(Store store, Watch watch, String title, String key) throws IOException {
        this.store = store; this.watch = watch; this.title = title; this.key = key; code = newCode(); page = page(); ServerSocket s = null;
        for (int p = PORT; s == null; p++) { ServerSocket t = new ServerSocket(); try { t.setReuseAddress(true); t.bind(new InetSocketAddress(p < PORT + 5 ? p : 0), 64); s = t; } catch (BindException e) { t.close(); if (p > PORT + 5) throw e; } }
        ss = s; Thread t = new Thread(this::accept, "kin-in"); t.setDaemon(true); t.start();
    }
    private static final SecureRandom RND = new SecureRandom();
    public static String newKey() { byte[] b = new byte[12]; RND.nextBytes(b); return Base64.getUrlEncoder().withoutPadding().encodeToString(b); }
    private static String newCode() { return String.format(Locale.ROOT, "%06d", RND.nextInt(1_000_000)); }
    /** В режиме «без сети» ключ выводится из пароля сети: приложению хватает одного кода. */
    public static String keyOf(String pass) { try { return Base64.getUrlEncoder().withoutPadding().encodeToString(Arrays.copyOf(MessageDigest.getInstance("SHA-256").digest(("kin1:" + pass).getBytes(StandardCharsets.UTF_8)), 12)); } catch (NoSuchAlgorithmException e) { throw new IllegalStateException(e); } }
    private static long now() { return System.nanoTime() / 1_000_000; }
    private static byte[] page() throws IOException { try (InputStream i = Server.class.getResourceAsStream("/kin.html")) { ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[8192]; for (int n; (n = i.read(b)) > 0; ) o.write(b, 0, n); return o.toByteArray(); } }

    public int port() { return ss.getLocalPort(); } public String code() { return code; } public List<Item> items() { return items; } public Collection<Guest> guests() { return guests.values(); } public Collection<Up> ups() { return ups.values(); }
    /** Сколько раз файл скачали целиком. */
    public int taken(Item f) { int n = 0; for (Guest g : guests.values()) { AtomicLong t = g.took.get(f); if (t != null && t.get() >= f.size()) n++; } return n; }
    public long idle() { return now() - active; }
    public synchronized void add(Item f) { Set<String> had = new HashSet<>(); for (Item i : items) had.add(i.path().toLowerCase(Locale.ROOT)); String p = Names.free(Names.clean(f.path()), x -> had.contains(x.toLowerCase(Locale.ROOT))); items.add(p.equals(f.path()) ? f : new Item() { public String path() { return p; } public long size() { return f.size(); } public String mime() { return f.mime(); } public InputStream open(long o) throws IOException { return f.open(o); } }); active = now(); }
    @Override public void close() { closed = true; try { ss.close(); } catch (IOException e) { /* закрыт */ } for (Socket s : socks) quiet(s); for (Up u : ups.values()) synchronized (u) { if (!u.done && u.out != null) u.out.drop(); u.done = true; } pool.shutdownNow(); }
    private static void quiet(Closeable c) { try { c.close(); } catch (IOException e) { /* закрыт */ } }
    /** Раз в секунду: забытые недокачанные приёмы убрать. */
    public void tick() { for (Map.Entry<String, Up> e : ups.entrySet()) { Up u = e.getValue(); if (!u.done && now() - u.last > 15 * 60_000) { synchronized (u) { if (u.done) continue; if (u.out != null) u.out.drop(); ups.remove(e.getKey()); } watch.changed(); } } }

    private void accept() { while (!closed) try { Socket s = ss.accept(); if (socks.size() >= CONNS || !home(s.getInetAddress())) { quiet(s); continue; } socks.add(s); pool.execute(() -> { try { s.setTcpNoDelay(true); s.setSoTimeout(60_000); s.setKeepAlive(true); talk(s); } catch (IOException | RuntimeException e) { /* собеседник ушёл */ } finally { quiet(s); socks.remove(s); watch.changed(); } }); } catch (IOException | RejectedExecutionException e) { if (closed) return; try { Thread.sleep(100); } catch (InterruptedException x) { return; } } }
    /** Только соседи по сети: из интернета (через мобильного оператора) сюда не войти. */
    public static boolean home(InetAddress a) { byte[] b = a.getAddress(); return a.isLoopbackAddress() || a.isSiteLocalAddress() || a.isLinkLocalAddress() || b.length == 16 && (b[0] & 0xFE) == 0xFC; }

    private static final class Req { String method, path; final Map<String, String> q = new HashMap<>(), h = new HashMap<>(); boolean keep; long body; InputStream in; OutputStream out; Guest who; }
    private static final class In extends BufferedInputStream { In(InputStream i) { super(i, 64 * 1024); } String line(int max) throws IOException { ByteArrayOutputStream o = new ByteArrayOutputStream(); for (int c; (c = read()) != '\n'; ) { if (c < 0) { if (o.size() == 0) return null; throw new EOFException(); } if (c != '\r') o.write(c); if (o.size() > max) throw new IOException("длинная строка"); } return new String(o.toByteArray(), StandardCharsets.UTF_8); } }

    private void talk(Socket s) throws IOException {
        In in = new In(s.getInputStream()); OutputStream out = s.getOutputStream();
        while (!closed) {
            String l = in.line(8192); if (l == null) return; if (l.isEmpty()) continue; String[] p = l.split(" "); if (p.length != 3 || !p[2].startsWith("HTTP/1.")) return; Req r = new Req(); r.method = p[0]; r.in = in; r.out = out; r.keep = p[2].equals("HTTP/1.1");
            for (int n = 0; ; n++) { String h = in.line(8192); if (h == null || n > 100) return; if (h.isEmpty()) break; int c = h.indexOf(':'); if (c > 0) r.h.put(h.substring(0, c).trim().toLowerCase(Locale.ROOT), h.substring(c + 1).trim()); }
            if ("close".equalsIgnoreCase(r.h.get("connection"))) r.keep = false; if (r.h.containsKey("transfer-encoding")) { r.keep = false; say(r, 411, "text/plain", "length"); return; }
            try { r.body = Long.parseLong(r.h.getOrDefault("content-length", "0")); if (r.body < 0) return; int i = p[1].indexOf('?'); r.path = dec(i < 0 ? p[1] : p[1].substring(0, i)); if (i >= 0) for (String kv : p[1].substring(i + 1).split("&")) { int e = kv.indexOf('='); if (e > 0) r.q.put(kv.substring(0, e), dec(kv.substring(e + 1).replace("+", " "))); } } catch (IllegalArgumentException e) { r.keep = false; say(r, 400, "text/plain", "bad"); return; }
            route(r, s); if (!r.keep) return;
        }
    }
    private static String dec(String s) { ByteArrayOutputStream o = new ByteArrayOutputStream(); for (int i = 0; i < s.length(); ) { char c = s.charAt(i); if (c == '%') { if (i + 3 > s.length()) throw new IllegalArgumentException(); o.write(Integer.parseInt(s.substring(i + 1, i + 3), 16)); i += 3; } else { int cp = s.codePointAt(i); byte[] b = new String(Character.toChars(cp)).getBytes(StandardCharsets.UTF_8); o.write(b, 0, b.length); i += Character.charCount(cp); } } return new String(o.toByteArray(), StandardCharsets.UTF_8); }
    private static boolean same(String a, String b) { return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8), b.getBytes(StandardCharsets.UTF_8)); }

    private void route(Req r, Socket s) throws IOException {
        boolean get = r.method.equals("GET") || r.method.equals("HEAD"); String[] p = r.path.split("/", 4); if (get && r.body > 0) { r.keep = false; say(r, 400, "text/plain", "bad"); return; }
        if (p.length > 1 && same(p[1], key)) {
            r.who = guests.computeIfAbsent(s.getInetAddress().getHostAddress(), Guest::new); r.who.seen = now(); String a = r.h.get("user-agent"); if (a != null) r.who.kind = kind(a); String what = p.length > 2 ? p[2] : null;
            if (what == null) { go(r, "/" + key + "/"); return; }
            if (get && what.isEmpty()) { page(r); return; } if (get && what.equals("list")) { say(r, 200, "application/json", list()); return; }
            if (get && what.equals("f") && p.length > 3) { file(r, p[3]); return; } if (get && what.equals("all.zip")) { zip(r); return; }
            if (what.equals("up")) { up(r, s); return; }
        } else if (get && r.path.equals("/")) { page(r); return; }
        else if (get && r.path.equals("/go")) { code(r); return; }
        if (r.body > 0) r.keep = false; say(r, 404, "text/plain; charset=utf-8", "Такой страницы нет. Отсканируй код ещё раз.");
    }
    private void code(Req r) throws IOException {
        boolean ok; synchronized (this) { long m = now() / 60_000; if (m != minute) { minute = m; wrong = 0; } if (wrong >= 10) { say(r, 429, "text/plain", "wait"); return; } ok = same(r.q.getOrDefault("c", "").replace(" ", ""), code); if (!ok) wrong++; }
        if (ok) say(r, 200, "text/plain", "/" + key + "/"); else say(r, 403, "text/plain", "wrong");
    }
    static String kind(String a) { return a.startsWith("Kin/") ? Names.last(a.substring(4)) : a.contains("iPhone") ? "iPhone" : a.contains("iPad") ? "iPad" : a.contains("Android") ? "Android" : a.contains("Windows") ? "Компьютер" : a.contains("Macintosh") ? "Mac" : a.contains("Linux") || a.contains("CrOS") ? "Компьютер" : "Устройство"; }

    private void head(Req r, int st, String type, long len, String... more) throws IOException {
        StringBuilder b = new StringBuilder("HTTP/1.1 ").append(st).append(st < 300 ? " OK" : " No").append("\r\nContent-Type: ").append(type).append("\r\nContent-Length: ").append(len).append("\r\nX-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\nX-Frame-Options: DENY\r\nConnection: ").append(r.keep ? "keep-alive" : "close"); for (String m : more) b.append("\r\n").append(m); r.out.write(b.append("\r\n\r\n").toString().getBytes(StandardCharsets.UTF_8));
    }
    private void say(Req r, int st, String type, String body) throws IOException { byte[] b = body.getBytes(StandardCharsets.UTF_8); head(r, st, type, b.length, "Cache-Control: no-store"); if (!"HEAD".equals(r.method)) r.out.write(b); r.out.flush(); }
    private void go(Req r, String to) throws IOException { head(r, 302, "text/plain", 0, "Location: " + to); r.out.flush(); }
    private void page(Req r) throws IOException { head(r, 200, "text/html; charset=utf-8", page.length, "Cache-Control: no-store", "Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; img-src 'self' data:; base-uri 'none'; form-action 'none'"); if (r.method.equals("GET")) r.out.write(page); r.out.flush(); }
    static String js(String s) { StringBuilder b = new StringBuilder("\""); for (char c : s.toCharArray()) if (c == '"' || c == '\\') b.append('\\').append(c); else if (c < 32 || c == '<' || c == 0x2028 || c == 0x2029 || Character.isSurrogate(c)) b.append(String.format("\\u%04x", (int) c)); else b.append(c); return b.append('"').toString(); }
    private String list() { StringBuilder b = new StringBuilder("{\"name\":").append(js(title)).append(",\"files\":["); int i = 0; for (Item f : items) b.append(i++ == 0 ? "" : ",").append("{\"p\":").append(js(f.path())).append(",\"s\":").append(f.size()).append(",\"m\":").append(js(f.mime())).append('}'); return b.append("]}").toString(); }
    private static String save(String n) { StringBuilder a = new StringBuilder(), u = new StringBuilder(); for (char c : n.toCharArray()) a.append(c < 32 || c > 126 || c == '"' || c == '\\' || c == '%' ? '_' : c); for (byte x : n.getBytes(StandardCharsets.UTF_8)) if (x >= '0' && x <= '9' || x >= 'A' && x <= 'Z' || x >= 'a' && x <= 'z' || x == '.' || x == '-' || x == '_') u.append((char) x); else u.append(String.format("%%%02X", x & 255)); return "Content-Disposition: attachment; filename=\"" + a + "\"; filename*=UTF-8''" + u; }

    private void file(Req r, String rest) throws IOException {
        Item f; int i; try { i = Integer.parseInt(rest.split("/")[0]); f = items.get(i); } catch (RuntimeException e) { say(r, 404, "text/plain", "no"); return; }
        long size = f.size(), a = 0, z = size - 1; boolean part = false; String tag = "\"" + i + "-" + size + "\"", rg = r.h.get("range"), ir = r.h.get("if-range");
        if (rg != null && rg.startsWith("bytes=") && !rg.contains(",") && (ir == null || ir.equals(tag))) try { String v = rg.substring(6).trim(); int d = v.indexOf('-'); if (d == 0) { a = Math.max(0, size - Long.parseLong(v.substring(1))); } else { a = Long.parseLong(v.substring(0, d)); if (d < v.length() - 1) z = Math.min(z, Long.parseLong(v.substring(d + 1))); } part = true; if (a > z || a < 0) { head(r, 416, "text/plain", 0, "Content-Range: bytes */" + size); r.out.flush(); return; } } catch (NumberFormatException | StringIndexOutOfBoundsException e) { a = 0; z = size - 1; part = false; }
        long left = z - a + 1; if (r.method.equals("HEAD") || left == 0) { fileHead(r, f, part, a, z, size, left, tag); r.out.flush(); if (left == 0) took(r.who, f, 0); return; }
        InputStream in; try { in = f.open(a); } catch (IOException | RuntimeException e) { say(r, 410, "text/plain; charset=utf-8", "Файл на телефоне больше не открывается."); return; }
        try (InputStream x = in) { fileHead(r, f, part, a, z, size, left, tag); byte[] b = new byte[BLOCK]; while (left > 0) { int n = x.read(b, 0, (int) Math.min(b.length, left)); if (n < 0) throw new EOFException(); r.out.write(b, 0, n); left -= n; count(n); took(r.who, f, n); } r.out.flush(); }
        watch.changed();
    }
    private void fileHead(Req r, Item f, boolean part, long a, long z, long size, long left, String tag) throws IOException { List<String> m = new ArrayList<>(List.of("Accept-Ranges: bytes", "ETag: " + tag, "Cache-Control: no-store", save(Names.last(f.path())))); if (part) m.add("Content-Range: bytes " + a + "-" + z + "/" + size); head(r, part ? 206 : 200, f.mime(), left, m.toArray(new String[0])); }
    private static void took(Guest g, Item f, long n) { g.took.computeIfAbsent(f, k -> new AtomicLong()).addAndGet(n); }
    private void count(long n) { sent.addAndGet(n); active = now(); }
    private void zip(Req r) throws IOException {
        List<Item> l = new ArrayList<>(items); if (l.isEmpty()) { say(r, 404, "text/plain", "no"); return; } head(r, 200, "application/zip", Zip.length(l), "Accept-Ranges: none", "Cache-Control: no-store", save("Kin.zip")); if (r.method.equals("HEAD")) { r.out.flush(); return; }
        Zip.write(l, r.out, this::count, i -> { took(r.who, l.get(i), l.get(i).size()); watch.changed(); });
    }

    /** Приём из браузера: PUT /ключ/up?id=&name=&size=&off= — кусок с места off. Ответ — сколько уже есть, с него и продолжать. */
    private void up(Req r, Socket s) throws IOException {
        String id = r.q.get("id"), nm = r.q.get("name"); long size, off; try { size = Long.parseLong(r.q.getOrDefault("size", "-1")); off = Long.parseLong(r.q.getOrDefault("off", "-1")); } catch (NumberFormatException e) { size = off = -1; }
        if (id == null || !id.matches("[A-Za-z0-9]{8,40}")) { r.keep = false; say(r, 400, "text/plain", "bad"); return; } String who = s.getInetAddress().getHostAddress() + " " + id; Up u = ups.get(who);
        if (r.method.equals("GET")) { say(r, 200, "application/json", "{\"got\":" + (u == null ? 0 : u.got) + "}"); return; } if (!r.method.equals("PUT") || size < 0 || off < 0 || nm == null) { r.keep = false; say(r, 400, "text/plain", "bad"); return; }
        if (u == null) synchronized (ups) { u = ups.get(who); if (u == null) { int open = 0; for (Up x : ups.values()) if (!x.done) open++; if (open >= 20) { r.keep = false; say(r, 503, "text/plain", "busy"); return; } u = new Up(Names.clean(nm), r.h.getOrDefault("x-type", "application/octet-stream"), size); try { u.out = store.make(u.path, u.mime, size); } catch (IOException | RuntimeException e) { eat(r); r.keep = false; say(r, 507, "text/plain; charset=utf-8", e instanceof IOException && e.getMessage() != null ? e.getMessage() : "Не получилось создать файл."); return; } ups.put(who, u); } }
        Socket old = u.via; u.via = s; if (old != null && old != s) quiet(old);   // прежний кусок застрял на оборванной связи — не ждём его
        synchronized (u) {
            if (off != u.got || u.size != size || off + r.body > size || u.done && r.body > 0) { eat(r); say(r, 409, "application/json", "{\"got\":" + u.got + "}"); return; }
            byte[] b = new byte[BLOCK]; long left = r.body; while (left > 0) { int n = r.in.read(b, 0, (int) Math.min(b.length, left)); if (n < 0) throw new EOFException(); try { u.out.write(u.got, b, 0, n); } catch (IOException | RuntimeException e) { u.out.drop(); u.done = true; ups.remove(who); r.keep = false; say(r, 507, "text/plain; charset=utf-8", "На телефоне не получилось записать файл. Проверь свободное место."); return; } u.got += n; left -= n; u.last = active = now(); received.addAndGet(n); }
            if (u.got == size && !u.done) { try { u.out.done(); } catch (IOException | RuntimeException e) { u.out.drop(); u.done = true; ups.remove(who); r.keep = false; say(r, 507, "text/plain; charset=utf-8", "На телефоне не получилось сохранить файл. Проверь свободное место."); return; } u.done = true; watch.got(u.path, size); }
        }
        say(r, 200, "application/json", "{\"got\":" + u.got + "}"); watch.changed();
    }
    /** Дочитать тело (до одного куска), чтобы браузер увидел ответ, а не «обрыв». */
    private static void eat(Req r) throws IOException { byte[] b = new byte[BLOCK]; long left = r.body; if (left > 16 << 20) { r.keep = false; return; } while (left > 0) { int n = r.in.read(b, 0, (int) Math.min(b.length, left)); if (n < 0) throw new EOFException(); left -= n; } }
}
