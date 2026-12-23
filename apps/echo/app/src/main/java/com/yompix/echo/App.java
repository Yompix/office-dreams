package com.yompix.echo;

import android.app.*;
import android.content.*;
import android.os.*;
import com.yompix.echo.core.*;
import com.yompix.echo.core.Model.*;
import java.text.SimpleDateFormat;
import java.util.*;
import java.util.concurrent.*;

/** Один движок на всё приложение: экран и фоновая служба работают с ним вместе. */
public final class App extends Application implements Engine.Listener {
    static App me; Engine engine; DbStore db; String broken; Ring audio; final Handler ui = new Handler(Looper.getMainLooper()); final ExecutorService net = Executors.newSingleThreadExecutor(); SharedPreferences set;
    interface Watch { void changed(); void call(Engine.Call c, int state); } Watch watch; String open;   // open — чат на экране, по нему не звеним
    private static final StringBuilder LOG = new StringBuilder(); private boolean queued;

    @Override public void onCreate() {
        super.onCreate(); me = this; set = getSharedPreferences("set", 0); NotificationManager n = getSystemService(NotificationManager.class);
        n.createNotificationChannel(new NotificationChannel("bg", "Связь с телефонами рядом", NotificationManager.IMPORTANCE_MIN)); n.createNotificationChannel(new NotificationChannel("msg", "Сообщения", NotificationManager.IMPORTANCE_HIGH));
        NotificationChannel r = new NotificationChannel("ring", "Звонки", NotificationManager.IMPORTANCE_HIGH); r.setSound(null, null); n.createNotificationChannel(r); audio = new Ring(this); start();
    }
    void start() { try { db = new DbStore(this); engine = new Engine(db, this, System::currentTimeMillis); broken = null; } catch (Throwable e) { engine = null; broken = e.getClass().getSimpleName(); log("база не открылась: " + e); if (BuildConfig.DEBUG) android.util.Log.e("ECHO", "db", e); } }
    static synchronized void trace(String s) { if (BuildConfig.DEBUG) android.util.Log.i("ECHO", s); LOG.append(new SimpleDateFormat("HH:mm:ss ", Locale.US).format(new Date())).append(s).append('\n'); if (LOG.length() > 12000) LOG.delete(0, LOG.indexOf("\n", 3000) + 1); }
    static synchronized String traces() { return LOG.toString(); }

    @Override public void log(String s) { trace(s); }
    @Override public void changed() { synchronized (this) { if (queued) return; queued = true; } ui.postDelayed(() -> { synchronized (this) { queued = false; } if (watch != null) watch.changed(); }, 60); }
    @Override public void message(Msg m) { ui.post(() -> { if (m.chat.equals(open)) return; Contact c = engine.contact(m.from); Group g = engine.group(m.chat); notify(m.chat, c == null ? "Друг" : c.name, g == null ? "Новое сообщение" : "Сообщение в группе «" + g.name + "»"); }); }
    @Override public void call(Engine.Call c) { int s = c.state; ui.post(() -> { audio.state(c, s); Node.call(this, c, s); if (watch != null) watch.call(c, s); }); }
    @Override public void voice(byte[] f) { audio.play(f); }

    /** Текст сообщения в уведомление не кладём: его видно на заблокированном экране. */
    private void notify(String chat, String who, String what) {
        PendingIntent p = PendingIntent.getActivity(this, chat.hashCode(), new Intent(this, Main.class).setData(android.net.Uri.fromParts("echo", chat, null)).putExtra("chat", chat).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        getSystemService(NotificationManager.class).notify(chat, 2, new Notification.Builder(this, "msg").setSmallIcon(R.drawable.ic_note).setColor(0xFF5CE0B8).setContentTitle(who).setContentText(what).setAutoCancel(true).setContentIntent(p).build());
    }
    void unnotify(String chat) { getSystemService(NotificationManager.class).cancel(chat, 2); }
}
