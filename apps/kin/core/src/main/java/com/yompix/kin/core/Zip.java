package com.yompix.kin.core;

import java.io.*;
import java.nio.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.function.IntConsumer;
import java.util.zip.CRC32;

/** Архив без сжатия «на лету»: длина известна заранее, поэтому браузер показывает проценты. Большие файлы — ZIP64. */
final class Zip {
    static long BIG = 0xFFFFFFFFL;   // тесты уменьшают, чтобы проверить ZIP64 на маленьких файлах
    private static byte[] name(Item f) { return f.path().getBytes(StandardCharsets.UTF_8); }
    static long length(List<Item> fs) {
        long at = 0, dir = 0;
        for (Item f : fs) { boolean b = f.size() >= BIG; int n = name(f).length; long off = at; at += 30 + n + (b ? 20 : 0) + f.size() + (b ? 24 : 16); dir += 46 + n + extra(f, off); }
        return at + dir + (wide(fs.size(), at, dir) ? 76 : 0) + 22;
    }
    private static int extra(Item f, long off) { int e = (f.size() >= BIG ? 16 : 0) + (off >= BIG ? 8 : 0); return e == 0 ? 0 : e + 4; }
    private static boolean wide(int n, long at, long dir) { return n >= 0xFFFF || at >= BIG || dir >= BIG; }
    private static ByteBuffer buf(int n) { return ByteBuffer.allocate(n).order(ByteOrder.LITTLE_ENDIAN); }

    static void write(List<Item> fs, OutputStream o, java.util.function.LongConsumer sent, IntConsumer done) throws IOException {
        long at = 0; long[] offs = new long[fs.size()], crcs = new long[fs.size()]; byte[] b = new byte[Server.BLOCK];
        for (int i = 0; i < fs.size(); i++) {
            Item f = fs.get(i); byte[] n = name(f); boolean big = f.size() >= BIG; offs[i] = at; ByteBuffer h = buf(30 + n.length + (big ? 20 : 0));
            h.putInt(0x04034b50).putShort((short) (big ? 45 : 20)).putShort((short) 0x0808).putShort((short) 0).putInt(DATE).putInt(0).putInt(big ? -1 : 0).putInt(big ? -1 : 0).putShort((short) n.length).putShort((short) (big ? 20 : 0)).put(n); if (big) h.putShort((short) 1).putShort((short) 16).putLong(0).putLong(0); o.write(h.array());
            CRC32 c = new CRC32(); long left = f.size(); try (InputStream in = left == 0 ? new ByteArrayInputStream(b, 0, 0) : f.open(0)) { while (left > 0) { int r = in.read(b, 0, (int) Math.min(b.length, left)); if (r < 0) throw new EOFException(f.path()); c.update(b, 0, r); o.write(b, 0, r); left -= r; sent.accept(r); } }
            crcs[i] = c.getValue(); ByteBuffer d = buf(big ? 24 : 16); d.putInt(0x08074b50).putInt((int) crcs[i]); if (big) d.putLong(f.size()).putLong(f.size()); else d.putInt((int) f.size()).putInt((int) f.size()); o.write(d.array()); at += h.capacity() + f.size() + d.capacity(); done.accept(i);
        }
        long dir = 0;
        for (int i = 0; i < fs.size(); i++) {
            Item f = fs.get(i); byte[] n = name(f); boolean big = f.size() >= BIG, far = offs[i] >= BIG; int e = extra(f, offs[i]); ByteBuffer h = buf(46 + n.length + e);
            h.putInt(0x02014b50).putShort((short) (3 << 8 | 45)).putShort((short) (e > 0 ? 45 : 20)).putShort((short) 0x0808).putShort((short) 0).putInt(DATE).putInt((int) crcs[i]).putInt(big ? -1 : (int) f.size()).putInt(big ? -1 : (int) f.size()).putShort((short) n.length).putShort((short) e).putShort((short) 0).putShort((short) 0).putShort((short) 0).putInt(0100644 << 16).putInt(far ? -1 : (int) offs[i]).put(n);
            if (e > 0) { h.putShort((short) 1).putShort((short) (e - 4)); if (big) h.putLong(f.size()).putLong(f.size()); if (far) h.putLong(offs[i]); } o.write(h.array()); dir += h.capacity();
        }
        int n = fs.size(); boolean w = wide(n, at, dir);
        if (w) { ByteBuffer z = buf(76); z.putInt(0x06064b50).putLong(44).putShort((short) 45).putShort((short) 45).putInt(0).putInt(0).putLong(n).putLong(n).putLong(dir).putLong(at).putInt(0x07064b50).putInt(0).putLong(at + dir).putInt(1); o.write(z.array()); }
        ByteBuffer z = buf(22); z.putInt(0x06054b50).putInt(0).putShort((short) (w ? -1 : n)).putShort((short) (w ? -1 : n)).putInt(w ? -1 : (int) dir).putInt(w ? -1 : (int) at).putShort((short) 0); o.write(z.array()); o.flush();
    }
    private static final int DATE = (2026 - 1980 << 9 | 1 << 5 | 1) << 16;
}
