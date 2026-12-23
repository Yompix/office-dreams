package com.yompix.echo.core;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;

/** Запись и чтение байтов, хеши, случайные числа. */
public final class Bin {
    static final SecureRandom RND = new SecureRandom();
    private Bin() {}

    public static byte[] random(int n) { byte[] b = new byte[n]; RND.nextBytes(b); return b; }
    public static String hex(byte[] b) { StringBuilder s = new StringBuilder(b.length * 2); for (byte x : b) s.append(Character.forDigit(x >> 4 & 15, 16)).append(Character.forDigit(x & 15, 16)); return s.toString(); }
    public static byte[] unhex(String s) { byte[] b = new byte[s.length() / 2]; for (int i = 0; i < b.length; i++) b[i] = (byte) Integer.parseInt(s.substring(i * 2, i * 2 + 2), 16); return b; }
    static byte[] sha(byte[]... p) { try { MessageDigest d = MessageDigest.getInstance("SHA-256"); for (byte[] x : p) d.update(x); return d.digest(); } catch (GeneralSecurityException e) { throw new IllegalStateException(e); } }
    static byte[] hmac(byte[] key, byte[] data) { try { javax.crypto.Mac m = javax.crypto.Mac.getInstance("HmacSHA256"); m.init(new javax.crypto.spec.SecretKeySpec(key, "HmacSHA256")); return m.doFinal(data); } catch (GeneralSecurityException e) { throw new IllegalStateException(e); } }
    static byte[] utf(String s) { return s.getBytes(StandardCharsets.UTF_8); }

    /** Дополняет до ровного размера, чтобы по длине нельзя было угадать сообщение. */
    static byte[] pad(byte[] b) { int step = b.length < 4096 ? 256 : 4096, n = (b.length + 1 + step - 1) / step * step; byte[] r = Arrays.copyOf(b, n); r[b.length] = (byte) 0x80; return r; }
    static byte[] unpad(byte[] b) throws IOException { int i = b.length - 1; while (i >= 0 && b[i] == 0) i--; if (i < 0 || b[i] != (byte) 0x80) throw new IOException("pad"); return Arrays.copyOf(b, i); }

    static final class W {
        private final ByteArrayOutputStream o = new ByteArrayOutputStream(); private final DataOutputStream d = new DataOutputStream(o);
        interface Io { void run() throws IOException; }
        private W io(Io r) { try { r.run(); } catch (IOException e) { throw new UncheckedIOException(e); } return this; }
        W u8(int v) { return io(() -> d.writeByte(v)); }
        W i32(int v) { return io(() -> d.writeInt(v)); }
        W i64(long v) { return io(() -> d.writeLong(v)); }
        W raw(byte[] b) { return io(() -> d.write(b)); }
        W bytes(byte[] b) { return i32(b.length).raw(b); }
        W str(String s) { return bytes(utf(s)); }
        byte[] done() { return o.toByteArray(); }
    }
    static final class R {
        private final DataInputStream d; private final int size;
        R(byte[] b) { d = new DataInputStream(new ByteArrayInputStream(b)); size = b.length; }
        int u8() throws IOException { return d.readUnsignedByte(); }
        int i32() throws IOException { return d.readInt(); }
        long i64() throws IOException { return d.readLong(); }
        byte[] raw(int n) throws IOException { if (n < 0 || n > d.available()) throw new IOException("size"); byte[] b = new byte[n]; d.readFully(b); return b; }
        byte[] bytes() throws IOException { return raw(i32()); }
        String str() throws IOException { return new String(bytes(), StandardCharsets.UTF_8); }
        byte[] rest() throws IOException { return raw(d.available()); }
        int count(int max) throws IOException { int n = i32(); if (n < 0 || n > max) throw new IOException("count"); return n; }
    }
}
