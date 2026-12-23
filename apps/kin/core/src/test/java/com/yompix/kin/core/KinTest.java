package com.yompix.kin.core;

import static org.junit.Assert.*;
import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
import org.junit.*;

public class KinTest {
    Path src, dst, back; Server s; final List<String> got = new CopyOnWriteArrayList<>(); final Random rnd = new Random(7);
    @Before public void up() throws Exception { src = Files.createTempDirectory("kin"); dst = Files.createTempDirectory("kin"); back = Files.createTempDirectory("kin"); s = new Server(new Disk(back), new Server.Watch() { public void changed() { } public void got(String p, long n) { got.add(p); } }, "Тест \"1\" <b>", Server.newKey()); }
    @After public void down() { s.close(); }
    byte[] add(String n, int size) throws IOException { byte[] b = new byte[size]; rnd.nextBytes(b); Path p = src.resolve(UUID.randomUUID().toString()); Files.write(p, b); s.add(Disk.file(p, n)); return b; }
    String base() { return "http://127.0.0.1:" + s.port() + "/" + s.key + "/"; }
    Fetch fetch(String b, Fetch.Open o, long wait) { return new Fetch(b, o, new Disk(dst), new Fetch.Watch() { public void changed() { } public void got(String p, long n) { } }, "Pixel 8", wait); }
    static int wait(Fetch f, int... st) throws Exception { for (int i = 0; i < 400; i++) { for (int x : st) if (f.state == x) return x; Thread.sleep(50); } fail("состояние " + f.state + " " + f.why); return -1; }
    HttpURLConnection http(String m, String u, byte[] body, String... h) throws IOException { HttpURLConnection c = (HttpURLConnection) new URL(u).openConnection(); c.setRequestMethod(m); for (int i = 0; i < h.length; i += 2) c.setRequestProperty(h[i], h[i + 1]); if (body != null) { c.setDoOutput(true); c.setFixedLengthStreamingMode(body.length); try (OutputStream o = c.getOutputStream()) { o.write(body); } } return c; }
    static String text(HttpURLConnection c) throws IOException { InputStream i = c.getResponseCode() < 400 ? c.getInputStream() : c.getErrorStream(); return i == null ? "" : new String(i.readAllBytes(), "UTF-8"); }

    /** Посредник, который рвёт каждое соединение после cut байт, а в режиме off не пускает вовсе. */
    static class Bad implements Closeable { final ServerSocket ss = new ServerSocket(0); final AtomicInteger cuts = new AtomicInteger(); volatile boolean off; Bad(int to, int cut) throws IOException { Thread t = new Thread(() -> { while (!ss.isClosed()) try { Socket a = ss.accept(); if (off) { a.close(); continue; } Socket b = new Socket("127.0.0.1", to); pipe(a, b, Long.MAX_VALUE); pipe(b, a, cut); } catch (IOException e) { return; } }); t.setDaemon(true); t.start(); }
        void pipe(Socket a, Socket b, long max) { Thread t = new Thread(() -> { byte[] x = new byte[16384]; long n = 0; try { for (int r; (r = a.getInputStream().read(x)) > 0; ) { if (off || (n += r) > max) { cuts.incrementAndGet(); break; } b.getOutputStream().write(x, 0, r); } } catch (IOException e) { /* порвали */ } try { a.close(); b.close(); } catch (IOException e) { /* закрыт */ } }); t.setDaemon(true); t.start(); } public void close() throws IOException { ss.close(); } }

