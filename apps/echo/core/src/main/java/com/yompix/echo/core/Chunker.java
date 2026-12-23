package com.yompix.echo.core;

import java.io.ByteArrayOutputStream;
import java.util.*;

/** Режет большие кадры для Bluetooth. Голос (целый кадр) может пройти между кусками. */
public final class Chunker {
    private static final int SIZE = 30_000; private ByteArrayOutputStream in = new ByteArrayOutputStream();
    public static List<byte[]> split(byte[] f) {
        List<byte[]> r = new ArrayList<>(); for (int i = 0; i == 0 || i < f.length; i += SIZE) { int n = Math.min(SIZE, f.length - i); byte[] b = new byte[n + 1]; b[0] = (byte) (f.length <= SIZE ? 0 : i + n < f.length ? 1 : 2); System.arraycopy(f, i, b, 1, n); r.add(b); } return r;
    }
    /** Готовый кадр или null, если он ещё не весь. */
    public byte[] join(byte[] b) {
        if (b.length == 0) return null; if (b[0] == 0) return Arrays.copyOfRange(b, 1, b.length);
        if (in.size() + b.length > Mesh.MAX + 100_000) { in = new ByteArrayOutputStream(); return null; }
        in.write(b, 1, b.length - 1); if (b[0] != 2) return null; byte[] f = in.toByteArray(); in = new ByteArrayOutputStream(); return f;
    }
}
