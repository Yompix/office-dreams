package com.yompix.ps4pad;

/** Описания устройств и упаковка отчётов HID. Без Android-классов — проверяется обычным java (test/HidTest.java). */
final class Hid {
    static final int KEYS = 1, MOUSE = 2, PAD = 3;
    // кнопки экрана (бит = номер)
    static final int CROSS = 0, CIRCLE = 1, SQUARE = 2, TRIANGLE = 3, L1 = 4, R1 = 5, L2 = 6, R2 = 7, SHARE = 8, OPTIONS = 9, L3 = 10, R3 = 11,
            PS = 12, TOUCH = 13, UP = 14, RIGHT = 15, DOWN = 16, LEFT = 17, COUNT = 18;

    /** Клавиатура (отчёт 1) + мышь (отчёт 2). */
    static final byte[] COMBO = b(
        0x05,0x01, 0x09,0x06, 0xA1,0x01, 0x85,KEYS,
        0x05,0x07, 0x19,0xE0, 0x29,0xE7, 0x15,0x00, 0x25,0x01, 0x75,0x01, 0x95,0x08, 0x81,0x02,
        0x75,0x08, 0x95,0x01, 0x81,0x01,
        0x05,0x08, 0x19,0x01, 0x29,0x05, 0x75,0x01, 0x95,0x05, 0x91,0x02, 0x75,0x03, 0x95,0x01, 0x91,0x01,
        0x05,0x07, 0x19,0x00, 0x29,0x65, 0x15,0x00, 0x25,0x65, 0x75,0x08, 0x95,0x06, 0x81,0x00, 0xC0,
        0x05,0x01, 0x09,0x02, 0xA1,0x01, 0x85,MOUSE, 0x09,0x01, 0xA1,0x00,
        0x05,0x09, 0x19,0x01, 0x29,0x03, 0x15,0x00, 0x25,0x01, 0x75,0x01, 0x95,0x03, 0x81,0x02, 0x75,0x05, 0x95,0x01, 0x81,0x01,
        0x05,0x01, 0x09,0x30, 0x09,0x31, 0x09,0x38, 0x15,0x81, 0x25,0x7F, 0x75,0x08, 0x95,0x03, 0x81,0x06, 0xC0, 0xC0);

    /** Обычный Bluetooth-геймпад (отчёт 3): стики, крестовина, 14 кнопок, курки. */
    static final byte[] GAMEPAD = b(
        0x05,0x01, 0x09,0x05, 0xA1,0x01, 0x85,PAD,
        0x09,0x30, 0x09,0x31, 0x09,0x32, 0x09,0x35, 0x15,0x00, 0x26,0xFF,0x00, 0x75,0x08, 0x95,0x04, 0x81,0x02,
        0x09,0x39, 0x15,0x00, 0x25,0x07, 0x35,0x00, 0x46,0x3B,0x01, 0x65,0x14, 0x75,0x04, 0x95,0x01, 0x81,0x42,
        0x65,0x00, 0x45,0x00, 0x75,0x04, 0x95,0x01, 0x81,0x01,
        0x05,0x09, 0x19,0x01, 0x29,0x0E, 0x15,0x00, 0x25,0x01, 0x75,0x01, 0x95,0x0E, 0x81,0x02, 0x75,0x02, 0x95,0x01, 0x81,0x01,
        0x05,0x01, 0x09,0x33, 0x09,0x34, 0x15,0x00, 0x26,0xFF,0x00, 0x75,0x08, 0x95,0x02, 0x81,0x02, 0xC0);

