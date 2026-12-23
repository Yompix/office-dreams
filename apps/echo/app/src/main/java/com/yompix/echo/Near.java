package com.yompix.echo;

import android.*;
import android.content.Context;
import android.os.*;
import com.google.android.gms.common.GoogleApiAvailability;
import com.google.android.gms.nearby.Nearby;
import com.google.android.gms.nearby.connection.*;
import com.yompix.echo.core.*;
import java.util.*;
import java.util.concurrent.atomic.AtomicInteger;

/** Телефоны рядом по Bluetooth и Wi-Fi через Google Nearby. Интернет и точка доступа не нужны. Все вызовы — в главном потоке. */
final class Near {
    private static final String ID = "com.yompix.echo.1"; private static final int MAX = 4;
    private final Context c; private final ConnectionsClient n; private final Handler h = new Handler(Looper.getMainLooper()); private final String my = Bin.hex(Bin.random(4)); private boolean adv, disc, stopped; private long pause; private String err = "";
    private final Map<String, L> links = new HashMap<>(); private final Map<String, String> seen = new HashMap<>(); private final Set<String> busy = new HashSet<>();
    Near(Context c) { this.c = c; n = Nearby.getConnectionsClient(c); }
    int visible() { return seen.size(); }
    String state() { return links.size() + " подключено, " + seen.size() + " видно" + (adv && disc ? "" : ", поиск не идёт" + (err.isEmpty() ? "" : " (" + err + ")")); }

    static String[] perms() { return Build.VERSION.SDK_INT >= 33 ? new String[]{Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.NEARBY_WIFI_DEVICES} : Build.VERSION.SDK_INT >= 31 ? new String[]{Manifest.permission.BLUETOOTH_ADVERTISE, Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION} : new String[]{Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION}; }
    static boolean allowed(Context c) { for (String p : perms()) if (!Node.can(c, p)) return false; return true; }

    /** Можно звать сколько угодно: включает то, что ещё не включено. */
    void start() { h.post(() -> {
        if (stopped || adv && disc) return; if (!allowed(c)) { err = "нет разрешений"; return; } if (GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(c) != 0) { err = "нет сервисов Google"; return; }
        if (!adv) { adv = true; n.startAdvertising(my, ID, life, new AdvertisingOptions.Builder().setStrategy(Strategy.P2P_CLUSTER).build()).addOnFailureListener(e -> { if (code(e) != ConnectionsStatusCodes.STATUS_ALREADY_ADVERTISING) { adv = false; fail(e); } }); }
        if (!disc && SystemClock.elapsedRealtime() > pause) { disc = true; n.startDiscovery(ID, find, new DiscoveryOptions.Builder().setStrategy(Strategy.P2P_CLUSTER).build()).addOnFailureListener(e -> { if (code(e) != ConnectionsStatusCodes.STATUS_ALREADY_DISCOVERING) { disc = false; fail(e); } }); }
    }); }
    /** Bluetooth или Wi-Fi включили позже — библиотека Google сама новое радио не подхватывает. */
    void reset() { h.post(() -> { if (stopped) return; App.trace("поиск рядом: перезапуск"); n.stopAllEndpoints(); n.stopAdvertising(); n.stopDiscovery(); adv = disc = false; seen.clear(); busy.clear(); for (L l : links.values()) App.me.net.execute(() -> App.me.engine.down(l)); links.clear(); h.postDelayed(this::start, 1500); }); }
    /** Пока идёт поиск, соединение часто срывается: на время попытки поиск выключаем. */
    private void quiet(long ms) { pause = SystemClock.elapsedRealtime() + ms; if (disc) { n.stopDiscovery(); disc = false; } h.postDelayed(this::start, ms + 100); }
    private static int code(Exception e) { return e instanceof com.google.android.gms.common.api.ApiException ? ((com.google.android.gms.common.api.ApiException) e).getStatusCode() : -1; }
    private void fail(Exception e) { String s = ConnectionsStatusCodes.getStatusCodeString(code(e)); if (!s.equals(err)) App.trace("поиск рядом: " + s); err = s; }
    void stop() { h.post(() -> { stopped = true; n.stopAllEndpoints(); n.stopAdvertising(); n.stopDiscovery(); for (L l : links.values()) App.me.net.execute(() -> App.me.engine.down(l)); links.clear(); }); }

