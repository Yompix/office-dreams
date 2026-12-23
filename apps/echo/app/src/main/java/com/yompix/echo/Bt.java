package com.yompix.echo;

import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.Context;
import android.os.*;
import com.yompix.echo.core.*;
import java.io.IOException;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/** Прямая связь по Bluetooth LE без сервисов Google и без создания пары (Android 10+). Находим друг друга по объявлению, говорим через канал L2CAP. */
@SuppressWarnings("MissingPermission")
final class Bt {
    private static final ParcelUuid ID = ParcelUuid.fromString("9f3c1e52-7a64-4b0e-8d1b-45c0ec401001"); private static final int MAX = 4;
    private final Context c; private final BluetoothAdapter bt; private final String my = Bin.hex(Bin.random(8)); private volatile BluetoothServerSocket srv; private volatile boolean on, adv, shows, scan, fast; private long advAt; private volatile String err = ""; private long scanAt; private BluetoothLeAdvertiser a; private BluetoothLeScanner s;
    private final Map<String, Pipe> links = new ConcurrentHashMap<>(); private final Set<Pipe> all = ConcurrentHashMap.newKeySet(); private final Map<String, Long> seen = new ConcurrentHashMap<>(), first = new ConcurrentHashMap<>(), next = new ConcurrentHashMap<>(); private final Set<String> busy = ConcurrentHashMap.newKeySet();
    Bt(Context c) { this.c = c; BluetoothManager m = c.getSystemService(BluetoothManager.class); bt = m == null ? null : m.getAdapter(); }
    private static long now() { return SystemClock.elapsedRealtime(); }
    int visible() { int n = 0; for (long t : seen.values()) if (now() - t < 30_000) n++; return n; }
    String state() { return Build.VERSION.SDK_INT < 29 ? "нужен Android 10" : links.size() + " подключено, " + visible() + " видно" + (shows ? "" : ", себя не показываю") + (scan ? "" : ", не ищу") + (err.isEmpty() ? "" : " (" + err + ")"); }
    private void err(String e) { if (!e.equals(err)) App.trace("Bluetooth: " + e); err = e; }

