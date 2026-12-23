package com.yompix.ps4pad;

import android.bluetooth.*;
import android.content.*;
import android.os.*;
import java.util.*;

/** Телефон как Bluetooth-устройство ввода (BluetoothHidDevice, Android 9+). */
@SuppressWarnings("MissingPermission")
final class Link {
    interface Ui { void state(String s, String sub, int kind); }   // kind: 0 — обычное, 1 — подключено, 2 — ошибка
    final BluetoothAdapter bt; private final Context cx; private final Ui ui; private final PadView v; private final Handler main = new Handler(Looper.getMainLooper());
    private final HandlerThread th = new HandlerThread("hid"); private final Handler io;
    private volatile BluetoothHidDevice hid; private volatile BluetoothDevice host; private volatile boolean registered;
    private BluetoothDevice want; private boolean opening, leaving; private volatile boolean wantOpen;
    boolean gamepad, ble = true; private volatile Ble le; volatile boolean menu = true; volatile float speed = 14; volatile int[] map = Hid.GAME.clone();
    private byte[] lastK, lastM, lastP; private float fx, fy; private boolean ticking;

    Link(Context c, BluetoothAdapter a, PadView v, Ui ui) { cx = c; bt = a; this.v = v; this.ui = ui; th.start(); io = new Handler(th.getLooper()); }

    /** Журнал связи: владелец присылает его, если PS4 не подключается. Адреса не пишем. */
    private static final StringBuilder LOG = new StringBuilder();
    static synchronized void log(String s) { LOG.append(new java.text.SimpleDateFormat("HH:mm:ss ", Locale.US).format(new Date())).append(s).append('\n'); if (LOG.length() > 6000) LOG.delete(0, LOG.indexOf("\n", 1500) + 1); }
    static synchronized String logText() { return LOG.toString(); }

    /** Набрать код на приставке как на клавиатуре и нажать Enter. */
    boolean type(String digits) {
        if (host == null || gamepad) return false;
        int t = 0; for (char c : (digits + "\n").toCharArray()) { byte[] k = new byte[8]; k[2] = (byte) (c == '\n' ? 40 : c == '0' ? 39 : 30 + c - '1');
            io.postDelayed(() -> out(Hid.KEYS, k), t += 45); io.postDelayed(() -> out(Hid.KEYS, new byte[8]), t += 45); }
        io.postDelayed(() -> { lastK = null; flush(false); }, t + 45); log("код набран клавишами"); return true;
    }

    void open() {
        wantOpen = true; if (ble) { openBle(); return; } if (hid != null) { register(); return; } if (opening) return;
        opening = bt.getProfileProxy(cx, new BluetoothProfile.ServiceListener() {
            public void onServiceConnected(int p, BluetoothProfile x) { opening = false; hid = (BluetoothHidDevice) x; if (wantOpen) register(); }
            public void onServiceDisconnected(int p) { opening = false; hid = null; registered = false; host = null; ui.state("Bluetooth выключен", "Включи его и вернись сюда", 2); }
        }, BluetoothProfile.HID_DEVICE);
        if (!opening) ui.state("Не поддерживается", "Этот телефон не умеет быть Bluetooth-пультом", 2);
    }
    private void openBle() {
        if (le != null) return; ui.state("Готовлю Bluetooth…", "", 0);
        le = new Ble(cx, gamepad, cx.getSharedPreferences("p", 0).getString("blehost", null), new Ble.Host() {
            public void ready() { if (host == null) ui.state("Готов: ищи «" + bt.getName() + "» на PS4", "Настройки → Устройства → Устройства Bluetooth", 0); }
            public void fail(String t) { log("BLE: " + t); ui.state("Новый способ не запустился", t, 2); }
            public void on(BluetoothDevice d) { host = d; lastK = lastM = lastP = null; log("связь: подключено, " + name(d)); cx.getSharedPreferences("p", 0).edit().putString("blehost", d.getAddress()).apply(); ui.state("Подключено: " + name(d), "", 1); changed(); }
            public void off(BluetoothDevice d) { host = null; if (wantOpen) ui.state("Связь потеряна", "Телефон ждёт приставку, просто подключись снова", 2); }
        });
        if (!le.start()) { le.stop(); le = null; ui.state("Новый способ не запустился", "Выключи и включи Bluetooth", 2); }
    }
    private void register() {
        if (ble || registered || hid == null) return;
        BluetoothHidDeviceAppSdpSettings s = new BluetoothHidDeviceAppSdpSettings(gamepad ? "Phone Gamepad" : "Phone Keyboard", "Phone remote", "YOMPIX",
                gamepad ? (byte) (BluetoothHidDevice.SUBCLASS1_NONE | BluetoothHidDevice.SUBCLASS2_GAMEPAD) : BluetoothHidDevice.SUBCLASS1_COMBO, gamepad ? Hid.GAMEPAD : Hid.COMBO);
        ui.state("Готовлю Bluetooth…", "", 0);
        if (!hid.registerApp(s, null, null, Runnable::run, call)) ui.state("Телефон не дал стать пультом", "Закрой другие такие приложения, выключи и включи Bluetooth", 2);
    }
    /** Уходим с экрана: отпустить кнопки и освободить роль (Android всё равно снимает её у фоновых). */
    void close() {
        wantOpen = false; Ble l = le; le = null; if (l != null) io.post(() -> { flush(true, l); host = null; io.postDelayed(l::stop, 60); }); BluetoothHidDevice d = hid; if (d == null) return;
        io.post(() -> { flush(true); if (registered) { registered = false; host = null; leaving = true; try { d.unregisterApp(); } catch (Exception e) { } } });
    }
    void destroy() { close(); io.postDelayed(() -> { if (hid != null) bt.closeProfileProxy(BluetoothProfile.HID_DEVICE, hid); th.quitSafely(); }, 200); }