    @Test public void downloadsAll() throws Exception { byte[] a = add("Отпуск/море.jpg", 30_000_000), b = add("пусто.txt", 0), c = add("Отпуск/море.jpg", 5); Fetch f = fetch(base(), URL::openConnection, 3000); f.start(); wait(f, Fetch.DONE); assertArrayEquals(a, Files.readAllBytes(dst.resolve("Отпуск/море.jpg"))); assertArrayEquals(b, Files.readAllBytes(dst.resolve("пусто.txt"))); assertArrayEquals(c, Files.readAllBytes(dst.resolve("Отпуск/море (2).jpg"))); assertEquals("Тест \"1\" <b>", f.from); assertEquals(1, s.taken(s.items().get(0))); assertEquals("Pixel 8", s.guests().iterator().next().kind); }
    @Test public void survivesCuts() throws Exception { byte[] a = add("фильм.mp4", 40_000_000); try (Bad p = new Bad(s.port(), 3_000_000)) { Fetch f = fetch("http://127.0.0.1:" + p.ss.getLocalPort() + "/" + s.key + "/", URL::openConnection, 8000); f.start(); wait(f, Fetch.DONE); assertTrue(p.cuts.get() >= 10); assertArrayEquals(a, Files.readAllBytes(dst.resolve("фильм.mp4"))); } }
    @Test public void givesUpThenContinues() throws Exception { byte[] a = add("a.bin", 60_000_000); try (Bad p = new Bad(s.port(), 2_000_000)) { Fetch f = fetch("http://127.0.0.1:" + p.ss.getLocalPort() + "/" + s.key + "/", URL::openConnection, 1500); f.start(); while (f.got.get() < 5_000_000) Thread.sleep(5); p.off = true; wait(f, Fetch.FAIL); assertTrue(f.why, f.why.startsWith("Связь пропала")); long had = f.got.get(); assertTrue(had < a.length); p.off = false; f.start(); wait(f, Fetch.DONE); assertEquals(a.length, f.got.get()); assertArrayEquals(a, Files.readAllBytes(dst.resolve("a.bin"))); } }
    @Test public void stopLeavesNothing() throws Exception { add("a.bin", 200_000_000); Fetch f = fetch(base(), URL::openConnection, 1500); f.start(); while (f.got.get() < 1_000_000) Thread.sleep(1); f.stop(); Thread.sleep(700); assertEquals(Fetch.STOP, f.state); try (var l = Files.list(dst)) { assertEquals(0, l.count()); } }
    @Test public void emptyAndClosed() throws Exception { Fetch f = fetch(base(), URL::openConnection, 1500); f.start(); wait(f, Fetch.FAIL); assertTrue(f.why.contains("нет файлов")); f = fetch(base().replace(s.key, "AAAAAAAAAAAAAAAA"), URL::openConnection, 1500); f.start(); wait(f, Fetch.FAIL); assertTrue(f.why.contains("закончилась")); }
    @Test public void noSpaceSaysSo() throws Exception { add("полно.bin", 100); Fetch f = fetch(base(), URL::openConnection, 1500); f.start(); wait(f, Fetch.FAIL); assertEquals("Мало места", f.why); }

