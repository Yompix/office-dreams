package com.yompix.kin;

import static com.yompix.kin.Ui.*;
import android.*;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.net.Uri;
import android.os.*;
import android.provider.*;
import android.view.*;
import android.widget.*;
import com.google.zxing.*;
import com.google.zxing.common.BitMatrix;
import com.google.zxing.integration.android.*;
import com.yompix.kin.core.*;
import java.util.*;

public final class Main extends Activity {
    private static final int R_FILES = 1, R_TREE = 2, P_SPOT = 3, P_NOTE = 4, P_DISK = 5; private static final int HOME = 0, GIVE = 1, TAKE = 2; private int at; private Runnable refresh = () -> { }, after; private App a; private boolean second;
    @Override protected void onCreate(Bundle s) { super.onCreate(s); a = App.me; home(); if (s == null) shared(getIntent()); if (at == HOME) resumeScreen(); }
    @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); setIntent(i); shared(i); if (Intent.ACTION_MAIN.equals(i.getAction()) || i.getAction() == null) resumeScreen(); }
    @Override protected void onStart() { super.onStart(); a.screen(() -> refresh.run()); refresh.run(); } @Override protected void onStop() { a.screen(null); super.onStop(); }
    private void resumeScreen() { if (a.fetch != null || !a.joining.isEmpty()) take(); else if (a.server != null) give(); }
    @Override public void onConfigurationChanged(android.content.res.Configuration c) { super.onConfigurationChanged(c); if (at == GIVE) give(); else if (at == TAKE) take(); else home(); }
    @Override public void onBackPressed() { if (at == HOME) super.onBackPressed(); else if (at == TAKE && a.fetch != null && !a.busy()) { a.drop(); home(); } else home(); }
    /** Не трогать надпись, если она та же: экран обновляется каждую секунду, лишняя перерисовка ест батарею. */
    private static void set(TextView v, String s) { if (!s.contentEquals(v.getText())) v.setText(s); }
    private void toast(String s) { Toast.makeText(this, s, Toast.LENGTH_LONG).show(); }
    private void say(String s) { if (!isFinishing()) new AlertDialog.Builder(this).setMessage(s).setPositiveButton("Понятно", null).show(); }

    private LinearLayout screen(int n, String title) {
        at = n; if (n != GIVE) getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); LinearLayout l = col(this); l.setBackgroundColor(BG); l.setOnApplyWindowInsetsListener((v, i) -> { v.setPadding(i.getSystemWindowInsetLeft(), i.getSystemWindowInsetTop(), i.getSystemWindowInsetRight(), i.getSystemWindowInsetBottom()); return i; });
        if (title != null) { LinearLayout b = row(this); b.setPadding(dp(this, 4), dp(this, 6), dp(this, 12), dp(this, 2)); b.addView(back(this, this::onBackPressed)); TextView t = bold(this, title, 20); t.setPadding(dp(this, 6), 0, 0, 0); b.addView(t, lp(0, -2, 1)); l.addView(b); }
        ScrollView s = new ScrollView(this); s.setFillViewport(true); LinearLayout b = col(this); b.setPadding(dp(this, 18), dp(this, 8), dp(this, 18), dp(this, 24)); s.addView(b); l.addView(s, lp(-1, 0, 1)); setContentView(l); return b;
    }
    private LinearLayout card(LinearLayout b, String t, String s) { LinearLayout c = col(this); c.setBackground(box(this, CARD, 20)); int p = dp(this, 18); c.setPadding(p, p, p, p); c.addView(bold(this, t, 20)); TextView d = text(this, s, 15, DIM); d.setPadding(0, dp(this, 4), 0, 0); c.addView(d); b.addView(c, wide(this, 14)); return c; }

    // ---- начало ----
    private void home() {
        LinearLayout b = screen(HOME, null); TextView t = bold(this, "Кинь", 32); t.setPadding(0, dp(this, 18), 0, 0); b.addView(t); b.addView(text(this, "Файлы напрямую на другой телефон или компьютер. Интернет не нужен.", 16, DIM), wide(this, 2));
        TextView live = button(this, "", true, this::resumeScreen); b.addView(live, wide(this, 16)); LinearLayout s = card(b, "Отправить", "Выбери файлы и покажи код. На айфоне и компьютере приложение не нужно."); s.addView(button(this, "Фото и видео", true, () -> pick(true)), wide(this, 14)); LinearLayout r = row(this); r.addView(button(this, "Файлы", false, () -> pick(false)), lp(0, -2, 1)); LinearLayout.LayoutParams g = lp(0, -2, 1); g.leftMargin = dp(this, 10); r.addView(button(this, "Папку", false, this::tree), g); s.addView(r, wide(this, 10));
        LinearLayout k = card(b, "Принять", "Файлы сохранятся в «Загрузки», папка «Кинь»."); k.addView(button(this, "Сканировать код друга", true, () -> disk(this::scan)), wide(this, 14)); k.addView(button(this, "С компьютера или айфона", false, () -> disk(this::open)), wide(this, 10)); b.addView(button(this, "Открыть «Загрузки»", false, this::downloads), wide(this, 14));
        refresh = () -> { boolean on = a.server != null || a.fetch != null || !a.joining.isEmpty(); live.setVisibility(on ? View.VISIBLE : View.GONE); set(live, a.busy() ? "Идёт приём, вернуться" : a.fetch != null ? "Итог приёма" : a.server == null ? "Подключаюсь…" : "Раздача включена, показать код"); }; refresh.run();
    }
    private void downloads() { try { startActivity(new Intent(DownloadManager.ACTION_VIEW_DOWNLOADS)); } catch (ActivityNotFoundException e) { toast("Открой приложение «Файлы», папка «Загрузки», «Кинь»"); } }
    /** Старым Android (до 10) нужно разрешение на запись. */
    private void disk(Runnable r) { if (Build.VERSION.SDK_INT >= 29 || checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED) r.run(); else { after = r; requestPermissions(new String[]{Manifest.permission.WRITE_EXTERNAL_STORAGE}, P_DISK); } }
    private void open() { if (a.open()) { a.note = ""; give(); } else say("Не получилось запустить раздачу. Закрой «Кинь» и открой снова."); }

    // ---- выбор файлов ----
    private void pick(boolean media) { Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(media ? "image/*" : "*/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true); if (media) i.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"image/*", "video/*"}); go(i, R_FILES); }
    private void tree() { go(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), R_TREE); }
    private void go(Intent i, int r) { try { startActivityForResult(i, r); } catch (ActivityNotFoundException e) { say("На телефоне нет приложения «Файлы». Открой галерею, выбери файлы и нажми «Поделиться» → «Кинь»."); } }
    @SuppressWarnings("deprecation") private void shared(Intent i) {
        if (i == null || (i.getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0) return; if (BuildConfig.DEBUG && i.hasExtra("scan")) { scanned(i.getStringExtra("scan")); return; } String x = i.getAction(); List<Uri> l = new ArrayList<>();
        try { if (Intent.ACTION_SEND.equals(x)) { Uri u = i.getParcelableExtra(Intent.EXTRA_STREAM); if (u != null) l.add(u); else { String s = i.getStringExtra(Intent.EXTRA_TEXT); if (s != null && !s.isEmpty() && a.open()) { a.server.add(Media.text(s)); give(); } return; } } else if (Intent.ACTION_SEND_MULTIPLE.equals(x)) { List<Uri> m = i.getParcelableArrayListExtra(Intent.EXTRA_STREAM); if (m != null) l.addAll(m); } } catch (RuntimeException e) { return; }
        l.removeIf(u -> u == null || !"content".equals(u.getScheme()) || (getPackageName() + "").equals(u.getAuthority())); if (!l.isEmpty()) add(l, null);
    }
    private void add(List<Uri> l, Uri tree) {
        if (!a.open()) { say("Не получилось запустить раздачу. Закрой «Кинь» и открой снова."); return; } a.adding = true; give(); a.io.execute(() -> { int[] bad = {0}, n = {0}; java.util.function.Consumer<Item> to = i -> { Server s = a.server; if (s != null) { s.add(i); n[0]++; a.changed(); } };
            if (tree != null) a.media.folder(tree, to); else for (Uri u : l) { Item i = a.media.item(u, ""); if (i == null) bad[0]++; else to.accept(i); } a.adding = false; a.changed(); runOnUiThread(() -> { if (bad[0] > 0) say("Не открылись файлы: " + bad[0] + ". Возможно, они только в облаке и сначала их надо скачать."); else if (tree != null && n[0] == 0) say("В этой папке нет файлов."); }); });
    }
    @Override protected void onActivityResult(int r, int res, Intent d) {
        if (r == R_FILES || r == R_TREE) { if (res != RESULT_OK || d == null) return; List<Uri> l = new ArrayList<>(); if (d.getClipData() != null) for (int i = 0; i < d.getClipData().getItemCount(); i++) l.add(d.getClipData().getItemAt(i).getUri()); else if (d.getData() != null) l.add(d.getData()); if (!l.isEmpty()) add(l, r == R_TREE ? l.get(0) : null); return; }
        IntentResult q = IntentIntegrator.parseActivityResult(r, res, d); if (q != null && q.getContents() != null) scanned(q.getContents());
    }

    // ---- раздача ----
    static Bitmap qr(String s, int n) { try { Map<EncodeHintType, Object> h = new EnumMap<>(EncodeHintType.class); h.put(EncodeHintType.MARGIN, 1); h.put(EncodeHintType.CHARACTER_SET, "UTF-8"); BitMatrix m = new MultiFormatWriter().encode(s, BarcodeFormat.QR_CODE, n, n, h); int[] p = new int[n * n]; for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) p[y * n + x] = m.get(x, y) ? 0xFF000000 : -1; return Bitmap.createBitmap(p, n, n, Bitmap.Config.ARGB_8888); } catch (WriterException e) { return null; } }
    private void give() {
        LinearLayout b = screen(GIVE, "Раздача"); getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED && !getPreferences(0).getBoolean("asked", false)) { getPreferences(0).edit().putBoolean("asked", true).apply(); requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, P_NOTE); }
        int w = getResources().getDisplayMetrics().widthPixels, hh = getResources().getDisplayMetrics().heightPixels, size = Math.min(Math.min(w - dp(this, 76), (int) (hh * .42f)), dp(this, 340));
        LinearLayout tabs = row(this); TextView t1 = button(this, "1. Сеть", true, () -> { second = false; refresh.run(); }), t2 = button(this, "2. Файлы", false, () -> { second = true; refresh.run(); }); tabs.addView(t1, lp(0, -2, 1)); LinearLayout.LayoutParams g = lp(0, -2, 1); g.leftMargin = dp(this, 10); tabs.addView(t2, g); b.addView(tabs, wide(this, 4));
        ImageView im = new ImageView(this); im.setBackground(box(this, -1, 18)); int p = dp(this, 8); im.setPadding(p, p, p, p); im.setContentDescription("Код для сканирования"); LinearLayout.LayoutParams ip = lp(size, size, 0); ip.gravity = Gravity.CENTER_HORIZONTAL; ip.topMargin = dp(this, 10); b.addView(im, ip);
        TextView how = text(this, "", 16, INK), pc = text(this, "", 15, DIM), warn = text(this, "", 15, WARN); how.setGravity(Gravity.CENTER); pc.setGravity(Gravity.CENTER); pc.setTextIsSelectable(true); b.addView(how, wide(this, 14)); b.addView(pc, wide(this, 8)); b.addView(warn, wide(this, 8));
        TextView sp = button(this, "", false, this::spot); b.addView(sp, wide(this, 14)); TextView st = bold(this, "", 16), who = text(this, "", 14, DIM); b.addView(st, wide(this, 22)); b.addView(who, wide(this, 2)); LinearLayout list = col(this); b.addView(list, wide(this, 8));
        LinearLayout more = row(this); more.addView(button(this, "Добавить файлы", false, () -> pick(false)), lp(0, -2, 1)); LinearLayout.LayoutParams m = lp(0, -2, 1); m.leftMargin = dp(this, 10); more.addView(button(this, "Остановить", false, () -> { a.close(); home(); }), m); b.addView(more, wide(this, 16));
        String[] shown = {null}; String[] had = {null}; refresh = () -> {
            Server s = a.server; if (s == null) { toast("Раздача остановлена"); home(); return; } String u = a.url(); boolean net = a.spot != null, wifi = net && !second; tabs.setVisibility(net ? View.VISIBLE : View.GONE); if (t1.getTag() == null || (Boolean) t1.getTag() != wifi) { t1.setTag(wifi); t1.setBackground(tap(this, wifi ? ACC : 0xFF22303F, 14)); t1.setTextColor(wifi ? 0xFF06241C : INK); t2.setBackground(tap(this, wifi ? 0xFF22303F : ACC, 14)); t2.setTextColor(wifi ? INK : 0xFF06241C); }
            String q = wifi ? a.spot.qr() : u; im.setVisibility(q == null ? View.GONE : View.VISIBLE); if (q != null && !q.equals(shown[0])) { im.setImageBitmap(qr(q, size - 2 * p)); shown[0] = q; }
            set(how, q == null ? "Телефон сейчас не в Wi‑Fi. Подключись к тому же Wi‑Fi, что и друг, или нажми кнопку ниже: телефон сделает свою сеть." : wifi ? "С приложением «Кинь» хватит этого кода. Без него: наведи камеру, подключись к сети и останься в ней, даже если телефон пишет «нет интернета»." + "\n\nПотом открой «2. Файлы»." : net ? "Когда второй телефон уже в этой сети, пусть наведёт камеру на код." : "Наведи на код камеру второго телефона. Он должен быть в том же Wi‑Fi.");
            pc.setVisibility(q == null ? View.GONE : View.VISIBLE); set(pc, q == null ? "" : wifi ? "Сеть: " + a.spot.name + "\nПароль: " + a.spot.pass : "На компьютере открой в браузере\n" + a.host() + ":" + s.port() + "\nи введи код " + s.code().substring(0, 3) + " " + s.code().substring(3)); boolean v = q != null && Net.vpn(this); warn.setVisibility(v ? View.VISIBLE : View.GONE); set(warn, "Включён VPN. Если второй телефон не открывает страницу, выключи VPN на обоих.");
            set(sp, a.spotting ? "Включаю свою сеть…" : net ? "Вернуться к обычному Wi‑Fi" : "Нет общего Wi‑Fi? Сделать свою сеть"); sp.setEnabled(!a.spotting);
            long all = 0; for (Item i : s.items()) all += i.size(); int ups = 0; long up = 0, upAll = 0; for (Server.Up x : s.ups()) { ups++; up += x.got; upAll += x.size; } set(st, a.adding ? "Готовлю файлы: " + s.items().size() + "…" : s.items().isEmpty() ? "Жду файлы от тебя или друга" : "Файлов: " + s.items().size() + ", " + Names.size(all)); StringBuilder k = new StringBuilder(); for (Server.Guest x : s.guests()) k.append(k.length() == 0 ? "Подключались: " : ", ").append(x.kind); if (a.speed > 10_000) k.append(k.length() > 0 ? "\n" : "").append("Скорость ").append(Names.size(a.speed)).append("/с"); if (ups > 0) k.append(k.length() > 0 ? "\n" : "").append("Принимаю: ").append(Names.size(up)).append(" из ").append(Names.size(upAll)); if (!a.note.isEmpty()) k.append(k.length() > 0 ? "\n" : "").append(a.note); set(who, k.toString()); who.setVisibility(k.length() == 0 ? View.GONE : View.VISIBLE);
            StringBuilder key = new StringBuilder(); int n = Math.min(100, s.items().size()); for (int i = 0; i < n; i++) key.append(s.taken(s.items().get(i))).append(','); for (Server.Up x : s.ups()) key.append(x.path).append(x.got == x.size); key.append(s.items().size()); if (key.toString().equals(had[0])) return; had[0] = key.toString(); list.removeAllViews(); for (int i = 0; i < n; i++) { Item f = s.items().get(i); int c = s.taken(f); line(list, f.path(), c > 0 ? c > 1 ? "Скачали: " + c : "Скачан" : Names.size(f.size()), c > 0 ? ACC : DIM); } if (s.items().size() > n) line(list, "и ещё " + (s.items().size() - n), "", DIM); for (Server.Up x : s.ups()) line(list, x.path, x.got == x.size ? "Принят" : "Принимаю", x.got == x.size ? ACC : DIM);
        }; refresh.run();
    }
    private void line(LinearLayout l, String n, String s, int c) { LinearLayout r = row(this); r.setPadding(0, dp(this, 10), 0, dp(this, 10)); TextView t = text(this, n, 15, INK); t.setMaxLines(2); t.setEllipsize(android.text.TextUtils.TruncateAt.END); r.addView(t, lp(0, -2, 1)); TextView z = text(this, s, 14, c); z.setPadding(dp(this, 12), 0, 0, 0); r.addView(z); View d = new View(this); d.setBackgroundColor(LINE); l.addView(d, lp(-1, 1, 0)); l.addView(r); }
    private void spot() {
        if (a.spot != null) { a.unspot(); return; } if (!Net.allowed(this)) { after = this::spot; requestPermissions(Net.perms(), P_SPOT); return; }
        if (!Net.place(this)) { new AlertDialog.Builder(this).setMessage("Чтобы включить свою сеть, Android на этом телефоне просит включить геолокацию. «Кинь» место не смотрит.").setPositiveButton("Включить", (d, k) -> { try { startActivity(new Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)); } catch (ActivityNotFoundException e) { toast("Включи геолокацию в шторке"); } }).setNegativeButton("Отмена", null).show(); return; } second = false; a.spot(this::say);
    }
    @Override public void onRequestPermissionsResult(int r, String[] p, int[] g) {
        if (r == P_NOTE) return; Runnable x = after; after = null; if (g.length > 0 && g[0] == PackageManager.PERMISSION_GRANTED) { if (x != null) x.run(); return; }
        if (r == P_SPOT || r == P_DISK) new AlertDialog.Builder(this).setMessage(r == P_SPOT ? "Без этого разрешения Android не даёт сделать свою сеть. Его можно включить в настройках приложения." : "Без этого разрешения файлы некуда сохранить. Его можно включить в настройках приложения.").setPositiveButton("Настройки", (d, k) -> startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", getPackageName(), null)))).setNegativeButton("Отмена", null).show();
    }

    // ---- приём ----
    private void scan() { if (!getPackageManager().hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) { say("У телефона нет камеры. Открой в браузере адрес, который показан под кодом у друга."); return; } new IntentIntegrator(this).setDesiredBarcodeFormats(IntentIntegrator.QR_CODE).setPrompt("Наведи на код в «Кинь» у друга").setBeepEnabled(false).setOrientationLocked(false).initiateScan(); }
    private void scanned(String s) {
        if (a.busy() || !a.joining.isEmpty()) { toast("Сначала дождись этого приёма"); take(); return; } String u = Fetch.check(s); String[] w = Net.parse(s);
        if (u != null) { if (a.fetch != null) a.drop(); a.get(u, wifi()); take(); } else if (w != null) { if (Build.VERSION.SDK_INT < 29) { say("Подключись к сети «" + w[0] + "» в настройках Wi‑Fi, пароль: " + w[1] + "\n\nПотом сканируй у друга код «2. Файлы»."); return; } if (a.fetch != null) a.drop(); a.join(w, this::say); take(); } else say("Это не код из «Кинь». Друг должен нажать «Отправить» и показать код с экрана.");
    }
    /** Если Wi-Fi без интернета, Android иначе пошёл бы искать соседа через мобильную сеть. */
    @SuppressWarnings("deprecation") private android.net.Network wifi() { try { for (android.net.Network n : Net.cm(this).getAllNetworks()) { android.net.NetworkCapabilities k = Net.cm(this).getNetworkCapabilities(n); if (k != null && k.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) && k.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_NOT_VPN)) return n; } } catch (RuntimeException e) { /* пойдёт обычным путём */ } return null; }
    private void take() {
        LinearLayout b = screen(TAKE, "Приём"); TextView t = bold(this, "", 22), s = text(this, "", 16, DIM); b.addView(t, wide(this, 14)); ProgressBar pb = bar(this); b.addView(pb, lp(-1, dp(this, 26), 0)); b.addView(s); TextView go = button(this, "", true, () -> { if (a.fetch == null) return; if (a.fetch.state == Fetch.DONE) downloads(); else { a.fetch.start(); Work.start(this); } }), no = button(this, "", false, () -> { a.drop(); home(); }); b.addView(go, wide(this, 18)); b.addView(no, wide(this, 10)); LinearLayout list = col(this); b.addView(list, wide(this, 20)); String[] had = {null};
        refresh = () -> {
            Fetch f = a.fetch; if (f == null) { if (a.joining.isEmpty()) { home(); return; } set(t, "Подключаюсь к другу"); set(s, "Android спросит про сеть «" + a.joining + "». Нажми «Подключить»."); pb.setIndeterminate(true); go.setVisibility(View.GONE); set(no, "Отменить"); return; }
            int st = f.state; long all = f.total(), got = f.got.get(); pb.setIndeterminate(st == Fetch.WAIT); pb.setProgress(all == 0 ? st == Fetch.DONE ? 1000 : 0 : (int) (got * 1000 / all)); int n = 0; for (Fetch.F x : f.files) if (x.done) n++;
            set(t, st == Fetch.WAIT ? "Соединяюсь…" : st == Fetch.RUN ? "Скачиваю с «" + f.from + "»" : st == Fetch.LOST ? "Связь пропала, жду…" : st == Fetch.DONE ? "Готово" : "Остановилось"); String e = ""; if (st == Fetch.RUN && a.speed > 10_000) { long sec = (all - got) / a.speed; e = "\n" + Names.size(a.speed) + "/с, осталось " + (sec < 60 ? Math.max(1, sec) + " с" : sec / 60 + " мин"); } set(s, st == Fetch.FAIL ? f.why : st == Fetch.WAIT ? "" : st == Fetch.DONE ? "Файлов: " + n + ", " + Names.size(all) + ". Лежат в «Загрузки», папка «Кинь»." : "Файлов: " + n + " из " + f.files.size() + "\n" + Names.size(got) + " из " + Names.size(all) + e); s.setTextColor(st == Fetch.FAIL ? BAD : DIM);
            go.setVisibility(st == Fetch.DONE || st == Fetch.FAIL ? View.VISIBLE : View.GONE); set(go, st == Fetch.DONE ? "Открыть «Загрузки»" : "Продолжить"); set(no, st == Fetch.DONE ? "На главную" : "Отменить"); if (a.busy()) getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
            StringBuilder key = new StringBuilder(); int m = Math.min(100, f.files.size()); for (int i = 0; i < m; i++) { Fetch.F x = f.files.get(i); key.append(x.done ? 101 : x.size == 0 ? 0 : x.got.get() * 100 / x.size).append(','); } if (key.toString().equals(had[0])) return; had[0] = key.toString(); list.removeAllViews(); for (int i = 0; i < m; i++) { Fetch.F x = f.files.get(i); long g = x.got.get(); line(list, x.path, x.done ? "Сохранён" : g == 0 ? Names.size(x.size) : g * 100 / Math.max(1, x.size) + "%", x.done ? ACC : DIM); } if (f.files.size() > m) line(list, "и ещё " + (f.files.size() - m), "", DIM);
        }; refresh.run();
    }
}
