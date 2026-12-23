package com.yompix.ps4pad;
import java.util.*;
/** Разбирает описания HID и сверяет размер отчётов с тем, что реально отправляем. */
public class HidTest {
    static Map<Integer, Integer> bits(byte[] d) {
        Map<Integer, Integer> m = new TreeMap<>(); int id = 0, size = 0, count = 0, depth = 0;
        for (int i = 0; i < d.length; ) { int h = d[i++] & 255, n = h & 3; if (n == 3) n = 4; int v = 0; for (int k = 0; k < n; k++) v |= (d[i++] & 255) << 8 * k;
            switch (h & 0xFC) { case 0x84: id = v; break; case 0x74: size = v; break; case 0x94: count = v; break; case 0xA0: depth++; break; case 0xC0: depth--; break;
                case 0x80: m.merge(id, size * count, Integer::sum); } }
        ok(depth == 0, "коллекции закрыты"); return m; }
    static int n = 0; static void ok(boolean b, String s) { if (!b) throw new AssertionError(s); n++; }
    static String hex(byte[] b) { StringBuilder s = new StringBuilder(); for (byte x : b) s.append(String.format("%02x", x)); return s.toString(); }
    public static void main(String[] a) {
        ok(bits(Hid.COMBO).equals(Map.of(1, 64, 2, 32)), "размеры клавиатуры и мыши " + bits(Hid.COMBO));
        ok(bits(Hid.GAMEPAD).equals(Map.of(3, 72)), "размер геймпада " + bits(Hid.GAMEPAD));
        ok(Hid.keys(0, 0, 0, Hid.MENU, true).length == 8 && Hid.mouse(0, Hid.GAME, 0, 0).length == 4 && Hid.pad(0, 0, 0, 0, 0, 0, 0).length == 9, "длины");
        ok(hex(Hid.keys(1 << Hid.CROSS, 0, 0, Hid.MENU, true)).equals("0000280000000000"), "крест в меню = Enter");
        ok(hex(Hid.keys(1 << Hid.CIRCLE, 0, 0, Hid.MENU, true)).equals("0000290000000000"), "круг в меню = Esc");
        ok(hex(Hid.keys(0, 1, -1, Hid.GAME, false)).equals("00001a0700000000"), "стик вверх-вправо = W+D");
        ok(hex(Hid.keys(1 << Hid.CIRCLE | 1 << Hid.L3, 0, 0, Hid.GAME, false)).equals("0300000000000000"), "Ctrl+Shift — модификаторы");
        ok(Hid.keys((1 << Hid.COUNT) - 1, 1, 1, Hid.GAME, false).length == 8, "все кнопки сразу — без переполнения");
        ok(hex(Hid.mouse(1 << Hid.R2, Hid.GAME, 500, -500)).equals("017f8100"), "мышь ограничена");
        ok(hex(Hid.pad(0, 0, 0, 0, 0, 0, 0)).equals("808080800800000000"), "покой геймпада");
        int[][] h = {{Hid.UP, 0}, {Hid.RIGHT, 2}, {Hid.DOWN, 4}, {Hid.LEFT, 6}}; for (int[] x : h) ok(Hid.pad(1 << x[0], 0, 0, 0, 0, 0, 0)[4] == x[1], "крестовина " + x[1]);
        ok(Hid.pad(1 << Hid.UP | 1 << Hid.RIGHT, 0, 0, 0, 0, 0, 0)[4] == 1 && Hid.pad(1 << Hid.DOWN | 1 << Hid.LEFT, 0, 0, 0, 0, 0, 0)[4] == 5, "диагонали");
        ok(hex(Hid.pad(0, -1, 1, 0, 0, 0, 0)).startsWith("01ff"), "края стика " + hex(Hid.pad(0, -1, 1, 0, 0, 0, 0)));
        ok(Hid.pad(1 << Hid.R2, 0, 0, 0, 0, 0, .5f)[8] == (byte) 128, "курок наполовину");
        ok(hex(Hid.pad(0, 9, -9, 0, 0, 0, 0)).startsWith("ff01"), "стик с гироскопом не переполняется");
        ok(Hid.MENU.length == Hid.COUNT && Hid.GAME.length == Hid.COUNT && Hid.CODES.length == Hid.NAMES.length, "таблицы");
        for (int[] mp : new int[][]{Hid.MENU, Hid.GAME}) for (int k : mp) ok(!Hid.nameOf(k).equals("?"), "у кода есть имя " + k);
        System.out.println("HidTest: " + n + " проверок прошли"); }
}