    /** Раз в несколько секунд из потока службы: включает, чего не хватает, и убирает молчащих. */
    synchronized void start() {
        for (Pipe p : all) p.check(); if (Build.VERSION.SDK_INT < 29 || bt == null) return; if (!Near.allowed(c)) { err("нет разрешений"); return; } if (!bt.isEnabled()) { if (on) stop(); err("выключен"); return; } if (err.equals("выключен") || err.equals("нет разрешений")) err = "";
        try {
            on = true; if (srv == null) { BluetoothServerSocket x = srv = bt.listenUsingInsecureL2capChannel(); run(() -> { try { while (srv == x) { BluetoothSocket k = x.accept(); run(() -> talk(k, null)); } } finally { if (srv == x) { srv = null; adv(false); } } }); }
            if (adv && !shows && now() - advAt > 20_000) { err("телефон не ответил, показывает ли себя"); adv(false); }   // бывает, что Android молча не отвечает
            if (!adv && srv != null) { a = bt.getBluetoothLeAdvertiser(); if (a == null) err("телефон не умеет показывать себя"); else { int p = srv.getPsm(); byte[] d = new byte[6]; d[0] = (byte) (p >> 8); d[1] = (byte) p; for (int i = 0; i < 4; i++) d[2 + i] = (byte) Integer.parseInt(my.substring(i * 2, i * 2 + 2), 16); adv = true; advAt = now();
                a.startAdvertising(new AdvertiseSettings.Builder().setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_BALANCED).setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH).setConnectable(true).setTimeout(0).build(), new AdvertiseData.Builder().addServiceUuid(ID).build(), new AdvertiseData.Builder().addServiceData(ID, d).build(), shown); } }
            boolean want = links.isEmpty() && App.me.watch != null; if (scan && want != fast && now() - scanAt > 30_000) { s.stopScan(found); scan = false; }
            if (!scan && now() - scanAt > 8000) { s = bt.getBluetoothLeScanner(); if (s != null) { fast = want; scan = true; scanAt = now(); List<ScanFilter> who = new ArrayList<>(List.of(new ScanFilter.Builder().setServiceUuid(ID).build())); if (BuildConfig.DEBUG) who.add(new ScanFilter.Builder().setServiceData(ID, new byte[0]).build());   // симулятор Bluetooth отдаёт ответ на поиск отдельным пакетом
                s.startScan(who, new ScanSettings.Builder().setScanMode(want ? ScanSettings.SCAN_MODE_LOW_LATENCY : ScanSettings.SCAN_MODE_BALANCED).build(), found); } }
        } catch (IOException | RuntimeException e) { err(e.getClass().getSimpleName() + " " + e.getMessage()); }
    }
    private void adv(boolean v) { if (!v && adv && a != null) try { a.stopAdvertising(shown); } catch (RuntimeException e) { /* Bluetooth выключен */ } adv = v; shows = false; }
    synchronized void stop() { on = false; adv(false); if (scan && s != null) try { s.stopScan(found); } catch (RuntimeException e) { /* Bluetooth выключен */ } scan = false; scanAt = 0; BluetoothServerSocket x = srv; srv = null; try { if (x != null) x.close(); } catch (IOException e) { /* закрыт */ } for (Pipe p : all) p.close(); seen.clear(); first.clear(); next.clear(); }

    private final AdvertiseCallback shown = new AdvertiseCallback() {
        @Override public void onStartSuccess(AdvertiseSettings x) { shows = true; App.trace("Bluetooth: телефон виден соседям"); }
        @Override public void onStartFailure(int e) { adv = e == ADVERTISE_FAILED_ALREADY_STARTED; if (!adv) err("не могу показать себя, код " + e); }
    };
    private final ScanCallback found = new ScanCallback() {
        @Override public void onScanFailed(int e) { if (e != SCAN_FAILED_ALREADY_STARTED) { scan = false; err("поиск не идёт, код " + e); } }
        @Override public void onScanResult(int t, ScanResult r) {
            byte[] d = r.getScanRecord() == null ? null : r.getScanRecord().getServiceData(ID); if (d == null || d.length != 6) return; int psm = (d[0] & 255) << 8 | d[1] & 255; String id = Bin.hex(Arrays.copyOfRange(d, 2, 6)); if (my.startsWith(id) || psm < 1) return; long n = now();
            Long was = seen.put(id, n); if (was == null || n - was > 60_000) { first.put(id, n); next.remove(id); App.trace("Bluetooth: вижу телефон с «Эхо», сигнал " + r.getRssi()); App.me.changed(); }
            // первым звонит тот, у кого имя «меньше»; второй ждёт 12 секунд и пробует сам
            if (!on || links.size() >= MAX || linked(id) || n < next.getOrDefault(id, 0L) || my.compareTo(id) > 0 && n - first.getOrDefault(id, n) < 12_000 || busy.size() > 0 || !busy.add(id)) return; next.put(id, n + 6000 + (long) (Math.random() * 6000)); BluetoothDevice dev = r.getDevice(); run(() -> { try { join(dev, psm, id); } finally { busy.remove(id); } });
        }
    };
    private boolean linked(String id) { for (String k : links.keySet()) if (k.startsWith(id)) return true; return false; }
    private void join(BluetoothDevice d, int psm, String id) throws IOException {
        BluetoothSocket k = d.createInsecureL2capChannel(psm); Handler h = new Handler(Looper.getMainLooper()); Runnable cut = () -> { try { k.close(); } catch (IOException e) { /* закрыт */ } }; h.postDelayed(cut, 15_000);
        try { k.connect(); } catch (IOException e) { App.trace("Bluetooth: не соединился, " + e.getMessage()); cut.run(); return; } finally { h.removeCallbacks(cut); } run(() -> talk(k, id));
    }
    private void talk(BluetoothSocket k, String peer) throws IOException { Pipe p = new Pipe(k); if (links.size() >= MAX) { k.close(); return; } all.add(p); try { p.work(k.getInputStream(), k.getOutputStream(), my, peer, links, "напрямую по Bluetooth"); } finally { all.remove(p); } }
    private interface Job { void run() throws Exception; }
    private void run(Job j) { Thread t = new Thread(() -> { try { j.run(); } catch (Exception e) { /* связь пропала или Bluetooth выключили */ } }, "bt"); t.setDaemon(true); t.start(); }
}
