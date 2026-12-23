package com.yompix.kin;

import android.app.*;
import android.content.*;
import android.net.*;
import android.os.*;
import android.provider.Settings;
import com.yompix.kin.core.*;
import java.io.IOException;
import java.util.concurrent.*;

/** Всё состояние: раздача (server) и приём (fetch). Экран только рисует. */
public final class App extends Application {
    static App me; final Handler h = new Handler(Looper.getMainLooper()); final ExecutorService io = Executors.newSingleThreadExecutor(); Media media; Server server; Net.Spot spot; volatile boolean spotting, adding; Fetch fetch; private ConnectivityManager.NetworkCallback net; String joining = ""; volatile Uri last; volatile String note = ""; private Runnable screen; private boolean told; long speed; private long was, at;
    @Override public void onCreate() { super.onCreate(); me = this; media = new Media(this); io.execute(media::clear); getSystemService(NotificationManager.class).createNotificationChannel(new NotificationChannel("work", "Передача файлов", NotificationManager.IMPORTANCE_LOW)); }
    void screen(Runnable r) { screen = r; }
    void changed() { if (told) return; told = true; h.postDelayed(() -> { told = false; if (screen != null) screen.run(); }, 60); }
    String phone() { String n = null; try { n = Settings.Global.getString(getContentResolver(), "device_name"); } catch (RuntimeException e) { /* без имени */ } if (n == null || n.trim().isEmpty()) n = Build.MODEL; return n.length() > 40 ? n.substring(0, 40) : n; }
    private final Server.Watch heard = new Server.Watch() { @Override public void changed() { App.this.changed(); } @Override public void got(String p, long n) { note = "Принят файл: " + Names.last(p); App.this.changed(); } };

    boolean open() { if (server != null) return true; try { server = new Server(media, heard, phone(), Server.newKey()); Work.start(this); return true; } catch (IOException | RuntimeException e) { if (server != null) server.close(); server = null; return false; } }
    void close() { if (server != null) { server.close(); server = null; io.execute(media::clear); } if (spot != null) { spot.close(); spot = null; } spotting = false; note = ""; changed(); }
    /** Сеть без роутера: сервер пересоздаём с ключом из пароля сети, чтобы приложению друга хватило одного кода. */
    void spot(java.util.function.Consumer<String> bad) {
        if (spotting || server == null) return; spotting = true; changed(); Net.spot(this, h, s -> { spotting = false; if (server == null) { s.close(); return; } try { Server n = new Server(media, heard, phone(), Server.keyOf(s.pass)); for (Item i : server.items()) n.add(i); server.close(); server = n; spot = s; } catch (IOException e) { s.close(); bad.accept("Не получилось запустить раздачу."); } changed(); }, e -> { spotting = false; bad.accept(e); changed(); }, () -> { if (spot != null) { spot = null; changed(); } });
    }
    void unspot() { if (spot == null || server == null) return; spot.close(); spot = null; try { Server n = new Server(media, heard, phone(), Server.newKey()); for (Item i : server.items()) n.add(i); server.close(); server = n; } catch (IOException e) { /* остаётся прежний */ } changed(); }
    String host() { return spot != null ? spot.ip : Net.address(this); }
    String url() { String a = host(); return a == null || server == null ? null : "http://" + a + ":" + server.port() + "/" + server.key + "/"; }

    void get(String url, Network n) {
        fetch = new Fetch(url, u -> n == null ? u.openConnection() : n.openConnection(u), media, new Fetch.Watch() { @Override public void changed() { App.this.changed(); } @Override public void got(String p, long s) { App.this.changed(); } }, phone(), 90_000); was = at = speed = 0; last = null; fetch.start(); Work.start(this); changed();
    }
    /** Код чужой сети: подключиться и скачать. Порт бывает занят, поэтому пробуем пять. */
    void join(String[] w, java.util.function.Consumer<String> bad) {
        leave(); joining = w[0]; changed(); net = Net.join(this, h, w[0], w[1], (n, ip) -> io.execute(() -> { String key = Server.keyOf(w[1]), hit = null; for (int k = 0; k < 4 && hit == null; k++) { for (int p = Server.PORT; p < Server.PORT + 5 && hit == null; p++) try { java.net.HttpURLConnection c = (java.net.HttpURLConnection) n.openConnection(new java.net.URL("http://" + ip + ":" + p + "/" + key + "/list")); c.setConnectTimeout(1500); c.setReadTimeout(3000); if (c.getResponseCode() == 200) hit = "http://" + ip + ":" + p + "/" + key + "/"; c.disconnect(); } catch (IOException | RuntimeException e) { /* пробуем следующий */ } if (hit == null) SystemClock.sleep(500); } String u = hit; h.post(() -> { if (joining.isEmpty()) return; joining = ""; if (u == null) { leave(); bad.accept("К сети подключились, но файлов там не видно. Пусть друг откроет «Кинь» и покажет код заново."); changed(); } else get(u, n); }); }), e -> { leave(); bad.accept(e); changed(); });
    }
    void leave() { joining = ""; if (net != null) try { Net.cm(this).unregisterNetworkCallback(net); } catch (RuntimeException e) { /* уже отпущена */ } net = null; }
    void drop() { if (fetch != null) fetch.stop(); fetch = null; leave(); changed(); }

    boolean busy() { return fetch != null && (fetch.state == Fetch.WAIT || fetch.state == Fetch.RUN || fetch.state == Fetch.LOST); }
    /** Скорость, раз в секунду, сглаженная. */
    void tick() { long n = (fetch != null ? fetch.got.get() : 0) + (server != null ? server.sent.get() + server.received.get() : 0), t = SystemClock.elapsedRealtime(); if (at != 0 && t > at && n >= was) { long v = (n - was) * 1000 / (t - at); speed = speed == 0 || v == 0 ? v : (speed + v) / 2; } was = n; at = t; if (server != null) server.tick(); if (fetch != null && (fetch.state == Fetch.DONE || fetch.state == Fetch.STOP) && net != null) leave(); }
}