    private final EndpointDiscoveryCallback find = new EndpointDiscoveryCallback() {
        @Override public void onEndpointFound(String id, DiscoveredEndpointInfo i) { if (!ID.equals(i.getServiceId())) return; if (seen.put(id, i.getEndpointName()) == null) { App.trace("Google Nearby: вижу телефон с «Эхо»"); App.me.changed(); } ask(id, my.compareTo(i.getEndpointName()) < 0 ? 300 : 8000); }
        @Override public void onEndpointLost(String id) { if (disc) seen.remove(id); }
    };
    /** Просит связи один из двоих (у кого имя «меньше»), второй — только если первый молчит. */
    private void ask(String id, long after) { h.postDelayed(() -> {
        if (stopped || !seen.containsKey(id) || links.containsKey(id) || busy.contains(id)) return; if (links.size() >= MAX) { ask(id, 60_000); return; } busy.add(id); quiet(12_000);
        n.requestConnection(my, id, life).addOnFailureListener(e -> { busy.remove(id); int k = code(e); if (k == ConnectionsStatusCodes.STATUS_ALREADY_CONNECTED_TO_ENDPOINT) return; App.trace("не соединился: " + ConnectionsStatusCodes.getStatusCodeString(k)); ask(id, 5000 + (long) (Math.random() * 10000)); });
    }, after); }

    private final ConnectionLifecycleCallback life = new ConnectionLifecycleCallback() {
        /** Соединяемся с любым «Эхо»: сосед видит только запечатанные конверты. */
        @Override public void onConnectionInitiated(String id, ConnectionInfo i) { busy.add(id); if (links.size() > MAX) n.rejectConnection(id); else n.acceptConnection(id, data).addOnFailureListener(e -> busy.remove(id)); }
        @Override public void onConnectionResult(String id, ConnectionResolution r) { busy.remove(id); if (r.getStatus().isSuccess()) { L l = new L(id); links.put(id, l); App.trace("соединились: Google Nearby"); App.me.net.execute(() -> App.me.engine.up(l)); } else { App.trace("Google Nearby: отказ, " + ConnectionsStatusCodes.getStatusCodeString(r.getStatus().getStatusCode())); ask(id, 10_000); } }
        @Override public void onDisconnected(String id) { L l = links.remove(id); busy.remove(id); if (l != null) { App.trace("телефон ушёл"); App.me.net.execute(() -> App.me.engine.down(l)); } ask(id, 3000); }
        @Override public void onBandwidthChanged(String id, BandwidthInfo b) { App.trace("скорость связи: " + (b.getQuality() == BandwidthInfo.Quality.HIGH ? "высокая" : b.getQuality() == BandwidthInfo.Quality.MEDIUM ? "средняя" : "низкая")); }
    };
    private final PayloadCallback data = new PayloadCallback() {
        @Override public void onPayloadReceived(String id, Payload p) { L l = links.get(id); byte[] b = p.getType() == Payload.Type.BYTES ? p.asBytes() : null; if (l == null || b == null) return; App.me.net.execute(() -> { byte[] f = l.in.join(b); if (f != null) App.me.engine.frame(l, f); }); }
        @Override public void onPayloadTransferUpdate(String id, PayloadTransferUpdate u) { L l = links.get(id); if (l == null || u.getStatus() == PayloadTransferUpdate.Status.IN_PROGRESS) return; if (l.sent.remove(u.getPayloadId()) && l.left.decrementAndGet() == 0) App.me.net.execute(() -> App.me.engine.drain()); }
    };
    private final class L implements Link {
        final String id; final Chunker in = new Chunker(); final AtomicInteger left = new AtomicInteger(); final Set<Long> sent = Collections.synchronizedSet(new HashSet<>()); L(String id) { this.id = id; }
        public int pending() { return left.get(); }
        public void send(byte[] f) { for (byte[] c : Chunker.split(f)) { Payload p = Payload.fromBytes(c); sent.add(p.getId()); left.incrementAndGet(); n.sendPayload(id, p).addOnFailureListener(e -> { if (sent.remove(p.getId())) left.decrementAndGet(); }); } }
    }
}
