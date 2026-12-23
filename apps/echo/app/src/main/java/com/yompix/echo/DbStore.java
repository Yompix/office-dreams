package com.yompix.echo;

import android.content.*;
import android.database.Cursor;
import android.security.keystore.*;
import android.util.Base64;
import com.yompix.echo.core.*;
import java.io.File;
import java.security.*;
import java.util.*;
import javax.crypto.*;
import javax.crypto.spec.GCMParameterSpec;
import net.zetetic.database.sqlcipher.SQLiteDatabase;

/** База SQLCipher. Ключ базы — случайный, сам он зашифрован ключом из защищённого чипа телефона (Android Keystore). */
final class DbStore implements Store {
    private static final String ALIAS = "echo-db"; private final SQLiteDatabase d;
    DbStore(Context c) throws Exception {
        System.loadLibrary("sqlcipher"); File f = c.getDatabasePath("echo.db"); f.getParentFile().mkdirs(); byte[] k = key(c);
        d = SQLiteDatabase.openOrCreateDatabase(f, k, null, null, null);   // k не затирать: SQLCipher держит этот же массив и открывает им новые соединения
        d.enableWriteAheadLogging(); try (Cursor q = d.rawQuery("PRAGMA secure_delete=ON", null)) { q.moveToFirst(); } d.execSQL("CREATE TABLE IF NOT EXISTS kv(t TEXT NOT NULL, k TEXT NOT NULL, v BLOB NOT NULL, PRIMARY KEY(t,k)) WITHOUT ROWID");
    }
    private static byte[] key(Context c) throws Exception {
        SharedPreferences p = c.getSharedPreferences("key", 0); KeyStore ks = KeyStore.getInstance("AndroidKeyStore"); ks.load(null); String s = p.getString("k", null);
        if (s != null) { byte[] b = Base64.decode(s, 0); Cipher x = Cipher.getInstance("AES/GCM/NoPadding"); x.init(Cipher.DECRYPT_MODE, ks.getKey(ALIAS, null), new GCMParameterSpec(128, b, 0, 12)); return x.doFinal(b, 12, b.length - 12); }
        KeyGenerator g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore"); g.init(new KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build());
        Cipher x = Cipher.getInstance("AES/GCM/NoPadding"); x.init(Cipher.ENCRYPT_MODE, g.generateKey()); byte[] k = Bin.random(32), e = x.doFinal(k), b = new byte[12 + e.length]; System.arraycopy(x.getIV(), 0, b, 0, 12); System.arraycopy(e, 0, b, 12, e.length);
        if (!p.edit().putString("k", Base64.encodeToString(b, Base64.NO_WRAP)).commit()) throw new IllegalStateException("не сохранился ключ"); return k;
    }
    /** Стереть всё: без ключа в чипе база превращается в шум, даже если её восстановят. */
    static void wipe(Context c) { try { KeyStore ks = KeyStore.getInstance("AndroidKeyStore"); ks.load(null); ks.deleteEntry(ALIAS); } catch (Exception e) { /* уже нет */ } c.getSharedPreferences("key", 0).edit().clear().commit(); c.getSharedPreferences("set", 0).edit().clear().commit(); for (String s : new String[]{"", "-wal", "-shm", "-journal"}) new File(c.getDatabasePath("echo.db") + s).delete(); }
    void close() { d.close(); }

    public byte[] get(String t, String k) { try (Cursor c = d.rawQuery("SELECT v FROM kv WHERE t=? AND k=?", new String[]{t, k})) { return c.moveToFirst() ? c.getBlob(0) : null; } }
    public void put(String t, String k, byte[] v) { d.execSQL("INSERT OR REPLACE INTO kv(t,k,v) VALUES(?,?,?)", new Object[]{t, k, v}); }
    public void del(String t, String k) { d.execSQL("DELETE FROM kv WHERE t=? AND k=?", new Object[]{t, k}); }
    public void drop(String t) { d.execSQL("DELETE FROM kv WHERE t=?", new Object[]{t}); }
    public List<String> keys(String t) { List<String> r = new ArrayList<>(); try (Cursor c = d.rawQuery("SELECT k FROM kv WHERE t=? ORDER BY k", new String[]{t})) { while (c.moveToNext()) r.add(c.getString(0)); } return r; }
    public List<byte[]> page(String t, String before, int n) { LinkedList<byte[]> r = new LinkedList<>(); try (Cursor c = d.rawQuery("SELECT v FROM kv WHERE t=? AND k<? ORDER BY k DESC LIMIT " + n, new String[]{t, before == null ? "~" : before})) { while (c.moveToNext()) r.addFirst(c.getBlob(0)); } return r; }
    public void atomic(Runnable r) { d.beginTransaction(); try { r.run(); d.setTransactionSuccessful(); } finally { d.endTransaction(); } }
}
