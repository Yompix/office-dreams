package com.yompix.ps4pad;

import android.content.Context;
import android.graphics.*;
import android.view.*;
import java.util.*;

/** Экран джойстика: мультитач, стики, кнопки. Состояние читает Link. */
final class PadView extends View {
    interface Top { void tap(int i); void swipe(float dx, float dy); void buzz(boolean strong); }
    static final int BG = 0xFF0A0F18, KEY = 0xFF1B2636, EDGE = 0xFF32445B, INK = 0xFFE8EEF6, DIM = 0xFF8FA0B5, HOT = 0xFF2F6FE0;
    volatile int buttons; volatile float lx, ly, rx, ry, l2, r2, gx, gy;   // gx, gy — добавка гироскопа к правому стику (вид «джойстик»)
    boolean padMode, haptic = true, outer;   // outer — левый стик снаружи, как на Xbox
    int light = 0xFF3A4B62; String[] hints;   // hints — что назначено на кнопки
    String status = "", sub = ""; int statusColor = DIM; final String[] top = {"Подключить", "", "", "Настройки", "Помощь"};
    private final Top cb; private final Runnable changed;
    private final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG); private final RectF r = new RectF();
    private final RectF[] box = new RectF[Hid.COUNT], tops = new RectF[3];
    private final Map<Integer, Integer> own = new HashMap<>();   // палец → кнопка; 100 — левый стик, 101 — правый, 102 — крестовина
    private static final int[] TOPS = {0, 2, 5};   // Подключить, Кнопки, Меню
    private static final int[] TINT = {0xFF7FA8FF, 0xFFFF7A86, 0xFFF09AD8, 0xFF5FDCAE};   // ✕ ○ □ △
    private float lcx, lcy, rcx, rcy, lbx, lby, rbx, rby, dcx, dcy, sr, u; private int dir;   // lbx… — где стик сейчас: он встаёт под палец
    private int w, h, topDown = -1, tapBit; private float tx, ty, tmove; private long tt;

    PadView(Context c, Top cb, Runnable changed) { super(c); this.cb = cb; this.changed = changed; p.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL)); setBackgroundColor(BG); }

    @Override protected void onSizeChanged(int ww, int hh, int a, int b) {
        w = ww; h = hh; if (w == 0 || h == 0) return; u = Math.min(h / 100f, w / 190f); float m = 3 * u, cx = w / 2f, gap = 2 * u;
        // курки в самых углах — под указательные пальцы, всё остальное по дуге большого пальца
        float sw = 27 * u, sh = 17 * u;
        set(Hid.L2, m, 2.5f * u, sw, sh); set(Hid.L1, m + sw + gap, 2.5f * u, sw, sh); set(Hid.R2, w - m - sw, 2.5f * u, sw, sh); set(Hid.R1, w - m - 2 * sw - gap, 2.5f * u, sw, sh);
        float mid = w - 2 * (m + 2 * sw + 2 * gap), tw = Math.min(27 * u, (mid - 2 * gap) / 3), x0 = cx - (tw * 3 + gap * 2) / 2;
        for (int i = 0; i < 3; i++) tops[i] = new RectF(x0 + i * (tw + gap), 2.5f * u, x0 + i * (tw + gap) + tw, 12.5f * u);
        sr = 18 * u; float ax = w - m - 23 * u, ay = h - 57 * u, k = 13.5f * u, br = 8.4f * u;
        round(Hid.TRIANGLE, ax, ay - k, br); round(Hid.CROSS, ax, ay + k, br); round(Hid.SQUARE, ax - k, ay, br); round(Hid.CIRCLE, ax + k, ay, br);
        rcx = w - m - 56 * u; rcy = lcy = h - 23 * u;
        if (outer) { lcx = m + 24 * u; lcy = h - 52 * u; dcx = m + 58 * u; dcy = h - 23 * u; } else { lcx = m + 56 * u; dcx = m + 23 * u; dcy = ay; }
        float d = 13 * u, dr = 7.6f * u; round(Hid.UP, dcx, dcy - d, dr); round(Hid.DOWN, dcx, dcy + d, dr); round(Hid.LEFT, dcx - d, dcy, dr); round(Hid.RIGHT, dcx + d, dcy, dr);
        round(Hid.L3, m + 11 * u, h - 14 * u, 8 * u); round(Hid.R3, w - m - 11 * u, h - 14 * u, 8 * u);
        float t = Math.min(42 * u, mid * .72f); set(Hid.TOUCH, cx - t / 2, 45 * u, t, 24 * u); round(Hid.PS, cx, h - 13 * u, 7.5f * u);
        float o = (t - gap) / 2; set(Hid.SHARE, cx - t / 2, 33 * u, o, 9.5f * u); set(Hid.OPTIONS, cx + gap / 2, 33 * u, o, 9.5f * u);
        home(100); home(101); bg = new LinearGradient(0, 0, 0, h, 0xFF141D2C, 0xFF070A11, Shader.TileMode.CLAMP);
    }
    private Shader bg;
    void relayout() { release(); onSizeChanged(getWidth(), getHeight(), 0, 0); }
    private void home(int k) { if (k == 100) { lbx = lcx; lby = lcy; } else if (k == 101) { rbx = rcx; rby = rcy; } }
    /** Стик встаёт под палец, но не дальше половины радиуса от своего места. */
    private void base(int k, float x, float y) {
        float cx = k == 100 ? lcx : rcx, cy = k == 100 ? lcy : rcy, dx = x - cx, dy = y - cy, l = (float) Math.hypot(dx, dy), m = sr * .5f; if (l > m) { dx *= m / l; dy *= m / l; }
        if (k == 100) { lbx = cx + dx; lby = cy + dy; } else { rbx = cx + dx; rby = cy + dy; }
    }
    /** Крестовина целиком: 8 направлений, палец можно не отрывать. */
    private int cross(float x, float y) {
        float dx = x - dcx, dy = y - dcy, l = (float) Math.hypot(dx, dy); if (l < 4 * u) return 0; dx /= l; dy /= l;
        return (dy < -.4f ? 1 << Hid.UP : 0) | (dy > .4f ? 1 << Hid.DOWN : 0) | (dx < -.4f ? 1 << Hid.LEFT : 0) | (dx > .4f ? 1 << Hid.RIGHT : 0);
    }
    private void set(int i, float x, float y, float ww, float hh) { box[i] = new RectF(x, y, x + ww, y + hh); }
    private void round(int i, float x, float y, float rad) { box[i] = new RectF(x - rad, y - rad, x + rad, y + rad); }

    void release() { own.clear(); buttons = tapBit = 0; lx = ly = rx = ry = l2 = r2 = gx = gy = 0; topDown = -1; dir = 0; home(100); home(101); changed.run(); invalidate(); }

    private int find(float x, float y) {
        if (Math.hypot(x - dcx, y - dcy) < 23 * u) return 102;
        int best = -1; float bd = 3.2f * u;   // промах до 3 единиц прощаем, берём ближайшую
        for (int i = 0; i < Hid.UP; i++) { float dx = Math.max(0, Math.max(box[i].left - x, x - box[i].right)), dy = Math.max(0, Math.max(box[i].top - y, y - box[i].bottom)), d = (float) Math.hypot(dx, dy); if (d < bd) { bd = d; best = i; } }
        if (best >= 0 && bd == 0) return best;
        if (Math.hypot(x - lcx, y - lcy) < sr * 1.35f) return 100;
        if (Math.hypot(x - rcx, y - rcy) < sr * 1.35f) return 101;
        return best;
    }
    @Override public boolean onTouchEvent(MotionEvent e) {
        int a = e.getActionMasked(), ix = e.getActionIndex(), id = e.getPointerId(ix); float x = e.getX(ix), y = e.getY(ix);
        if (a == MotionEvent.ACTION_CANCEL) { release(); return true; }
        if (a == MotionEvent.ACTION_DOWN || a == MotionEvent.ACTION_POINTER_DOWN) {
            if (a == MotionEvent.ACTION_DOWN) { own.clear(); for (int i = 0; i < 3; i++) if (tops[i].contains(x, y)) topDown = i; }
            if (topDown < 0) { int k = find(x, y); if (k >= 0) { own.put(id, k); if (k == 100 || k == 101) base(k, x, y); if (haptic && k < 100) cb.buzz(k == Hid.L2 || k == Hid.R2); if (k == Hid.TOUCH) { tx = x; ty = y; tmove = 0; tt = e.getEventTime(); } } }
        } else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_POINTER_UP) {
            Integer was = own.remove(id); if (was != null) home(was);
            if (was != null && was == Hid.TOUCH && !padMode && tmove < 3 * u && e.getEventTime() - tt < 350) { tapBit = 1 << Hid.TOUCH; postDelayed(() -> { tapBit = 0; buttons &= ~(1 << Hid.TOUCH); changed.run(); invalidate(); }, 70); }
            if (a == MotionEvent.ACTION_UP && topDown >= 0) { int t = topDown; topDown = -1; if (tops[t].contains(x, y)) cb.tap(TOPS[t]); }
        }
        int b = tapBit, nd = 0; float nl2 = 0, nr2 = 0, nlx = 0, nly = 0, nrx = 0, nry = 0;
        for (int i = 0; i < e.getPointerCount(); i++) { Integer k = own.get(e.getPointerId(i)); if (k == null) continue;
            if (k == Hid.TOUCH && !padMode) {   // тачпад: свайп двигает мышь, короткое касание — нажатие
                float mx = e.getX(i) - tx, my = e.getY(i) - ty; tx += mx; ty += my; tmove += Math.hypot(mx, my); if (tmove >= 3 * u) cb.swipe(mx / u, my / u); continue; }
            if (k == 102) { nd |= cross(e.getX(i), e.getY(i)); continue; }
            if (k < 4) for (int j = 0; j < 4; j++) if (j != k && box[j].contains(e.getX(i), e.getY(i))) { own.put(e.getPointerId(i), j); k = j; if (haptic) cb.buzz(false); break; }   // палец съехал с ✕ на ○ — нажимается ○
            if (k < 100) { b |= 1 << k;   // курок: чем ниже палец, тем сильнее нажат
                if (k == Hid.L2 || k == Hid.R2) { float t = Math.max(.25f, Math.min(1, .25f + (e.getY(i) - box[k].top) / box[k].height())); if (k == Hid.L2) nl2 = t; else nr2 = t; } continue; }
            float dx = (e.getX(i) - (k == 100 ? lbx : rbx)) / sr, dy = (e.getY(i) - (k == 100 ? lby : rby)) / sr, l = (float) Math.hypot(dx, dy);
            if (l > 1) { dx /= l; dy /= l; } else if (l < .1f) dx = dy = 0;
            if (k == 100) { nlx = dx; nly = dy; } else { nrx = dx; nry = dy; } }
        if (nd != dir) { if (haptic && nd != 0) cb.buzz(false); dir = nd; } b |= nd;
        buttons = b; l2 = nl2; r2 = nr2; lx = nlx; ly = nly; rx = nrx; ry = nry; changed.run(); invalidate(); return true;
    }

    @Override protected void onDraw(Canvas c) {
        if (u == 0) return; p.setColor(0xFF000000); p.setShader(bg); c.drawRect(0, 0, w, h, p); p.setShader(null);
        String[] tn = {status.startsWith("Подключено") ? "Связь" : top[0], padMode ? "Джойстик" : top[2], "Меню"};
        for (int i = 0; i < 3; i++) { key(c, tops[i], topDown == i, 5 * u, i == 0 && !status.startsWith("Подключено") ? light : EDGE); text(c, tn[i], tops[i].centerX(), tops[i].centerY(), 3.9f * u, INK, tops[i].width() - 4 * u); }
        float sm = w - 122 * u; text(c, status, w / 2f, 18.5f * u, 4.6f * u, statusColor, sm); text(c, sub, w / 2f, 25.5f * u, 3.5f * u, DIM, sm + 8 * u);
        p.setColor(0x33000000); c.drawCircle(dcx, dcy, 22.5f * u, p); c.drawCircle(box[Hid.TRIANGLE].centerX(), box[Hid.SQUARE].centerY(), 23.5f * u, p);
        String[] n = {null, null, null, null, "L1", "R1", "L2", "R2", "SHARE", "OPTIONS", "L3", "R3", "PS", "ТАЧПАД"};
        for (int i = 0; i < box.length; i++) { RectF q = box[i]; boolean on = Hid.on(buttons, i), rd = Math.abs(q.width() - q.height()) < 1, hint = hints != null && i != Hid.TOUCH && hints[i] != null && !hints[i].isEmpty(), big = i >= 4 && i < 8 || i == Hid.L3 || i == Hid.R3 || i == Hid.PS;
            key(c, q, on, rd ? q.width() / 2 : i == Hid.TOUCH || big ? 5 * u : 4.7f * u, i < 4 ? (TINT[i] & 0xFFFFFF) | 0x88000000 : EDGE);
            float cy = q.centerY() - (hint ? i < 4 || i >= 14 ? 1.6f * u : big ? 1.8f * u : 1.3f * u : 0);
            if (i < 4 || i >= 14) glyph(c, i, q.centerX(), cy, on || i >= 14 ? INK : TINT[i]); else text(c, n[i], q.centerX(), cy, (big ? 5.4f : i == Hid.TOUCH ? 3.4f : 3.5f) * u, i == Hid.TOUCH ? DIM : INK, q.width() - 3 * u);
            if (i == Hid.TOUCH) { p.setColor((light & 0xFFFFFF) | 0x40000000); c.drawRoundRect(q.left + 4 * u, q.top + 1.4f * u, q.right - 4 * u, q.top + 4.2f * u, 1.4f * u, 1.4f * u, p); p.setColor(light); c.drawRoundRect(q.left + 5 * u, q.top + 2.2f * u, q.right - 5 * u, q.top + 3.4f * u, u, u, p); }
            if (hint) text(c, hints[i], q.centerX(), q.bottom - (rd ? 3 : big ? 3.4f : 2) * u, 2.7f * u, on ? INK : DIM, q.width() * .62f);
            if ((i == Hid.L2 || i == Hid.R2) && on && padMode) { p.setColor(INK); float t = i == Hid.L2 ? l2 : r2; c.drawRect(q.left + 5 * u, q.bottom - 1.8f * u, q.left + 5 * u + (q.width() - 10 * u) * t, q.bottom - u, p); } }
        stick(c, lbx, lby, lx, ly); stick(c, rbx, rby, rx, ry);
    }
    private void key(Canvas c, RectF q, boolean on, float rad, int edge) {
        if (on) { p.setColor(0x402F6FE0); c.drawRoundRect(q.left - 2 * u, q.top - 2 * u, q.right + 2 * u, q.bottom + 2 * u, rad + 2 * u, rad + 2 * u, p); }
        p.setColor(0xFF000000);   // прозрачность прошлой краски гасит градиент
        p.setShader(new LinearGradient(0, q.top, 0, q.bottom, on ? 0xFF4A86F2 : 0xFF26354A, on ? HOT : KEY, Shader.TileMode.CLAMP)); c.drawRoundRect(q, rad, rad, p); p.setShader(null);
        p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.45f * u); p.setColor(on ? INK : edge); c.drawRoundRect(q, rad, rad, p); p.setStyle(Paint.Style.FILL);
    }
    private void stick(Canvas c, float x, float y, float dx, float dy) {
        boolean on = dx != 0 || dy != 0; p.setColor(0xFF0C121C); c.drawCircle(x, y, sr, p); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.6f * u); p.setColor(on ? light : EDGE); c.drawCircle(x, y, sr, p); p.setStyle(Paint.Style.FILL);
        float kx = x + dx * sr * .5f, ky = y + dy * sr * .5f, kr = sr * .56f;
        p.setShader(new RadialGradient(kx, ky - kr * .4f, kr * 1.5f, on ? 0xFF5B95FA : 0xFF4A5D78, on ? HOT : 0xFF263447, Shader.TileMode.CLAMP)); c.drawCircle(kx, ky, kr, p); p.setShader(null);
        p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.5f * u); p.setColor(0x33FFFFFF); c.drawCircle(kx, ky, kr * .72f, p); p.setStyle(Paint.Style.FILL);
    }
    private void glyph(Canvas c, int i, float x, float y, int col) {
        float s = 3.2f * u; Path t = new Path(); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.9f * u); p.setStrokeJoin(Paint.Join.ROUND); p.setStrokeCap(Paint.Cap.ROUND); p.setColor(col);
        if (i == Hid.CROSS) { c.drawLine(x - s, y - s, x + s, y + s, p); c.drawLine(x - s, y + s, x + s, y - s, p); }
        else if (i == Hid.CIRCLE) c.drawCircle(x, y, s * 1.1f, p);
        else if (i == Hid.SQUARE) c.drawRect(x - s, y - s, x + s, y + s, p);
        else { int d = i == Hid.TRIANGLE || i == Hid.UP ? 0 : i == Hid.RIGHT ? 90 : i == Hid.DOWN ? 180 : 270; if (i != Hid.TRIANGLE) { s *= .75f; p.setStyle(Paint.Style.FILL); }
            c.save(); c.rotate(d, x, y); t.moveTo(x, y - s * 1.15f); t.lineTo(x + s * 1.15f, y + s * .85f); t.lineTo(x - s * 1.15f, y + s * .85f); t.close(); c.drawPath(t, p); c.restore(); }
        p.setStyle(Paint.Style.FILL);
    }
    private void text(Canvas c, String s, float x, float y, float size, int col, float max) {
        if (s == null || s.isEmpty()) return; p.setTextAlign(Paint.Align.CENTER); p.setColor(col); p.setTextSize(size); float tw = p.measureText(s); if (tw > max) p.setTextSize(size * max / tw);
        c.drawText(s, x, y - (p.ascent() + p.descent()) / 2, p);
    }
}
