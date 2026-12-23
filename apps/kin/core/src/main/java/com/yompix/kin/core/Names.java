package com.yompix.kin.core;

import java.util.*;

/** Имена файлов: чужим именам не верим. */
public final class Names {
    /** Убирает «..», начальный «/», управляющие и запрещённые знаки; длину одного имени держит в 200 байтах. */
    public static String clean(String s) {
        StringBuilder r = new StringBuilder(); int parts = 0;
        for (String p : (s == null ? "" : s).replace('\\', '/').split("/")) {
            StringBuilder q = new StringBuilder(); p.codePoints().forEach(c -> { if (c < 32 || c == 127 || "\"*:<>?|".indexOf(c) >= 0 || c >= 0x202A && c <= 0x202E || c >= 0x2066 && c <= 0x2069 || c >= 0xD800 && c <= 0xDFFF) q.append('_'); else q.appendCodePoint(c); });
            String n = q.toString().trim(); while (n.startsWith(".")) n = n.substring(1); while (n.endsWith(".") || n.endsWith(" ")) n = n.substring(0, n.length() - 1); if (n.isEmpty()) continue;
            if (++parts > 12) break; if (r.length() > 0) r.append('/'); r.append(cut(n));
        }
        return r.length() == 0 ? "file" : r.toString();
    }
    private static String cut(String n) {
        if (len(n) <= 200) return n; int d = n.lastIndexOf('.'); String e = d > 0 && len(n.substring(d)) <= 20 ? n.substring(d) : ""; String b = n.substring(0, n.length() - e.length());
        while (len(b) + len(e) > 200) b = b.substring(0, b.offsetByCodePoints(b.length(), -1)); return b + e;
    }
    private static int len(String s) { return s.getBytes(java.nio.charset.StandardCharsets.UTF_8).length; }
    /** «фото.jpg» уже есть → «фото (2).jpg». */
    public static String free(String p, java.util.function.Predicate<String> taken) {
        if (!taken.test(p)) return p; int s = p.lastIndexOf('/') + 1, d = p.lastIndexOf('.'); if (d <= s) d = p.length();
        for (int i = 2; ; i++) { String t = p.substring(0, d) + " (" + i + ")" + p.substring(d); if (!taken.test(t)) return t; }
    }
    public static String last(String p) { return p.substring(p.lastIndexOf('/') + 1); }
    public static String dir(String p) { int i = p.lastIndexOf('/'); return i < 0 ? "" : p.substring(0, i); }
    public static String size(long n) { if (n < 1024) return n + " Б"; double v = n; int i = 0; String[] u = {"КБ", "МБ", "ГБ", "ТБ"}; v /= 1024; while (v >= 1000 && i < 3) { v /= 1024; i++; } return String.format(Locale.ROOT, v < 10 && i > 0 ? "%.1f %s" : "%.0f %s", v, u[i]).replace('.', ','); }
}