    void kind(int k) { ble = k == 0; gamepad = k == 2; }
    void setKind(int k) { close(); kind(k); want = null; main.postDelayed(this::open, 700); }

    void connect(BluetoothDevice d) {
        if (ble) return;   // по BLE подключается сама приставка
        want = d; ui.state("Подключаюсь: " + name(d), "", 0);
        if (hid == null || !registered) return;   // подключимся, когда зарегистрируемся
        main.removeCallbacks(late); main.postDelayed(late, 30000);
        if (d.getBondState() == BluetoothDevice.BOND_BONDING) { log("пара уже создаётся"); return; }
        log(d.getBondState() == BluetoothDevice.BOND_BONDED ? "пара есть, подключаюсь" : "создаю пару");
        if (d.getBondState() != BluetoothDevice.BOND_BONDED) { if (!d.createBond()) ui.state("Не вышло создать пару", "Попробуй найти телефон с приставки", 2); return; }
        if (!hid.connect(d)) ui.state("Не вышло подключиться", "Удали пару на обоих устройствах и попробуй ещё раз", 2);
    }
    void bonded(BluetoothDevice d) { if (d.equals(want) && registered) connect(d); }
    private final Runnable late = () -> { if (!ble && host == null && wantOpen) { log("30 секунд без ответа"); Link.this.ui.state("Приставка не отвечает", "«Меню» → «Журнал связи» покажет, что случилось", 2); } };
    boolean connected() { return host != null; }
    static String name(BluetoothDevice d) { String n = d.getName(); return n == null || n.isEmpty() ? d.getAddress() : n; }

    private final BluetoothHidDevice.Callback call = new BluetoothHidDevice.Callback() {
        @Override public void onAppStatusChanged(BluetoothDevice d, boolean r) {
            log(r ? "телефон готов быть " + (gamepad ? "джойстиком" : "клавиатурой") : "роль клавиатуры снята");
            registered = r; if (!r) { host = null; boolean mine = leaving; leaving = false; if (wantOpen && mine) { main.post(Link.this::register); return; } if (wantOpen) ui.state("Пульт не активен", "Нажми «Подключить»", 0); return; }
            if (!wantOpen) { close(); return; }
            BluetoothDevice t = want != null ? want : d; if (t != null) main.post(() -> connect(t)); else ui.state("Готов к подключению", "Нажми «Подключить»", 0);
        }
        @Override public void onConnectionStateChanged(BluetoothDevice d, int s) {
            log("связь: " + (s == BluetoothProfile.STATE_CONNECTED ? "подключено" : s == BluetoothProfile.STATE_CONNECTING ? "подключаюсь" : s == BluetoothProfile.STATE_DISCONNECTED ? "отключено" : "отключаюсь") + ", " + name(d));
            if (s == BluetoothProfile.STATE_CONNECTED) { main.removeCallbacks(late); host = d; want = d; lastK = lastM = lastP = null; ui.state("Подключено: " + name(d), "", 1);
                cx.getSharedPreferences("p", 0).edit().putString("host", d.getAddress()).apply(); changed(); }
            else if (s == BluetoothProfile.STATE_CONNECTING) ui.state("Подключаюсь: " + name(d), "", 0);
            else if (s == BluetoothProfile.STATE_DISCONNECTED) { if (host == null || d.equals(host)) { boolean was = host != null; host = null; if (wantOpen) ui.state(was ? "Связь потеряна" : "Не подключилось", "Нажми «Подключить»", 2); } }
        }
        @Override public void onGetReport(BluetoothDevice d, byte type, byte id, int size) {
            byte[] r = type != BluetoothHidDevice.REPORT_TYPE_INPUT ? null : id == Hid.KEYS && !gamepad ? new byte[8] : id == Hid.MOUSE && !gamepad ? new byte[4] : id == Hid.PAD && gamepad ? Hid.pad(0, 0, 0, 0, 0, 0, 0) : null;
            if (r != null) hid.replyReport(d, type, id, r); else hid.reportError(d, BluetoothHidDevice.ERROR_RSP_INVALID_RPT_ID);
        }
        @Override public void onSetReport(BluetoothDevice d, byte type, byte id, byte[] x) { hid.reportError(d, BluetoothHidDevice.ERROR_RSP_SUCCESS); }
        @Override public void onVirtualCableUnplug(BluetoothDevice d) { log("приставка удалила телефон"); host = null; want = null; cx.getSharedPreferences("p", 0).edit().remove("host").apply(); ui.state("Приставка разорвала пару", "Создай пару заново", 2); }
    };

