package com.yompix.echo.core;

import java.util.*;

/** Хранилище «таблица → ключ → байты». В приложении — SQLCipher, в проверках — память. */
public interface Store {
    byte[] get(String table, String key);
    void put(String table, String key, byte[] value);
    void del(String table, String key);
    void drop(String table);
    /** Ключи по возрастанию. */
    List<String> keys(String table);
    /** Последние limit записей с ключом меньше before (null — с конца), по возрастанию. */
    List<byte[]> page(String table, String before, int limit);
    void atomic(Runnable r);

    final class Memory implements Store {
        private final Map<String, TreeMap<String, byte[]>> m = new HashMap<>();
        private TreeMap<String, byte[]> t(String n) { return m.computeIfAbsent(n, k -> new TreeMap<>()); }
        public byte[] get(String a, String k) { return t(a).get(k); }
        public void put(String a, String k, byte[] v) { t(a).put(k, v.clone()); }
        public void del(String a, String k) { t(a).remove(k); }
        public void drop(String a) { m.remove(a); }
        public List<String> keys(String a) { return new ArrayList<>(t(a).keySet()); }
        public List<byte[]> page(String a, String b, int n) {
            NavigableMap<String, byte[]> x = b == null ? t(a) : t(a).headMap(b, false); LinkedList<byte[]> r = new LinkedList<>();
            for (byte[] v : x.descendingMap().values()) { if (r.size() == n) break; r.addFirst(v); } return r;
        }
        public void atomic(Runnable r) { r.run(); }
    }
}
