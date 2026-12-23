package com.yompix.kin;

import android.content.*;
import android.database.Cursor;
import android.media.MediaScannerConnection;
import android.net.Uri;
import android.os.*;
import android.provider.*;
import android.webkit.MimeTypeMap;
import com.yompix.kin.core.*;
import java.io.*;
import java.nio.ByteBuffer;
import java.nio.channels.FileChannel;
import java.util.*;

/** Файлы Android: что выбрали отдать и куда сложить принятое («Загрузки/Кинь»). */
final class Media implements Store {
    static final String DIR = "Кинь"; private final Context c; Media(Context c) { this.c = c; }
    static String mime(String name) { int d = name.lastIndexOf('.'); String m = d < 0 ? null : MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substring(d + 1).toLowerCase(Locale.ROOT)); return m == null ? "application/octet-stream" : m; }

    @Override public Out make(String path, String m, long size) throws IOException {
        long free = new StatFs(Environment.getExternalStorageDirectory().getPath()).getAvailableBytes(); if (free < size + (64L << 20)) throw new IOException("На телефоне мало места: нужно " + Names.size(size) + ", свободно " + Names.size(free) + ".");
        String name = Names.last(path), dir = DIR + (Names.dir(path).isEmpty() ? "" : "/" + Names.dir(path));
        if (Build.VERSION.SDK_INT >= 29) {
            ContentResolver r = c.getContentResolver(); ContentValues v = new ContentValues(); v.put(MediaStore.MediaColumns.DISPLAY_NAME, name); v.put(MediaStore.MediaColumns.MIME_TYPE, mime(name)); v.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/" + dir); v.put(MediaStore.MediaColumns.IS_PENDING, 1); Uri u = r.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v); if (u == null) throw new IOException("Не получилось создать файл «" + name + "».");
            ParcelFileDescriptor p = r.openFileDescriptor(u, "rw"); if (p == null) throw new IOException("Не получилось создать файл «" + name + "»."); FileOutputStream o = new FileOutputStream(p.getFileDescriptor());
            return new F(o.getChannel(), () -> { p.close(); ContentValues w = new ContentValues(); w.put(MediaStore.MediaColumns.IS_PENDING, 0); r.update(u, w, null, null); App.me.last = u; }, () -> { try { p.close(); } catch (IOException e) { /* закрыт */ } r.delete(u, null, null); });
        }
        File d = new File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), dir); d.mkdirs(); File f; synchronized (Media.class) { f = new File(d, Names.free(name, x -> new File(d, x).exists())); if (!f.createNewFile()) throw new IOException("Не получилось создать файл «" + name + "»."); }
        FileOutputStream o = new FileOutputStream(f, true); FileChannel h = new RandomAccessFile(f, "rw").getChannel(); o.close(); return new F(h, () -> { h.close(); MediaScannerConnection.scanFile(c, new String[]{f.getPath()}, null, null); }, () -> { try { h.close(); } catch (IOException e) { /* закрыт */ } f.delete(); });
    }
    private interface Job { void run() throws IOException; }
    private static final class F implements Out { final FileChannel h; final Job done; final Runnable drop; F(FileChannel h, Job d, Runnable x) { this.h = h; done = d; drop = x; } @Override public void write(long at, byte[] b, int o, int n) throws IOException { ByteBuffer x = ByteBuffer.wrap(b, o, n); while (x.hasRemaining()) at += h.write(x, at); } @Override public void done() throws IOException { done.run(); } @Override public void drop() { try { drop.run(); } catch (RuntimeException e) { /* уже удалён */ } } }

    // ---- что отдаём ----
    static Item text(String s) { byte[] b = s.getBytes(java.nio.charset.StandardCharsets.UTF_8); return new Item() { public String path() { return "Текст.txt"; } public long size() { return b.length; } public String mime() { return "text/plain; charset=utf-8"; } public InputStream open(long o) { return new ByteArrayInputStream(b, (int) o, b.length - (int) o); } }; }
    /** Возвращает null, если файл не открывается. */
    Item item(Uri u, String dir) {
        String name = null; long size = -1; try (Cursor q = c.getContentResolver().query(u, new String[]{OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE}, null, null, null)) { if (q != null && q.moveToFirst()) { name = q.getString(0); if (!q.isNull(1)) size = q.getLong(1); } } catch (RuntimeException e) { /* поставщик без имени */ }
        if (name == null || name.isEmpty()) { name = u.getLastPathSegment() == null ? "Файл" : Names.last(u.getLastPathSegment()); }
        String type = null; try { type = c.getContentResolver().getType(u); } catch (RuntimeException e) { /* без типа */ } if (type == null || !type.matches("[\\w.+-]+/[\\w.+-]+")) type = mime(name); if (name.indexOf('.') < 0) { String e = MimeTypeMap.getSingleton().getExtensionFromMimeType(type); if (e != null) name += "." + e; }
        String path = dir + name, m = type;
        try (ParcelFileDescriptor p = c.getContentResolver().openFileDescriptor(u, "r")) { if (p == null) return null; long s = p.getStatSize(); if (s >= 0) return uri(u, path, m, s); } catch (IOException | RuntimeException e) { if (size < 0) { try (InputStream i = c.getContentResolver().openInputStream(u)) { if (i == null) return null; } catch (IOException | RuntimeException x) { return null; } } }
        // облачные файлы: длина неизвестна или место в файле не выбрать — сначала целиком к себе
        try { File d = new File(c.getCacheDir(), "out"); d.mkdirs(); File f = File.createTempFile("f", null, d); try (InputStream i = c.getContentResolver().openInputStream(u); OutputStream o = new FileOutputStream(f)) { byte[] b = new byte[65536]; for (int n; (n = i.read(b)) > 0; ) o.write(b, 0, n); } return new Item() { public String path() { return path; } public long size() { return f.length(); } public String mime() { return m; } public InputStream open(long at) throws IOException { FileInputStream i = new FileInputStream(f); i.getChannel().position(at); return i; } }; } catch (IOException | RuntimeException e) { return null; }
    }
    private Item uri(Uri u, String path, String m, long size) { return new Item() { public String path() { return path; } public long size() { return size; } public String mime() { return m; } public InputStream open(long at) throws IOException { ParcelFileDescriptor p = c.getContentResolver().openFileDescriptor(u, "r"); if (p == null) throw new FileNotFoundException(); FileInputStream i = new ParcelFileDescriptor.AutoCloseInputStream(p); try { i.getChannel().position(at); } catch (IOException e) { long left = at; while (left > 0) { long n = i.skip(left); if (n <= 0) { i.close(); throw e; } left -= n; } } return i; } }; }
    void folder(Uri tree, java.util.function.Consumer<Item> to) { walk(tree, DocumentsContract.getTreeDocumentId(tree), "", 0, new int[1], to); }
    private void walk(Uri tree, String id, String dir, int deep, int[] n, java.util.function.Consumer<Item> to) {
        if (deep > 10) return; ContentResolver r = c.getContentResolver(); if (deep == 0) { Uri d = DocumentsContract.buildDocumentUriUsingTree(tree, id); try (Cursor q = r.query(d, new String[]{DocumentsContract.Document.COLUMN_DISPLAY_NAME}, null, null, null)) { if (q != null && q.moveToFirst()) dir = q.getString(0) + "/"; } catch (RuntimeException e) { /* без имени */ } }
        List<String[]> l = new ArrayList<>(); try (Cursor q = r.query(DocumentsContract.buildChildDocumentsUriUsingTree(tree, id), new String[]{DocumentsContract.Document.COLUMN_DOCUMENT_ID, DocumentsContract.Document.COLUMN_DISPLAY_NAME, DocumentsContract.Document.COLUMN_MIME_TYPE}, null, null, null)) { while (q != null && q.moveToNext()) l.add(new String[]{q.getString(0), q.getString(1), q.getString(2)}); } catch (RuntimeException e) { return; }
        for (String[] f : l) { if (n[0] >= 5000) return; if (DocumentsContract.Document.MIME_TYPE_DIR.equals(f[2])) walk(tree, f[0], dir + f[1] + "/", deep + 1, n, to); else { Item i = item(DocumentsContract.buildDocumentUriUsingTree(tree, f[0]), dir); if (i != null) { n[0]++; to.accept(i); } } }
    }
    void clear() { File[] l = new File(c.getCacheDir(), "out").listFiles(); if (l != null) for (File f : l) f.delete(); }
}
