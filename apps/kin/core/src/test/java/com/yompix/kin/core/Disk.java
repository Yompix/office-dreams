package com.yompix.kin.core;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.nio.file.*;

/** Папка на диске вместо «Загрузок» телефона. */
class Disk implements Store {
    final Path dir; Disk(Path d) { dir = d; }
    @Override public Out make(String path, String mime, long size) throws IOException { if (path.startsWith("полно")) throw new IOException("Мало места"); Path p; synchronized (this) { p = dir.resolve(Names.free(path, x -> Files.exists(dir.resolve(x)))); Files.createDirectories(p.getParent()); Files.createFile(p); } FileChannel c = FileChannel.open(p, StandardOpenOption.WRITE);
        return new Out() { public void write(long pos, byte[] b, int o, int l) throws IOException { ByteBuffer x = ByteBuffer.wrap(b, o, l); while (x.hasRemaining()) pos += c.write(x, pos); } public void done() throws IOException { c.close(); } public void drop() { try { c.close(); Files.deleteIfExists(p); } catch (IOException e) { throw new UncheckedIOException(e); } } }; }
    static Item file(Path p, String name) throws IOException { long s = Files.size(p); return new Item() { public String path() { return name; } public long size() { return s; } public String mime() { return "application/octet-stream"; } public InputStream open(long o) throws IOException { FileInputStream i = new FileInputStream(p.toFile()); i.getChannel().position(o); return i; } }; }
    /** Сервер для проверки руками и браузером: ПАПКА_ОТДАТЬ ПАПКА_ПРИНЯТЬ */
    public static void main(String[] a) throws Exception { Server s = new Server(new Disk(Paths.get(a[1])), new Server.Watch() { public void changed() { } public void got(String p, long n) { System.out.println("GOT " + p + " " + n); } }, "Телефон Макса", Server.newKey()); try (var l = Files.list(Paths.get(a[0]))) { for (Path p : (Iterable<Path>) l.sorted()::iterator) s.add(file(p, p.getFileName().toString())); } System.out.println("URL http://127.0.0.1:" + s.port() + "/" + s.key + "/ CODE " + s.code()); Thread.sleep(Long.MAX_VALUE); }
}