    @Test public void ranges() throws Exception {
        byte[] a = add("a.bin", 1000); HttpURLConnection c = http("GET", base() + "f/0/a.bin", null, "Range", "bytes=100-199"); assertEquals(206, c.getResponseCode()); assertEquals("bytes 100-199/1000", c.getHeaderField("Content-Range")); assertArrayEquals(Arrays.copyOfRange(a, 100, 200), c.getInputStream().readAllBytes());
        c = http("GET", base() + "f/0", null, "Range", "bytes=-10"); assertArrayEquals(Arrays.copyOfRange(a, 990, 1000), c.getInputStream().readAllBytes()); c = http("GET", base() + "f/0", null, "Range", "bytes=900-"); assertEquals(100, c.getInputStream().readAllBytes().length); assertEquals(416, http("GET", base() + "f/0", null, "Range", "bytes=1000-").getResponseCode()); assertEquals(200, http("GET", base() + "f/0", null, "Range", "bytes=5-9", "If-Range", "\"x\"").getResponseCode()); c = http("HEAD", base() + "f/0", null); assertEquals(1000, c.getContentLength()); assertEquals(404, http("GET", base() + "f/7", null).getResponseCode()); assertEquals(404, http("GET", base() + "f/-1", null).getResponseCode());
    }
    @Test public void secret() throws Exception {
        add("a.bin", 10); String h = "http://127.0.0.1:" + s.port(); assertEquals(200, http("GET", h + "/", null).getResponseCode()); assertFalse(text(http("GET", h + "/", null)).contains(s.key)); assertEquals(404, http("GET", h + "/f/0", null).getResponseCode()); assertEquals(404, http("GET", h + "/" + s.key.substring(1) + "/list", null).getResponseCode());
        assertEquals("/" + s.key + "/", text(http("GET", h + "/go?c=" + s.code(), null))); String bad = s.code().equals("000000") ? "000001" : "000000"; for (int i = 0; i < 10; i++) http("GET", h + "/go?c=" + bad, null).getResponseCode(); assertEquals(429, http("GET", h + "/go?c=" + s.code(), null).getResponseCode());
    }
    String put(String id, long size, long off, byte[] b, String name) throws IOException { HttpURLConnection c = http("PUT", base() + "up?id=" + id + "&name=" + URLEncoder.encode(name, "UTF-8") + "&size=" + size + "&off=" + off, b); return c.getResponseCode() + text(c); }
    @Test public void uploads() throws Exception {
        byte[] a = new byte[3_000_000]; rnd.nextBytes(a); String id = "0123456789abcdef"; assertEquals("200{\"got\":1000000}", put(id, a.length, 0, Arrays.copyOf(a, 1_000_000), "../../зло/ф.bin")); assertEquals("409{\"got\":1000000}", put(id, a.length, 0, Arrays.copyOf(a, 1000), "../../зло/ф.bin"));
        // обрыв посреди куска: сервер помнит, сколько дошло
        Socket k = new Socket("127.0.0.1", s.port()); k.getOutputStream().write(("PUT /" + s.key + "/up?id=" + id + "&name=x&size=" + a.length + "&off=1000000 HTTP/1.1\r\nContent-Length: 2000000\r\n\r\n").getBytes()); k.getOutputStream().write(a, 1_000_000, 500_000); k.getOutputStream().flush(); Thread.sleep(300);
        assertEquals("{\"got\":1500000}", text(http("GET", base() + "up?id=" + id, null))); assertEquals("200{\"got\":3000000}", put(id, a.length, 1_500_000, Arrays.copyOfRange(a, 1_500_000, a.length), "x")); k.close(); assertArrayEquals(a, Files.readAllBytes(back.resolve("зло/ф.bin"))); assertEquals(List.of("зло/ф.bin"), got); assertEquals("200{\"got\":0}", put("0123456789abcde0", 0, 0, new byte[0], "0.txt")); assertTrue(Files.exists(back.resolve("0.txt"))); assertTrue(put("0123456789abcde1", 5, 0, new byte[5], "полно").startsWith("507Мало")); assertTrue(put("0123456789abcde2", 5, 0, new byte[9], "много").startsWith("409"));
    }
    @Test public void zip() throws Exception { check(); Zip.BIG = 1000; try { s.close(); up(); check(); } finally { Zip.BIG = 0xFFFFFFFFL; } }
    private void check() throws Exception {
        Map<String, byte[]> m = new HashMap<>(); m.put("Папка/файл.txt", add("Папка/файл.txt", 5000)); m.put("b", add("b", 0)); m.put("c", add("c", 900)); HttpURLConnection c = http("GET", base() + "all.zip", null); byte[] z = c.getInputStream().readAllBytes(); assertEquals(c.getContentLength(), z.length); Path p = dst.resolve("z" + Zip.BIG + ".zip"); Files.write(p, z); try (java.util.zip.ZipFile f = new java.util.zip.ZipFile(p.toFile())) { assertEquals(3, f.size()); for (String k : m.keySet()) assertArrayEquals(m.get(k), f.getInputStream(f.getEntry(k)).readAllBytes()); }
        if (Zip.BIG > 1000) return; Process x = new ProcessBuilder("python3", "-I", "-c", "import zipfile,sys;z=zipfile.ZipFile(sys.argv[1]);print(z.testzip(),len(z.namelist()))", p.toString()).start(); assertEquals("None 3", new String(x.getInputStream().readAllBytes()).trim());
    }
    @Test public void names() { assertEquals("etc/passwd", Names.clean("/../../etc/./passwd")); assertEquals("file", Names.clean("..")); assertEquals("a_b.txt", Names.clean("a\u202Eb.txt")); assertEquals("bashrc", Names.clean(".bashrc")); assertTrue(Names.clean("я".repeat(500) + ".jpg").endsWith(".jpg")); assertTrue(Names.clean("я".repeat(500) + ".jpg").getBytes(java.nio.charset.StandardCharsets.UTF_8).length <= 200); assertEquals("1,5 ГБ", Names.size(1610612736L)); }
    @Test public void links() { assertNotNull(Fetch.check("http://192.168.1.5:4747/AAAAAAAAAAAAAAAA/")); for (String x : new String[]{"http://8.8.8.8:80/AAAAAAAAAAAAAAAA/", "https://192.168.1.5:4747/AAAAAAAAAAAAAAAA/", "http://192.168.1.5:4747/", "http://192.168.1.500:4747/AAAAAAAAAAAAAAAA/", "http://evil.com/AAAAAAAAAAAAAAAA/", "привет"}) assertNull(x, Fetch.check(x)); assertEquals(16, Server.keyOf("pass").length()); }
}
