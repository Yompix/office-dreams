package com.yompix.ps4pad;

import android.Manifest;
import android.app.*;
import android.bluetooth.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.hardware.*;
import android.os.*;
import android.view.*;
import android.widget.*;
import java.util.*;

@SuppressWarnings("MissingPermission")
public class Main extends Activity implements SensorEventListener {
    private PadView v; private Link link; private BluetoothAdapter bt; private SharedPreferences sp; private boolean recv, asked, seen; private int speed = 1, gyro, light;
    private SensorManager sm; private Sensor gs, gg; private final float[] up = {0, 0, 1}; private long gt;
    private final List<BluetoothDevice> found = new ArrayList<>(); private ArrayAdapter<String> list; private AlertDialog dlg;
    private static final float[] SPEED = {7, 14, 24}; private static final String[] SPEEDN = {"Мышь: тише", "Мышь: средне", "Мышь: быстро"};

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b); sp = getSharedPreferences("p", 0); speed = sp.getInt("speed", 1);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        v = new PadView(this, new PadView.Top() { public void buzz(boolean s) { vib(s); } public void tap(int i) { top(i); } public void swipe(float x, float y) { if (link != null) link.nudge(x * 4 * SPEED[speed] / 14, y * 4 * SPEED[speed] / 14); } }, () -> { if (link != null) link.changed(); }); setContentView(v);
        BluetoothManager m = (BluetoothManager) getSystemService(BLUETOOTH_SERVICE); bt = m == null ? null : m.getAdapter();
        if (bt != null) { link = new Link(getApplicationContext(), bt, v, (s, sub, k) -> runOnUiThread(() -> say(s, sub, k))); link.gamepad = sp.getBoolean("pad", false); link.menu = sp.getBoolean("menu", true); link.speed = SPEED[speed]; loadMap(); }
        gyro = sp.getInt("gyro", 0); light = sp.getInt("light", 0); v.haptic = sp.getBoolean("haptic", true); sm = (SensorManager) getSystemService(SENSOR_SERVICE); gs = sm.getDefaultSensor(Sensor.TYPE_GYROSCOPE); gg = sm.getDefaultSensor(Sensor.TYPE_GRAVITY); if (gs == null) gyro = 0;
        labels();
        IntentFilter f = new IntentFilter(BluetoothDevice.ACTION_FOUND); f.addAction(BluetoothDevice.ACTION_BOND_STATE_CHANGED); f.addAction(BluetoothAdapter.ACTION_STATE_CHANGED); f.addAction(BluetoothAdapter.ACTION_DISCOVERY_FINISHED);
        registerReceiver(rx, f); recv = true;
        if (!sp.getBoolean("help", false)) { sp.edit().putBoolean("help", true).apply(); help(); }
    }
    private void say(String s, String sub, int k) { v.status = s; v.sub = sub.isEmpty() && k == 1 ? hint() : sub; v.statusColor = k == 1 ? 0xFF5BD68A : k == 2 ? 0xFFFFB454 : PadView.INK; v.invalidate(); }
    private String hint() { return link.gamepad ? "Режим «Джойстик»" : link.menu ? "✕ Enter · ○ Esc · стик — стрелки" : "Стики: WASD и мышь"; }
    private void labels() {
        boolean g = link != null && link.gamepad; v.top[1] = g ? "Вид: джойстик" : "Вид: клавиатура"; v.top[2] = g ? "—" : link == null || link.menu ? "Кнопки: меню" : "Кнопки: игра"; v.padMode = g; v.light = LIGHT[light];
        if (g || link == null) v.hints = null; else { v.hints = new String[Hid.COUNT]; int[] m = link.now(); for (int i = 0; i < m.length; i++) v.hints[i] = short1(Hid.nameOf(m[i])); }
        if (link != null && link.connected()) v.sub = hint(); v.invalidate();
    }

    private String[] perms() { return Build.VERSION.SDK_INT >= 31 ? new String[]{Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_SCAN} : new String[]{Manifest.permission.ACCESS_FINE_LOCATION}; }
    private boolean granted() { for (String p : perms()) if (checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) return false; return true; }
    /** До Android 12 разрешение нужно только для поиска — без него пульт тоже работает. */
    private boolean canLink() { return Build.VERSION.SDK_INT < 31 || granted(); }

    private void vib(boolean strong) { Vibrator m = (Vibrator) getSystemService(VIBRATOR_SERVICE); if (m != null && m.hasVibrator()) m.vibrate(VibrationEffect.createOneShot(strong ? 40 : 18, m.hasAmplitudeControl() ? strong ? 220 : 110 : VibrationEffect.DEFAULT_AMPLITUDE)); }
    private long back;
    /** Случайный жест «назад» в игре не должен закрывать пульт. */
    @Override public void onBackPressed() { long t = SystemClock.elapsedRealtime(); if (t - back < 2000) { super.onBackPressed(); return; } back = t; Toast.makeText(this, "Ещё раз «Назад» — выйти", Toast.LENGTH_SHORT).show(); }

    @Override protected void onResume() { super.onResume(); immersive(); start(); sensors(true); }
    private void start() {
        if (bt == null) { say("Нет Bluetooth", "На этом телефоне пульт не заработает", 2); return; }
        if (!canLink()) { say("Нужно разрешение", "Нажми «Подключить» и разреши «Устройства рядом»", 2); if (!asked) { asked = true; requestPermissions(perms(), 1); } return; }
        if (!bt.isEnabled()) { say("Bluetooth выключен", "Нажми «Подключить», чтобы включить", 2); return; }
        String a = sp.getString("host", null); link.open(); if (a != null && !link.connected() && !seen) { seen = true; link.connect(bt.getRemoteDevice(a)); }
    }
    @Override protected void onPause() { super.onPause(); sensors(false); v.release(); }
    @Override protected void onStop() { super.onStop(); if (link != null && canLink()) { if (bt.isDiscovering()) bt.cancelDiscovery(); link.close(); } }
    @Override protected void onDestroy() { super.onDestroy(); if (recv) unregisterReceiver(rx); if (link != null && canLink()) link.destroy(); }
    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) immersive(); else v.release(); }
    @SuppressWarnings("deprecation") private void immersive() { v.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN); }
    @Override public void onRequestPermissionsResult(int c, String[] p, int[] g) {
        if (c == 1) { start(); return; }
        if (granted()) scan(); else say("Поиску нужно разрешение", "Или найди телефон с приставки: «Сделать телефон видимым»", 2);
    }
    @Override protected void onActivityResult(int c, int res, Intent d) { if (c == 3) { if (res == RESULT_CANCELED) say("Телефон не виден", "Нажми «Подключить» → «Сделать видимым»", 2); else say("Телефон виден 5 минут", "Ищи «" + bt.getName() + "» на PS4", 0); } }

    private void top(int i) {
        if (i == 4) { help(); return; }
        if (link == null) { start(); return; }
        if (i == 0) { connect(); return; }
        if (!canLink()) { requestPermissions(perms(), 1); return; }
        if (i == 1) new AlertDialog.Builder(this).setTitle("Чем притвориться").setItems(new String[]{"Клавиатура и мышь — основной вариант для PS4", "Джойстик — для опыта. PS4, скорее всего, не примет, а ПК и Android примут"}, (x, n) -> {
            if (link.gamepad == (n == 1)) return; sp.edit().putBoolean("pad", n == 1).apply(); link.setGamepad(n == 1); labels(); say("Вид поменялся", "Удали старую пару на обоих устройствах и создай новую", 0); }).show();
        else if (i == 2 && link.gamepad) return;
        else if (i == 2) { link.menu = !link.menu; sp.edit().putBoolean("menu", link.menu).apply(); labels(); link.changed(); }
        else settings();
    }
    private static final int[] LIGHT = {0xFF3D7BFF, 0xFFFF4D5E, 0xFF3FD07C, 0xFFFF7AD9}; private static final String[] LIGHTN = {"синий", "красный", "зелёный", "розовый"}, GYRON = {"выключен", "включён всегда", "только с зажатым L2"};
    private static String short1(String s) { return s.equals("ничего") ? "" : s.replace("мышь: левая", "ЛКМ").replace("мышь: правая", "ПКМ").replace("мышь: средняя", "СКМ").replace("стрелка вверх", "").replace("стрелка вниз", "").replace("стрелка влево", "").replace("стрелка вправо", "").replace("Print Screen", "PrtSc"); }
    private void loadMap() { String[] m = sp.getString("map", "").split(","); if (m.length == Hid.COUNT) try { int[] r = new int[m.length]; for (int i = 0; i < r.length; i++) { r[i] = Integer.parseInt(m[i]); if (Hid.nameOf(r[i]).equals("?")) return; } link.map = r; } catch (NumberFormatException e) { } }
    private void saveMap(int[] m) { StringBuilder s = new StringBuilder(); for (int k : m) s.append(s.length() == 0 ? "" : ",").append(k); link.map = m; sp.edit().putString("map", s.toString()).apply(); labels(); }
    private void settings() {
        String[] it = {SPEEDN[speed], "Гироскоп: " + (gs == null ? "нет в этом телефоне" : GYRON[gyro]), "Вибрация при нажатии: " + (v.haptic ? "да" : "нет"), "Цвет подсветки: " + LIGHTN[light], "Назначить кнопки для игры", "Вернуть кнопки как было"};
        new AlertDialog.Builder(this).setTitle("Настройки").setItems(it, (x, k) -> {
            if (k == 4) { remap(); return; }
            if (k == 5) saveMap(Hid.GAME.clone());
            else { if (k == 0) { speed = (speed + 1) % 3; link.speed = SPEED[speed]; } else if (k == 1 && gs != null) { gyro = (gyro + 1) % 3; sensors(true); } else if (k == 2) v.haptic = !v.haptic; else if (k == 3) light = (light + 1) % LIGHT.length;
                sp.edit().putInt("speed", speed).putInt("gyro", gyro).putBoolean("haptic", v.haptic).putInt("light", light).apply(); labels(); }
            settings(); }).setNegativeButton("Закрыть", null).show();
    }
    private void remap() {
        String[] b = {"✕ крест", "○ круг", "□ квадрат", "△ треугольник", "L1", "R1", "L2", "R2", "SHARE", "OPTIONS", "L3", "R3", "PS", "Тачпад (касание)", "Вверх", "Вправо", "Вниз", "Влево"}, it = new String[b.length]; int[] m = link.map.clone();
        for (int i = 0; i < b.length; i++) it[i] = b[i] + "  →  " + Hid.nameOf(m[i]);
        new AlertDialog.Builder(this).setTitle("Какую кнопку поменять").setItems(it, (x, k) -> new AlertDialog.Builder(this).setTitle(b[k]).setItems(Hid.NAMES, (y, n) -> { m[k] = Hid.CODES[n]; saveMap(m); remap(); }).show()).setNegativeButton("Готово", null).show();
    }

    /** Гироскоп: поворот вокруг вертикали — влево-вправо, наклон — вверх-вниз. */
    private void sensors(boolean on) { sm.unregisterListener(this); gt = 0; v.gx = v.gy = 0; if (on && gyro > 0 && gs != null) { sm.registerListener(this, gs, 10000); if (gg != null) sm.registerListener(this, gg, 50000); } }
    @Override public void onAccuracyChanged(Sensor s, int a) { }
    @Override public void onSensorChanged(SensorEvent e) {
        float[] q = e.values;
        if (e.sensor.getType() == Sensor.TYPE_GRAVITY) { float l = (float) Math.sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2]); if (l > 1) for (int i = 0; i < 3; i++) up[i] = q[i] / l; return; }
        float dt = gt == 0 ? 0 : (e.timestamp - gt) * 1e-9f; gt = e.timestamp; if (dt <= 0 || dt > .1f || link == null) return;
        if (gyro == 2 && !Hid.on(v.buttons, Hid.L2)) { if (v.gx != 0 || v.gy != 0) { v.gx = v.gy = 0; link.changed(); } return; }
        int s = getWindowManager().getDefaultDisplay().getRotation() == Surface.ROTATION_270 ? -1 : 1;   // телефон в ландшафте может лежать любой стороной
        float yaw = -(q[0] * up[0] + q[1] * up[1] + q[2] * up[2]), pitch = s * q[1]; if (Math.abs(yaw) < .03f) yaw = 0; if (Math.abs(pitch) < .03f) pitch = 0;
        if (link.gamepad) { v.gx = Math.max(-1, Math.min(1, yaw * .6f)); v.gy = Math.max(-1, Math.min(1, pitch * .6f)); link.changed(); }
        else if (yaw != 0 || pitch != 0) link.nudge(yaw * dt * 900 * SPEED[speed] / 14, pitch * dt * 900 * SPEED[speed] / 14);
    }
    private void connect() {
        if (!canLink()) { if (asked && !shouldShowRequestPermissionRationale(perms()[0])) startActivity(new Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:" + getPackageName()))); else { asked = true; requestPermissions(perms(), 1); } return; }
        if (!bt.isEnabled()) { startActivityForResult(new Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE), 2); return; }
        link.open(); List<BluetoothDevice> known = new ArrayList<>(bt.getBondedDevices()); List<String> n = new ArrayList<>(Arrays.asList("Сделать телефон видимым (потом искать его на PS4)", "Найти приставку с телефона"));
        for (BluetoothDevice d : known) n.add("Знакомое: " + Link.name(d));
        new AlertDialog.Builder(this).setTitle("Подключение").setItems(n.toArray(new String[0]), (x, k) -> {
            if (k == 0) startActivityForResult(new Intent(BluetoothAdapter.ACTION_REQUEST_DISCOVERABLE).putExtra(BluetoothAdapter.EXTRA_DISCOVERABLE_DURATION, 300), 3);
            else if (k == 1) { if (granted()) scan(); else requestPermissions(perms(), 4); } else link.connect(known.get(k - 2)); }).show();
    }
    private void scan() {
        found.clear(); list = new ArrayAdapter<>(this, android.R.layout.simple_list_item_1);
        dlg = new AlertDialog.Builder(this).setTitle("Ищу… На PS4 открой «Устройства Bluetooth»").setAdapter(list, (x, k) -> { bt.cancelDiscovery(); link.connect(found.get(k)); }).setNegativeButton("Закрыть", null).setOnDismissListener(x -> { if (canLink()) bt.cancelDiscovery(); }).show();
        if (!bt.startDiscovery()) dlg.setTitle("Поиск не запустился. Включи геолокацию и попробуй ещё раз");
    }
    private final BroadcastReceiver rx = new BroadcastReceiver() { public void onReceive(Context c, Intent i) {
        String a = i.getAction(); BluetoothDevice d = i.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE);
        if (BluetoothDevice.ACTION_FOUND.equals(a) && list != null && d != null && !found.contains(d)) { found.add(d); list.add(Link.name(d)); }
        else if (BluetoothDevice.ACTION_BOND_STATE_CHANGED.equals(a) && d != null && link != null && i.getIntExtra(BluetoothDevice.EXTRA_BOND_STATE, 0) == BluetoothDevice.BOND_BONDED) link.bonded(d);
        else if (BluetoothAdapter.ACTION_DISCOVERY_FINISHED.equals(a) && dlg != null && dlg.isShowing()) dlg.setTitle(found.isEmpty() ? "Ничего не нашлось" : "Поиск закончен. Выбери приставку");
        else if (BluetoothAdapter.ACTION_STATE_CHANGED.equals(a) && hasWindowFocus()) start();
    } };
    private void help() {
        new AlertDialog.Builder(this).setTitle("Как подключить к PS4").setMessage(
            "Телефон притворяется Bluetooth-клавиатурой и мышью. Интернет не нужен.\n\n" +
            "1. Открой на PS4: Настройки → Устройства → Устройства Bluetooth. Дойти туда можно USB-клавиатурой или джойстиком по кабелю.\n" +
            "2. Здесь: «Подключить» → «Сделать телефон видимым».\n" +
            "3. На PS4 выбери телефон и подтверди код на обоих экранах.\n" +
            "4. Если PS4 не видит телефон: «Подключить» → «Найти приставку с телефона».\n\n" +
            "«Кнопки: меню» — стрелки, ✕ = Enter, ○ = Esc.\n«Кнопки: игра» — левый стик WASD, правый стик мышь. Что нажимает каждая кнопка, меняется в «Настройках».\nТачпад: свайп двигает мышь, касание — нажатие. Гироскоп включается в «Настройках».\n\n" +
            "Важно: играть можно только в игры, которые на PS4 понимают клавиатуру и мышь. Остальные ждут настоящий джойстик.").setPositiveButton("Понятно", null).show();
    }
}
