package com.yompix.kin;

import android.Manifest;
import android.annotation.SuppressLint;
import android.content.Context;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.net.*;
import android.net.wifi.*;
import android.os.*;
import com.yompix.kin.core.Server;
import java.net.*;
import java.util.*;
import java.util.function.*;

/** Сеть: свой адрес, своя точка доступа без интернета, подключение к чужой. */
@SuppressWarnings("deprecation")
final class Net {
    static ConnectivityManager cm(Context c) { return c.getSystemService(ConnectivityManager.class); } private static WifiManager wm(Context c) { return c.getApplicationContext().getSystemService(WifiManager.class); }
    /** Адрес телефона в общей сети: Wi-Fi, кабель или своя точка доступа. Мобильная сеть и VPN не подходят. */
    static String address(Context c) {
        try { for (Network n : cm(c).getAllNetworks()) { NetworkCapabilities k = cm(c).getNetworkCapabilities(n); LinkProperties l = cm(c).getLinkProperties(n); if (k == null || l == null || !k.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) || !(k.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) || k.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET))) continue; for (LinkAddress a : l.getLinkAddresses()) if (ok(a.getAddress())) return a.getAddress().getHostAddress(); } } catch (RuntimeException e) { /* спросим у самих сетевых карт */ }
        for (Map.Entry<String, String> e : cards().entrySet()) return e.getValue(); return null;
    }
    private static boolean ok(InetAddress a) { return a instanceof Inet4Address && !a.isLoopbackAddress() && a.isSiteLocalAddress(); }
    /** Сетевые карты, кроме мобильной сети и VPN: имя → адрес. */
    static Map<String, String> cards() { Map<String, String> m = new TreeMap<>(); try { for (NetworkInterface n : Collections.list(NetworkInterface.getNetworkInterfaces())) { if (!n.isUp() || n.getName().matches("(rmnet|r_rmnet|ccmni|pdp|tun|ppp|dummy|clat|v4-|ipsec|wg|lo|seth|usb_rmnet).*")) continue; for (InetAddress a : Collections.list(n.getInetAddresses())) if (ok(a)) m.put(n.getName(), a.getHostAddress()); } } catch (SocketException | RuntimeException e) { /* сетей нет */ } return m; }
    static boolean vpn(Context c) { try { for (Network n : cm(c).getAllNetworks()) { NetworkCapabilities k = cm(c).getNetworkCapabilities(n); if (k != null && k.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return true; } } catch (RuntimeException e) { /* не узнать */ } return false; }

    static String[] perms() { return new String[]{Build.VERSION.SDK_INT >= 33 ? Manifest.permission.NEARBY_WIFI_DEVICES : Manifest.permission.ACCESS_FINE_LOCATION}; }
    static boolean allowed(Context c) { return c.checkSelfPermission(perms()[0]) == PackageManager.PERMISSION_GRANTED; }
    static boolean place(Context c) { LocationManager l = c.getSystemService(LocationManager.class); return Build.VERSION.SDK_INT >= 33 || l == null || (Build.VERSION.SDK_INT >= 28 ? l.isLocationEnabled() : l.isProviderEnabled(LocationManager.NETWORK_PROVIDER) || l.isProviderEnabled(LocationManager.GPS_PROVIDER)); }

    /** Своя точка доступа без интернета. */
    static final class Spot { String name, pass, ip; private WifiManager.LocalOnlyHotspotReservation r; void close() { try { if (r != null) r.close(); } catch (RuntimeException e) { /* закрыта */ } r = null; }
        String qr() { return "WIFI:T:WPA;S:" + esc(name) + ";P:" + esc(pass) + ";;"; } private static String esc(String s) { return s.replaceAll("([\\\\;,:\"])", "\\\\$1"); } }
    @SuppressLint("MissingPermission") static void spot(Context c, Handler h, Consumer<Spot> ok, Consumer<String> bad, Runnable lost) {
        Map<String, String> was = cards(); Spot s = new Spot(); try { wm(c).startLocalOnlyHotspot(new WifiManager.LocalOnlyHotspotCallback() {
            @Override public void onStarted(WifiManager.LocalOnlyHotspotReservation r) { s.r = r; if (Build.VERSION.SDK_INT >= 30) { s.name = r.getSoftApConfiguration().getSsid(); s.pass = r.getSoftApConfiguration().getPassphrase(); } else { s.name = r.getWifiConfiguration().SSID; s.pass = r.getWifiConfiguration().preSharedKey; } if (s.name == null || s.pass == null) { s.close(); bad.accept("Телефон не показал пароль своей сети."); return; } find(0); }
            void find(int n) { Map<String, String> m = cards(); for (Map.Entry<String, String> e : m.entrySet()) if (!e.getValue().equals(was.get(e.getKey()))) { s.ip = e.getValue(); ok.accept(s); return; } if (n < 25) { h.postDelayed(() -> find(n + 1), 200); return; } s.close(); bad.accept("Сеть включилась, но адрес не появился. Попробуй ещё раз."); }
            @Override public void onStopped() { s.r = null; lost.run(); }
            @Override public void onFailed(int e) { bad.accept(e == ERROR_INCOMPATIBLE_MODE ? "Сначала выключи обычную точку доступа телефона." : e == ERROR_TETHERING_DISALLOWED ? "На этом телефоне точка доступа запрещена." : "Телефон не смог включить свою сеть. Выключи и включи Wi‑Fi и попробуй ещё раз."); }
        }, h); } catch (RuntimeException e) { bad.accept("Телефон не дал включить свою сеть. Проверь, что Wi‑Fi включён."); }
    }

    /** Разбирает код сети «WIFI:…». Возвращает {имя, пароль} или null. */
    static String[] parse(String s) { if (!s.startsWith("WIFI:")) return null; String n = null, p = null; int i = 5; while (i < s.length()) { int k = s.indexOf(':', i); if (k < 0) break; String key = s.substring(i, k); StringBuilder v = new StringBuilder(); for (i = k + 1; i < s.length() && s.charAt(i) != ';'; i++) { if (s.charAt(i) == '\\' && i + 1 < s.length()) i++; v.append(s.charAt(i)); } i++; if (key.equals("S")) n = v.toString(); if (key.equals("P")) p = v.toString(); if (i < s.length() && s.charAt(i) == ';') break; } return n == null || p == null || p.length() < 8 ? null : new String[]{n, p}; }
    /** Подключение только для «Кинь»: интернет телефона при этом не трогаем. Android сам спросит разрешение. */
    static ConnectivityManager.NetworkCallback join(Context c, Handler h, String name, String pass, BiConsumer<Network, String> ok, Consumer<String> bad) {
        NetworkRequest q = new NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET).setNetworkSpecifier(new WifiNetworkSpecifier.Builder().setSsid(name).setWpa2Passphrase(pass).build()).build();
        ConnectivityManager.NetworkCallback b = new ConnectivityManager.NetworkCallback() { boolean said; @Override public void onLinkPropertiesChanged(Network n, LinkProperties l) { if (said) return; String ip = host(l); if (ip != null) { said = true; ok.accept(n, ip); } } @Override public void onUnavailable() { bad.accept("Не получилось подключиться к сети друга. Подойди ближе и отсканируй код ещё раз."); } };
        cm(c).requestNetwork(q, b, h, 60_000); return b;
    }
    /** Адрес телефона, который раздаёт сеть. */
    private static String host(LinkProperties l) { if (Build.VERSION.SDK_INT >= 30 && l.getDhcpServerAddress() != null) return l.getDhcpServerAddress().getHostAddress(); for (RouteInfo r : l.getRoutes()) if (r.getGateway() instanceof Inet4Address && !r.getGateway().isAnyLocalAddress()) return r.getGateway().getHostAddress(); for (InetAddress d : l.getDnsServers()) if (d instanceof Inet4Address && Server.home(d)) return d.getHostAddress(); return null; }
}