    /** Состояние экрана поменялось. */
    void changed() { io.post(() -> { flush(false); if (!ticking && moving()) { ticking = true; io.postDelayed(tick, 10); } }); }
    private boolean moving() { return host != null && !gamepad && (v.rx != 0 || v.ry != 0); }
    /** Сдвиг мыши от тачпада и гироскопа, в точках. */
    void nudge(float dx, float dy) { io.post(() -> { fx += dx; fy += dy; if (!ticking) flush(false); }); }
    int[] now() { return menu ? Hid.MENU : map; }
    private final Runnable tick = new Runnable() { public void run() { flush(false); if (moving()) io.postDelayed(this, 10); else ticking = false; } };

    /** Не отправилось — повторить: потерянное «отпустил» оставило бы кнопку зажатой. */
    private boolean out(int id, byte[] r) { Ble l = le; BluetoothDevice d = host; BluetoothHidDevice x = hid; return ble ? l != null && l.send(id, r) : x != null && d != null && x.sendReport(d, id, r); }
    private boolean send(int id, byte[] r) { if (out(id, r)) return true; io.removeCallbacks(again); io.postDelayed(again, 15); return false; }
    private final Runnable again = () -> { if (host != null) flush(false); };

    private void flush(boolean zero) { flush(zero, null); }
    private void flush(boolean zero, Ble last) {
        if (last != null) { for (int id : gamepad ? new int[]{Hid.PAD} : new int[]{Hid.KEYS}) last.send(id, gamepad ? Hid.pad(0, 0, 0, 0, 0, 0, 0) : new byte[8]); return; }   // уходим: отпустить кнопки
        if (host == null) return; int b = zero ? 0 : v.buttons;
        if (gamepad) { byte[] r = zero ? Hid.pad(0, 0, 0, 0, 0, 0, 0) : Hid.pad(b, v.lx, v.ly, v.rx + v.gx, v.ry + v.gy, v.l2, v.r2); if (!Arrays.equals(r, lastP) && send(Hid.PAD, r)) lastP = r; return; }
        byte[] k = zero ? new byte[8] : Hid.keys(b, v.lx, v.ly, now(), menu); if (!Arrays.equals(k, lastK) && send(Hid.KEYS, k)) lastK = k;
        if (!zero && ticking) { float l = (float) Math.hypot(v.rx, v.ry); fx += v.rx * l * speed; fy += v.ry * l * speed; }   // у центра — точнее, у края — быстрее
        int dx = zero ? 0 : Hid.clamp((int) fx), dy = zero ? 0 : Hid.clamp((int) fy); if (zero) fx = fy = 0;
        byte[] m = Hid.mouse(b, now(), dx, dy); if ((dx != 0 || dy != 0 || !Arrays.equals(m, lastM)) && send(Hid.MOUSE, m)) { lastM = m; fx -= dx; fy -= dy; }   // не ушло — сдвиг не теряем
        if (!ticking && (Math.abs(fx) >= 1 || Math.abs(fy) >= 1)) { io.removeCallbacks(again); io.postDelayed(again, 8); }   // длинный свайп — в несколько отчётов
    }
}
