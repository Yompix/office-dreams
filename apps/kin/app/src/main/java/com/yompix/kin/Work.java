package com.yompix.kin;

import android.app.*;
import android.content.*;
import android.content.pm.ServiceInfo;
import android.net.wifi.WifiManager;
import android.os.*;
import com.yompix.kin.core.*;

/** Держит передачу живой при выключенном экране. Через 30 минут без дела раздача закрывается сама. */
public final class Work extends Service {
    private PowerManager.WakeLock cpu; private WifiManager.WifiLock wifi; private final Handler h = new Handler(Looper.getMainLooper());
    static void start(Context c) { c.startForegroundService(new Intent(c, Work.class)); }
    @Override public IBinder onBind(Intent i) { return null; }
    @SuppressWarnings("deprecation") @Override public void onCreate() { super.onCreate(); cpu = getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "kin:work"); wifi = getApplicationContext().getSystemService(WifiManager.class).createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "kin:work"); cpu.setReferenceCounted(false); wifi.setReferenceCounted(false); h.post(tick); }
    @Override public int onStartCommand(Intent i, int f, int id) { if (Build.VERSION.SDK_INT >= 29) startForeground(1, note(), ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC); else startForeground(1, note()); if (i != null && "stop".equals(i.getAction())) { App.me.close(); App.me.drop(); end(); } return START_NOT_STICKY; }
    private final Runnable tick = new Runnable() { @Override public void run() {
        App a = App.me; a.tick(); if (a.server != null && a.server.idle() > 30 * 60_000) a.close(); boolean work = a.busy() || a.server != null; if (!work) { a.changed(); end(); return; }
        if (a.busy() || a.server != null && a.server.idle() < 5 * 60_000) { cpu.acquire(10 * 60_000L); wifi.acquire(); } else { cpu.release(); wifi.release(); }
        getSystemService(NotificationManager.class).notify(1, note()); a.changed(); h.postDelayed(this, 1000);
    } };
    private void end() { h.removeCallbacks(tick); stopForeground(STOP_FOREGROUND_REMOVE); stopSelf(); }
    @Override public void onDestroy() { h.removeCallbacks(tick); cpu.release(); wifi.release(); super.onDestroy(); }
    private Notification note() {
        App a = App.me; Fetch f = a.fetch; String t = "Раздача включена", s = a.server == null ? "" : "Файлов: " + a.server.items().size(); Notification.Builder b = new Notification.Builder(this, "work"); if (a.busy()) { long all = f.total(); t = f.state == Fetch.LOST ? "Связь пропала, жду…" : "Скачиваю"; s = Names.size(f.got.get()) + " из " + Names.size(all); b.setProgress(1000, all == 0 ? 0 : (int) (f.got.get() * 1000 / all), all == 0); }
        if (a.speed > 10_000) s += ", " + Names.size(a.speed) + "/с"; PendingIntent open = PendingIntent.getActivity(this, 0, new Intent(this, Main.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE), stop = PendingIntent.getService(this, 1, new Intent(this, Work.class).setAction("stop"), PendingIntent.FLAG_IMMUTABLE);
        return b.setSmallIcon(R.drawable.ic_note).setContentTitle(t).setContentText(s).setContentIntent(open).setOngoing(true).setOnlyAlertOnce(true).setColor(Ui.ACC).addAction(new Notification.Action.Builder(null, "Остановить", stop).build()).build();
    }
}
