package com.yompix.ps4pad;

import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.Context;
import android.os.*;
import java.util.*;

/** Клавиатура и мышь по Bluetooth LE (HID over GATT). Своё объявление с отдельным адресом, поэтому класс «телефон» приставке не виден. */
@SuppressWarnings({"MissingPermission", "deprecation"})
final class Ble {
    interface Host { void on(BluetoothDevice d); void off(BluetoothDevice d); void fail(String s); void ready(); }
    private final Context cx; private final BluetoothManager bm; private final Host h; private final byte[] map; private final int[] ids; private final String known; private BluetoothGattServer srv; private BluetoothLeAdvertiser adv; private final ArrayDeque<BluetoothGattService> todo = new ArrayDeque<>();
    private final Map<Integer, BluetoothGattCharacteristic> in = new HashMap<>(); private final Set<UUID> told = Collections.synchronizedSet(new HashSet<>()); private volatile BluetoothDevice host; private volatile long busy; private boolean noName;
    private static UUID u(int x) { return UUID.fromString(String.format("%08x-0000-1000-8000-00805f9b34fb", x)); }
    private static final UUID HID = u(0x1812), REPORT = u(0x2A4D), CCCD = u(0x2902), REF = u(0x2908);
    private static final int RE = BluetoothGattCharacteristic.PERMISSION_READ_ENCRYPTED, WE = BluetoothGattCharacteristic.PERMISSION_WRITE_ENCRYPTED, READ = BluetoothGattCharacteristic.PROPERTY_READ, NOTIFY = BluetoothGattCharacteristic.PROPERTY_NOTIFY, WNR = BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE;

    /** known — адрес приставки с прошлого раза: она не обязана подписываться заново. */
    Ble(Context c, boolean pad, String known, Host h) { cx = c; this.h = h; this.known = known; bm = c.getSystemService(BluetoothManager.class); map = pad ? Hid.GAMEPAD : Hid.COMBO; ids = pad ? new int[]{Hid.PAD} : new int[]{Hid.KEYS, Hid.MOUSE}; }

    boolean start() {
        srv = bm.openGattServer(cx, call); if (srv == null) return false;
        BluetoothGattService info = new BluetoothGattService(u(0x180A), 0), bat = new BluetoothGattService(u(0x180F), 0), hid = new BluetoothGattService(HID, 0);
        info.addCharacteristic(ch(0x2A29, READ, 1, "YOMPIX".getBytes())); info.addCharacteristic(ch(0x2A50, READ, 1, new byte[]{2, 0x34, 0x12, 1, 0, 0, 1}));
        BluetoothGattCharacteristic b = ch(0x2A19, READ | NOTIFY, 1, new byte[]{100}); b.addDescriptor(new BluetoothGattDescriptor(CCCD, 17)); bat.addCharacteristic(b);
        hid.addCharacteristic(ch(0x2A4A, READ, RE, new byte[]{0x11, 1, 0, 3})); hid.addCharacteristic(ch(0x2A4B, READ, RE, map)); hid.addCharacteristic(ch(0x2A4C, WNR, WE, new byte[1])); hid.addCharacteristic(ch(0x2A4E, READ | WNR, RE | WE, new byte[]{1}));
        for (int id : ids) { BluetoothGattCharacteristic r = ch(0x2A4D, READ | NOTIFY, RE, new byte[id == Hid.MOUSE ? 4 : 8]); r.addDescriptor(new BluetoothGattDescriptor(CCCD, RE | WE)); BluetoothGattDescriptor d = new BluetoothGattDescriptor(REF, RE); d.setValue(new byte[]{(byte) id, 1}); r.addDescriptor(d); hid.addCharacteristic(r); in.put(id, r); }
        todo.add(info); todo.add(bat); todo.add(hid); return srv.addService(todo.poll());
    }
    private static BluetoothGattCharacteristic ch(int id, int prop, int perm, byte[] v) { BluetoothGattCharacteristic c = new BluetoothGattCharacteristic(u(id), prop, perm); c.setValue(v); return c; }

