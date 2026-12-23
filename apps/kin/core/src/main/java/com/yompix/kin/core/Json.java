package com.yompix.kin.core;

import java.util.*;

/** Разбор нашего же списка файлов; на чужом мусоре бросает исключение. */
final class Json {
    private final String s; private int i; Json(String s) { this.s = s; }
    Object value() {
        char c = skip(); if (c == '"') return str();
        if (c == '{') { Map<String, Object> m = new HashMap<>(); i++; if (skip() == '}') { i++; return m; } while (true) { skip(); String k = str(); need(':'); m.put(k, value()); if (skip() == ',') { i++; continue; } need('}'); return m; } }
        if (c == '[') { List<Object> l = new ArrayList<>(); i++; if (skip() == ']') { i++; return l; } while (true) { l.add(value()); if (skip() == ',') { i++; continue; } need(']'); return l; } }
        int a = i; while (i < s.length() && "-0123456789".indexOf(s.charAt(i)) >= 0) i++; return Long.parseLong(s.substring(a, i));
    }
    private char skip() { while (s.charAt(i) <= ' ') i++; return s.charAt(i); } private void need(char c) { if (skip() != c) throw new IllegalArgumentException(); i++; }
    private String str() { if (s.charAt(i++) != '"') throw new IllegalArgumentException(); StringBuilder b = new StringBuilder(); for (char c; (c = s.charAt(i++)) != '"'; ) if (c != '\\') b.append(c); else { c = s.charAt(i++); if (c == 'u') { b.append((char) Integer.parseInt(s.substring(i, i + 4), 16)); i += 4; } else b.append(c == 'n' ? '\n' : c == 't' ? '\t' : c); } return b.toString(); }
}
