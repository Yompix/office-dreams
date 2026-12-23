package com.yompix.kin.core;

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.atomic.AtomicLong;

/** Скачивает у другого телефона: четыре потока, кусками, с докачкой после обрыва. */
public final class Fetch {
    public interface Open { URLConnection open(URL u) throws IOException; }
    public interface Watch { void changed(); void got(String path, long size); }
    public static final int WAIT = 0, RUN = 1, LOST = 2, DONE = 3, STOP = 4, FAIL = 5;
    static final int SEG = 8 << 20, WORKERS = 4;
    public static final class F { public final String path, mime; public final long size; public final AtomicLong got = new AtomicLong(); final int n; Store.Out out; int left; public volatile boolean done; F(int n, String p, String m, long s) { this.n = n; path = p; mime = m; size = s; } }
    private static final class Seg { final F f; long at; final long end; Seg(F f, long a, long e) { this.f = f; at = a; end = e; } }

    public final String base; private final Open open; private final Store store; private final Watch watch; private final String me; private final long patience;
    public volatile String from = "", why = ""; public volatile int state = WAIT; public volatile List<F> files = List.of(); public final AtomicLong got = new AtomicLong(); private final Deque<Seg> todo = new ArrayDeque<>(); private final Set<HttpURLConnection> live = Collections.synchronizedSet(new HashSet<>()); private volatile long moved; private volatile boolean run; private int workers;
    public Fetch(String base, Open open, Store store, Watch watch, String me, long patienceMs) { this.base = base; this.open = open; this.store = store; this.watch = watch; this.me = me; patience = patienceMs; }
    private static long now() { return System.nanoTime() / 1_000_000; }
    public long total() { long t = 0; for (F f : files) t += f.size; return t; }

    /** Адрес из кода: только соседний телефон, ничего из интернета. */
    public static String check(String s) { java.util.regex.Matcher m = java.util.regex.Pattern.compile("http://(\\d{1,3}(?:\\.\\d{1,3}){3}):(\\d{2,5})/([A-Za-z0-9_-]{16})/?").matcher(s.trim()); if (!m.matches()) return null; try { for (String o : m.group(1).split("\\.")) if (Integer.parseInt(o) > 255) return null; return Integer.parseInt(m.group(2)) < 65536 && Server.home(InetAddress.getByName(m.group(1))) ? "http://" + m.group(1) + ":" + m.group(2) + "/" + m.group(3) + "/" : null; } catch (UnknownHostException e) { return null; } }

    /** Начать или продолжить после обрыва. */
    public synchronized void start() { if (run || state == DONE || state == STOP) return; run = true; why = ""; state = files.isEmpty() ? WAIT : RUN; moved = now(); thread(this::begin); watch.changed(); }
    public synchronized void stop() { if (state == DONE || state == STOP) return; state = STOP; run = false; cut(); if (workers == 0) drop(); watch.changed(); }
    private void cut() { synchronized (live) { for (HttpURLConnection c : live) { Thread t = new Thread(c::disconnect); t.setDaemon(true); t.start(); } } }
    private void drop() { for (F f : files) synchronized (f) { if (!f.done && f.out != null) { f.out.drop(); f.out = null; } } }
    private static void thread(Runnable r) { Thread t = new Thread(r, "kin-get"); t.setDaemon(true); t.start(); }
    private synchronized void fail(String s) { if (!run) return; run = false; why = s; state = FAIL; cut(); watch.changed(); }