    private void advertise() {
        adv = bm.getAdapter().getBluetoothLeAdvertiser(); if (adv == null) { h.fail("телефон не умеет объявлять себя по Bluetooth LE"); return; }
        adv.startAdvertising(new AdvertiseSettings.Builder().setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY).setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH).setConnectable(true).setTimeout(0).build(), new AdvertiseData.Builder().addServiceUuid(new ParcelUuid(HID)).build(), new AdvertiseData.Builder().setIncludeDeviceName(!noName).build(), ad);
    }
    private final AdvertiseCallback ad = new AdvertiseCallback() {
        @Override public void onStartSuccess(AdvertiseSettings s) { Link.log("BLE: телефон объявлен клавиатурой" + (noName ? " без имени" : "")); h.ready(); }
        @Override public void onStartFailure(int e) { if (e == ADVERTISE_FAILED_DATA_TOO_LARGE && !noName) { noName = true; advertise(); return; } if (e != ADVERTISE_FAILED_ALREADY_STARTED) h.fail("объявление не запустилось, код " + e); }
    };
    void stop() { try { if (adv != null) adv.stopAdvertising(ad); if (srv != null) { srv.clearServices(); srv.close(); } } catch (RuntimeException e) { Link.log("BLE: " + e.getClass().getSimpleName()); } srv = null; host = null; }

    /** false — занято или нет связи: вызывающий повторит. */
    boolean send(int id, byte[] r) {
        BluetoothDevice d = host; BluetoothGattServer s = srv; BluetoothGattCharacteristic c = in.get(id); long now = SystemClock.elapsedRealtime(); if (d == null || s == null || c == null || now < busy) return false;
        busy = now + 200; boolean ok; synchronized (c) { c.setValue(r); ok = s.notifyCharacteristicChanged(d, c, false); } if (!ok) busy = 0; return ok;
    }
    private void host(BluetoothDevice d) { if (!d.equals(host)) { host = d; busy = 0; h.on(d); } }

    private final BluetoothGattServerCallback call = new BluetoothGattServerCallback() {
        @Override public void onServiceAdded(int st, BluetoothGattService s) { if (st != 0) { h.fail("служба не добавилась, код " + st); return; } BluetoothGattService n = todo.poll(); if (n != null) srv.addService(n); else advertise(); }
        /** Сюда приходят и часы, и наушники: приставкой считаем того, кто спросил клавиатуру. */
        @Override public void onConnectionStateChange(BluetoothDevice d, int st, int s) {
            if (s == BluetoothProfile.STATE_CONNECTED) { told.clear(); Link.log("BLE: кто-то подключился" + (d.getBondState() == BluetoothDevice.BOND_BONDED ? ", пара уже есть" : "")); if (d.getAddress().equals(known) && d.getBondState() == BluetoothDevice.BOND_BONDED) host(d); }
            else if (s == BluetoothProfile.STATE_DISCONNECTED) { Link.log("BLE: отключился, код " + st); if (d.equals(host)) { host = null; h.off(d); } }
        }
        private void told(UUID id, String s) { if (told.add(id)) Link.log("BLE: " + s); }
        private void reply(BluetoothDevice d, int req, int off, byte[] v) { boolean bad = v == null || off > v.length; srv.sendResponse(d, req, bad ? BluetoothGatt.GATT_INVALID_OFFSET : 0, off, bad ? null : Arrays.copyOfRange(v, off, v.length)); }
        @Override public void onCharacteristicReadRequest(BluetoothDevice d, int req, int off, BluetoothGattCharacteristic c) { if (c.getUuid().equals(u(0x2A4B))) told(c.getUuid(), "прочитано описание клавиатуры"); else if (c.getUuid().equals(u(0x2A4A))) told(c.getUuid(), "спрошены сведения о клавиатуре"); byte[] v; synchronized (c) { v = c.getValue(); } reply(d, req, off, v); }
        @Override public void onDescriptorReadRequest(BluetoothDevice d, int req, int off, BluetoothGattDescriptor x) { byte[] v = x.getValue(); reply(d, req, off, v == null ? new byte[2] : v); }
        @Override public void onCharacteristicWriteRequest(BluetoothDevice d, int req, BluetoothGattCharacteristic c, boolean prep, boolean need, int off, byte[] v) { if (c.getUuid().equals(u(0x2A4E)) && v != null && v.length == 1) { Link.log("BLE: протокол " + v[0]); c.setValue(v); } if (need) srv.sendResponse(d, req, 0, off, v); }
        @Override public void onDescriptorWriteRequest(BluetoothDevice d, int req, BluetoothGattDescriptor x, boolean prep, boolean need, int off, byte[] v) {
            x.setValue(v); if (need) srv.sendResponse(d, req, 0, off, v); if (x.getUuid().equals(CCCD) && x.getCharacteristic().getUuid().equals(REPORT) && v != null && v.length > 0 && (v[0] & 1) == 1) { told(REPORT, "нажатия включены"); host(d); } }
        @Override public void onNotificationSent(BluetoothDevice d, int st) { busy = 0; }
    };
}