    /** Код «клавиши» от 0x100 — кнопка мыши (младшие биты — её маска). */
    static final int LMB = 0x101, RMB = 0x102, MMB = 0x104;
    private static final int UPK = 82, DOWNK = 81, LEFTK = 80, RIGHTK = 79;
    // порядок — как номера кнопок выше. F1–F3, Print Screen и Win в меню PS4 — догадка, на приставке не проверено
    static final int[] MENU = {40, 41, 59, 58, 20, 8, 0, 0, 70, 60, 0, 0, 0xE3, LMB, UPK, RIGHTK, DOWNK, LEFTK};
    static final int[] GAME = {44, 0xE0, 21, 9, 20, 8, RMB, LMB, 16, 41, 0xE1, 25, 0xE3, 43, 30, 31, 32, 33};   // крестовина — 1 2 3 4
    /** Всё, что можно назначить на кнопку. */
    static final int[] CODES; static final String[] NAMES;
    static {
        java.util.List<Integer> c = new java.util.ArrayList<>(); java.util.List<String> n = new java.util.ArrayList<>();
        c.add(0); n.add("ничего"); c.add(LMB); n.add("мышь: левая"); c.add(RMB); n.add("мышь: правая"); c.add(MMB); n.add("мышь: средняя");
        int[] k = {44, 40, 41, 43, 42, 0xE1, 0xE0, 0xE2, 0xE3, 57, 70, UPK, DOWNK, LEFTK, RIGHTK}; String[] t = {"пробел", "Enter", "Esc", "Tab", "Backspace", "Shift", "Ctrl", "Alt", "Win", "Caps Lock", "Print Screen", "стрелка вверх", "стрелка вниз", "стрелка влево", "стрелка вправо"};
        for (int i = 0; i < k.length; i++) { c.add(k[i]); n.add(t[i]); }
        for (int i = 0; i < 26; i++) { c.add(4 + i); n.add("" + (char) ('A' + i)); }
        for (int i = 0; i < 10; i++) { c.add(30 + i); n.add("" + (i + 1) % 10); }
        for (int i = 0; i < 12; i++) { c.add(58 + i); n.add("F" + (i + 1)); }
        CODES = new int[c.size()]; for (int i = 0; i < CODES.length; i++) CODES[i] = c.get(i); NAMES = n.toArray(new String[0]);
    }
    static String nameOf(int code) { for (int i = 0; i < CODES.length; i++) if (CODES[i] == code) return NAMES[i]; return "?"; }

    static boolean on(int btn, int i) { return (btn >> i & 1) != 0; }

    /** Отчёт клавиатуры, 8 байт. lx, ly: -1…1, вниз — плюс. */
    static byte[] keys(int btn, float lx, float ly, int[] map, boolean arrows) {
        byte[] r = new byte[8]; int n = 2;
        int[] dir = arrows ? new int[]{UPK, RIGHTK, DOWNK, LEFTK} : new int[]{26, 7, 22, 4};
        boolean[] go = {ly < -.38f, lx > .38f, ly > .38f, lx < -.38f};
        for (int i = 0; i < 4; i++) if (go[i]) n = put(r, n, dir[i]);
        for (int i = 0; i < COUNT; i++) if (on(btn, i)) n = put(r, n, map[i]);
        return r;
    }
    private static int put(byte[] r, int n, int k) {
        if (k == 0 || k >= 0x100) return n;
        if (k >= 0xE0) { r[0] |= 1 << (k - 0xE0); return n; }
        for (int i = 2; i < n; i++) if (r[i] == k) return n;
        if (n < 8) r[n++] = (byte) k;
        return n;
    }
    static byte[] mouse(int btn, int[] map, int dx, int dy) {
        int b = 0; for (int i = 0; i < COUNT; i++) if (on(btn, i) && map[i] >= 0x100) b |= map[i] & 7;
        return new byte[]{(byte) b, (byte) clamp(dx), (byte) clamp(dy), 0};
    }
    static int clamp(int v) { return Math.max(-127, Math.min(127, v)); }

    /** Отчёт геймпада, 9 байт. */
    static byte[] pad(int btn, float lx, float ly, float rx, float ry, float l2, float r2) {
        int y = (on(btn, DOWN) ? 1 : 0) - (on(btn, UP) ? 1 : 0), x = (on(btn, RIGHT) ? 1 : 0) - (on(btn, LEFT) ? 1 : 0);
        int[] hat = {7, 0, 1, 6, 8, 2, 5, 4, 3};
        // порядок кнопок: квадрат, крест, круг, треугольник, L1, R1, L2, R2, Share, Options, L3, R3, PS, тачпад
        int[] ord = {SQUARE, CROSS, CIRCLE, TRIANGLE, L1, R1, L2, R2, SHARE, OPTIONS, L3, R3, PS, TOUCH}; int bits = 0;
        for (int i = 0; i < ord.length; i++) if (on(btn, ord[i])) bits |= 1 << i;
        return new byte[]{ax(lx), ax(ly), ax(rx), ax(ry), (byte) hat[(y + 1) * 3 + x + 1], (byte) bits, (byte) (bits >> 8), (byte) Math.round(l2 * 255), (byte) Math.round(r2 * 255)};
    }
    private static byte ax(float v) { return (byte) Math.max(0, Math.min(255, Math.round(128 + Math.max(-1, Math.min(1, v)) * 127.5f))); }
    private static byte[] b(int... v) { byte[] r = new byte[v.length]; for (int i = 0; i < v.length; i++) r[i] = (byte) v[i]; return r; }
}