    private void begin() {
        while (run && files.isEmpty()) try { list(); } catch (FileNotFoundException e) { fail("Раздача закончилась. Попроси показать код ещё раз."); return; } catch (IOException | RuntimeException e) { if (!pause(e)) return; }
        synchronized (this) { if (!run) return; state = RUN; for (int i = 0; i < WORKERS; i++) { workers++; thread(this::work); } } watch.changed();
    }
    private void list() throws IOException {
        HttpURLConnection c = connect("list"); try { if (c.getResponseCode() != 200) throw new FileNotFoundException(); ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[8192]; try (InputStream i = c.getInputStream()) { for (int n; (n = i.read(b)) > 0; ) { o.write(b, 0, n); if (o.size() > 32 << 20) throw new FileNotFoundException(); } }
            Object j = new Json(new String(o.toByteArray(), StandardCharsets.UTF_8)).value(); Map<?, ?> m = (Map<?, ?>) j; from = String.valueOf(m.get("name")); List<F> l = new ArrayList<>(); for (Object x : (List<?>) m.get("files")) { Map<?, ?> f = (Map<?, ?>) x; long s = ((Number) f.get("s")).longValue(); if (s < 0) throw new FileNotFoundException(); l.add(new F(l.size(), Names.clean((String) f.get("p")), (String) f.get("m"), s)); }
            if (l.isEmpty()) { fail("Там пока нет файлов. Пусть друг сначала их выберет."); return; }
            synchronized (todo) { todo.clear(); for (F f : l) { long a = 0; do { todo.add(new Seg(f, a, Math.min(f.size, a + SEG))); f.left++; a += SEG; } while (a < f.size); } } files = l; moved = now();
        } finally { live.remove(c); }
    }
    private HttpURLConnection connect(String p) throws IOException { HttpURLConnection c = (HttpURLConnection) open.open(new URL(base + p)); c.setConnectTimeout(5000); c.setReadTimeout(15_000); c.setUseCaches(false); c.setInstanceFollowRedirects(false); c.setRequestProperty("User-Agent", "Kin/" + me); c.setRequestProperty("Accept-Encoding", "identity"); live.add(c); if (!run) { live.remove(c); throw new IOException("стоп"); } return c; }
    /** Связь пропала: ждём и пробуем снова, пока не кончится терпение. */
    private boolean pause(Exception e) { synchronized (this) { if (!run) return false; if (now() - moved > patience) { fail("Связь пропала. Подойди ближе и нажми «Продолжить»: скачается с того же места."); return false; } if (state != LOST && now() - moved > 2500) { state = LOST; watch.changed(); } } try { Thread.sleep(700); } catch (InterruptedException x) { return false; } return run; }

    private void work() {
        try { while (run) { Seg s; synchronized (todo) { s = todo.poll(); } if (s == null) break; boolean ok = false; try { while (run && !ok) ok = seg(s); } finally { if (!ok) synchronized (todo) { todo.addFirst(s); } } } }
        finally { synchronized (this) { if (--workers == 0) { boolean all = true; for (F f : files) all &= f.done; if (state == STOP) drop(); else if (all && run) { run = false; state = DONE; } watch.changed(); } } }
    }
    private boolean seg(Seg s) {
        F f = s.f; try { synchronized (f) { if (f.out == null) f.out = store.make(f.path, f.mime, f.size); } } catch (IOException | RuntimeException e) { fail(e instanceof IOException && e.getMessage() != null ? e.getMessage() : "Не получилось создать файл «" + Names.last(f.path) + "»."); return false; }
        if (s.at < s.end) {
            HttpURLConnection c = null; try { c = connect("f/" + f.n); c.setRequestProperty("Range", "bytes=" + s.at + "-" + (s.end - 1)); int st = c.getResponseCode(); if (st == 404) { fail("Раздача закончилась. Попроси показать код ещё раз."); return false; } if (st == 410) { fail("Файл «" + Names.last(f.path) + "» на том телефоне больше не открывается."); return false; } if (st != 206 || !("bytes " + s.at + "-" + (s.end - 1) + "/" + f.size).equals(c.getHeaderField("Content-Range"))) throw new IOException("ответ " + st);
                byte[] b = new byte[Server.BLOCK]; try (InputStream i = c.getInputStream()) { while (s.at < s.end) { int n = i.read(b, 0, (int) Math.min(b.length, s.end - s.at)); if (n < 0) throw new EOFException(); if (!run) return false; try { f.out.write(s.at, b, 0, n); } catch (IOException | RuntimeException e) { fail("Не получилось записать файл. Проверь свободное место."); return false; } s.at += n; f.got.addAndGet(n); got.addAndGet(n); moved = now(); if (state == LOST) synchronized (this) { if (state == LOST) state = RUN; } } }
            } catch (IOException | RuntimeException e) { if (c != null) { try { c.disconnect(); } catch (RuntimeException x) { /* закрыт */ } } pause(e); return false; } finally { if (c != null) live.remove(c); }
        }
        synchronized (f) { if (--f.left == 0) try { f.out.done(); f.done = true; watch.got(f.path, f.size); } catch (IOException | RuntimeException e) { f.left++; fail("Не получилось сохранить «" + Names.last(f.path) + "». Проверь свободное место."); return false; } } moved = now(); return true;
    }
}
