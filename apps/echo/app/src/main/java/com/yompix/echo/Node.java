package com.yompix.echo;

import android.*;
import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.os.*;
import com.yompix.echo.core.*;
import com.yompix.echo.core.Model.Contact;

/** Фоновая служба: держит связь с телефонами рядом, пока экран выключен. */
public final class Node extends Service {
    private static Node me; private Near near; private Lan lan; private Bt bt; private HandlerThread th; private Handler h; private PowerManager.WakeLock lock;
    static void start(Context c) { try { c.startForegroundService(new Intent(c, Node.class)); } catch (RuntimeException e) { App.trace("служба не запустилась: " + e.getClass().getSimpleName()); } }
    static boolean running() { return me != null; }
    static void stop(Context c) { c.stopService(new Intent(c, Node.class)); }
    static String state() { return me == null ? "служба выключена" : "Bluetooth напрямую: " + me.bt.state() + "\nGoogle Nearby: " + me.near.state() + "\nОбщая сеть Wi-Fi: " + me.lan.state(); }
    static boolean can(Context c, String p) { return c.checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED; }

    @Override public IBinder onBind(Intent i) { return null; }
    @Override public int onStartCommand(Intent i, int f, int id) {
        if (!front(false)) { stopSelf(); return START_NOT_STICKY; } if (App.me.engine == null || !App.me.engine.ready()) { stopSelf(); return START_NOT_STICKY; }
        if (me == null) { me = this; th = new HandlerThread("echo"); th.start(); h = new Handler(th.getLooper()); lock = getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "echo:call"); lan = new Lan(this); lan.start(); near = new Near(this); bt = new Bt(this); registerReceiver(radio, new IntentFilter(android.bluetooth.BluetoothAdapter.ACTION_STATE_CHANGED)); h.post(tick); }
        near.start(); return START_STICKY;
    }
    private final Runnable tick = new Runnable() { int n; public void run() { try { App.me.engine.tick(); if (n % 15 == 0) near.start(); if (n++ % 3 == 0) { bt.start(); lan.check(); } } catch (RuntimeException e) { App.trace("tick: " + e.getClass().getSimpleName()); } h.postDelayed(this, 1000); } };
    @Override public void onDestroy() { if (me == this) { me = null; unregisterReceiver(radio); near.stop(); bt.stop(); lan.stop(); th.quitSafely(); if (lock.isHeld()) lock.release(); } super.onDestroy(); }

    static int visible() { return me == null ? 0 : Math.max(me.bt.visible(), me.near.visible()); }
    private final BroadcastReceiver radio = new BroadcastReceiver() { @Override public void onReceive(Context c, Intent i) { int s = i.getIntExtra(android.bluetooth.BluetoothAdapter.EXTRA_STATE, 0); if (s == android.bluetooth.BluetoothAdapter.STATE_ON || s == android.bluetooth.BluetoothAdapter.STATE_OFF) { App.trace(s == android.bluetooth.BluetoothAdapter.STATE_ON ? "Bluetooth включили" : "Bluetooth выключили"); near.reset(); h.post(bt::start); App.me.changed(); } } };

    private boolean front(boolean talking) {
        Engine.Call c = App.me.engine == null ? null : App.me.engine.call(); Contact p = c == null ? null : App.me.engine.contact(c.peer); boolean ring = c != null && c.state == Engine.Call.IN, away = App.me.watch == null;   // приложение открыто — экран звонка уже виден
        PendingIntent open = PendingIntent.getActivity(this, 1, new Intent(this, Main.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE);
        Notification.Builder b = new Notification.Builder(this, ring && away ? "ring" : "bg").setSmallIcon(R.drawable.ic_note).setColor(0xFF5CE0B8).setOngoing(true).setContentIntent(open).setContentTitle(c == null ? "Эхо на связи" : ring ? "Звонит " + p.name : "Разговор: " + p.name).setContentText(c == null ? "Ищет друзей рядом" : "Нажми, чтобы открыть");
        if (ring && away) b.setCategory(Notification.CATEGORY_CALL).setFullScreenIntent(open, true);
        try { if (Build.VERSION.SDK_INT >= 30) { int t = ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE; if (talking && can(this, Manifest.permission.RECORD_AUDIO)) t |= ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE; startForeground(1, b.build(), t); } else startForeground(1, b.build()); return true; }
        catch (RuntimeException e) { App.trace("нет прав для работы в фоне: " + e.getClass().getSimpleName()); if (talking) return front(false); return false; }
    }
    static void call(Context c, Engine.Call x, int state) { if (me == null) return; me.front(state == Engine.Call.TALK); if (state == Engine.Call.END) { if (me.lock.isHeld()) me.lock.release(); } else if (!me.lock.isHeld()) me.lock.acquire(4 * 3600_000L); }
}
