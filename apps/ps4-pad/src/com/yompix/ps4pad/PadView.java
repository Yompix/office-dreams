package com.yompix.ps4pad;

import android.content.Context;
import android.graphics.*;
import android.view.*;
import java.util.*;

/** Экран джойстика: мультитач, стики, кнопки. Состояние читает Link. */
final class PadView extends View {
    interface Top { void tap(int i); void swipe(float dx, float dy); void buzz(boolean strong); }
    static final int BG = 0xFF0E141D, KEY = 0xFF1C2735, EDGE = 0xFF35465C, INK = 0xFFE8EEF6, DIM = 0xFF8FA0B5, HOT = 0xFF2F6FE0;
    volatile int buttons; volatile float lx, ly, rx, ry, l2, r2, gx, gy;   // gx, gy — добавка гироскопа к правому стику (вид «джойстик»)
    boolean padMode, haptic = true; int light = 0xFF3A4B62; String[] hints;   // hints — что назначено на кнопки
    String status = "", sub = ""; int statusColor = DIM; final String[] top = {"Подключить", "", "", "Настройки", "Помощь"};
    private final Top cb; private final Runnable changed;
    private final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG); private final RectF r = new RectF();
    private final RectF[] box = new RectF[Hid.COUNT], tops = new RectF[5];
    private final Map<Integer, Integer> own = new HashMap<>();   // палец → кнопка; 100 — левый стик, 101 — правый
    private float lcx, lcy, rcx, rcy, sr, u; private int w, h, topDown = -1, tapBit; private float tx, ty, tmove; private long tt;

    PadView(Context c, Top cb, Runnable changed) { super(c); this.cb = cb; this.changed = changed; p.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL)); setBackgroundColor(BG); }

    @Override protected void onSizeChanged(int ww, int hh, int a, int b) {
        w = ww; h = hh; u = Math.min(h / 100f, w / 200f); float m = 3 * u, cx = w / 2f;
        float tw = Math.min(27 * u, (w - 2 * m - 8 * u) / 5), gap = 2 * u, x0 = cx - (tw * 5 + gap * 4) / 2;
        for (int i = 0; i < 5; i++) tops[i] = new RectF(x0 + i * (tw + gap), 2 * u, x0 + i * (tw + gap) + tw, 13 * u);
        float sy = 17 * u, sw = 24 * u, sh = 12 * u;   // курки и бамперы под верхней строкой
        set(Hid.L2, m, sy, sw, sh); set(Hid.L1, m + sw + gap, sy, sw, sh); set(Hid.R2, w - m - sw, sy, sw, sh); set(Hid.R1, w - m - 2 * sw - gap, sy, sw, sh);
        float dx = m + 21 * u, dy = 50 * u, k = 12.5f * u;   // крестовина
        round(Hid.UP, dx, dy - k, 6.6f * u); round(Hid.DOWN, dx, dy + k, 6.6f * u); round(Hid.LEFT, dx - k, dy, 6.6f * u); round(Hid.RIGHT, dx + k, dy, 6.6f * u);
        float ax = w - dx; round(Hid.TRIANGLE, ax, dy - k, 7 * u); round(Hid.CROSS, ax, dy + k, 7 * u); round(Hid.SQUARE, ax - k, dy, 7 * u); round(Hid.CIRCLE, ax + k, dy, 7 * u);
        sr = 15 * u; lcx = m + 53 * u; rcx = w - lcx; lcy = rcy = h - 20 * u;
        round(Hid.L3, m + 13 * u, h - 14 * u, 7 * u); round(Hid.R3, w - m - 13 * u, h - 14 * u, 7 * u);
        set(Hid.TOUCH, cx - 17 * u, 49 * u, 34 * u, 13 * u); round(Hid.PS, cx, h - 14 * u, 7 * u);
        set(Hid.SHARE, cx - 25 * u, 35 * u, 23 * u, 10 * u); set(Hid.OPTIONS, cx + 2 * u, 35 * u, 23 * u, 10 * u);
    }
    private void set(int i, float x, float y, float ww, float hh) { box[i] = new RectF(x, y, x + ww, y + hh); }
    private void round(int i, float x, float y, float rad) { box[i] = new RectF(x - rad, y - rad, x + rad, y + rad); }

    void release() { own.clear(); buttons = tapBit = 0; lx = ly = rx = ry = l2 = r2 = gx = gy = 0; topDown = -1; changed.run(); invalidate(); }

    private int find(float x, float y) {
        int best = -1; float bd = 3.2f * u;   // промах до 3 единиц прощаем, берём ближайшую
        for (int i = 0; i < box.length; i++) { float dx = Math.max(0, Math.max(box[i].left - x, x - box[i].right)), dy = Math.max(0, Math.max(box[i].top - y, y - box[i].bottom)), d = (float) Math.hypot(dx, dy); if (d < bd) { bd = d; best = i; } }
        if (best >= 0 && bd == 0) return best;
        if (Math.hypot(x - lcx, y - lcy) < sr * 1.35f) return 100;
        if (Math.hypot(x - rcx, y - rcy) < sr * 1.35f) return 101;
        return best;
    }
    @Override public boolean onTouchEvent(MotionEvent e) {
        int a = e.getActionMasked(), ix = e.getActionIndex(), id = e.getPointerId(ix); float x = e.getX(ix), y = e.getY(ix);
        if (a == MotionEvent.ACTION_CANCEL) { release(); return true; }
        if (a == MotionEvent.ACTION_DOWN || a == MotionEvent.ACTION_POINTER_DOWN) {
            if (a == MotionEvent.ACTION_DOWN) { own.clear(); for (int i = 0; i < 5; i++) if (tops[i].contains(x, y)) topDown = i; }
            if (topDown < 0) { int k = find(x, y); if (k >= 0) { own.put(id, k); if (haptic && k < 100) cb.buzz(k == Hid.L2 || k == Hid.R2); if (k == Hid.TOUCH) { tx = x; ty = y; tmove = 0; tt = e.getEventTime(); } } }
        } else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_POINTER_UP) {
            Integer was = own.remove(id);
            if (was != null && was == Hid.TOUCH && !padMode && tmove < 3 * u && e.getEventTime() - tt < 350) { tapBit = 1 << Hid.TOUCH; postDelayed(() -> { tapBit = 0; buttons &= ~(1 << Hid.TOUCH); changed.run(); invalidate(); }, 70); }
            if (a == MotionEvent.ACTION_UP && topDown >= 0) { int t = topDown; topDown = -1; if (tops[t].contains(x, y)) cb.tap(t); }
        }
        int b = tapBit; float nl2 = 0, nr2 = 0, nlx = 0, nly = 0, nrx = 0, nry = 0;
        for (int i = 0; i < e.getPointerCount(); i++) { Integer k = own.get(e.getPointerId(i)); if (k == null) continue;
            if (k == Hid.TOUCH && !padMode) {   // тачпад: свайп двигает мышь, короткое касание — нажатие
                float mx = e.getX(i) - tx, my = e.getY(i) - ty; tx += mx; ty += my; tmove += Math.hypot(mx, my); if (tmove >= 3 * u) cb.swipe(mx / u, my / u); continue; }
            if (k < 100) { b |= 1 << k;   // курок: чем ниже палец, тем сильнее нажат
                if (k == Hid.L2 || k == Hid.R2) { float t = Math.max(.25f, Math.min(1, .25f + (e.getY(i) - box[k].top) / box[k].height())); if (k == Hid.L2) nl2 = t; else nr2 = t; } continue; }
            float dx = (e.getX(i) - (k == 100 ? lcx : rcx)) / sr, dy = (e.getY(i) - (k == 100 ? lcy : rcy)) / sr, l = (float) Math.hypot(dx, dy);
            if (l > 1) { dx /= l; dy /= l; } else if (l < .1f) dx = dy = 0;
            if (k == 100) { nlx = dx; nly = dy; } else { nrx = dx; nry = dy; } }
        buttons = b; l2 = nl2; r2 = nr2; lx = nlx; ly = nly; rx = nrx; ry = nry; changed.run(); invalidate(); return true;
    }

    @Override protected void onDraw(Canvas c) {
        for (int i = 0; i < 5; i++) { key(c, tops[i], topDown == i, 3 * u); text(c, top[i], tops[i].centerX(), tops[i].centerY(), 4 * u, INK, tops[i].width() - 2 * u); }
        text(c, status, w / 2f, 19.5f * u, 5 * u, statusColor, w - 116 * u); text(c, sub, w / 2f, 27 * u, 3.8f * u, DIM, w - 116 * u);
        String[] n = {null, null, null, null, "L1", "R1", "L2", "R2", "SHARE", "OPTIONS", "L3", "R3", "PS", "ТАЧПАД"};
        for (int i = 0; i < box.length; i++) { RectF q = box[i]; boolean on = Hid.on(buttons, i), rd = Math.abs(q.width() - q.height()) < 1; key(c, q, on, rd ? q.width() / 2 : 3 * u);
            if (i >= 4 && i < 14) text(c, n[i], q.centerX(), q.centerY(), (i < 8 || i == Hid.L3 || i == Hid.R3 || i == Hid.PS ? 5 : 3.8f) * u, INK, q.width() - 2 * u); else glyph(c, i, q.centerX(), q.centerY() - (hints != null && i < 4 ? 1.4f * u : 0));
            if (i == Hid.TOUCH) { p.setColor(light); c.drawRoundRect(q.left + 3 * u, q.top + 1.4f * u, q.right - 3 * u, q.top + 2.8f * u, u, u, p); }
            if (hints != null && i != Hid.TOUCH && (i < 4 || i >= 14 || rd)) text(c, hints[i], q.centerX(), q.bottom - (i < 14 && i >= 4 ? 2.2f : 2) * u, 2.7f * u, on ? INK : DIM, q.width() * .62f);
            if ((i == Hid.L2 || i == Hid.R2) && on && padMode) { p.setColor(INK); float t = i == Hid.L2 ? l2 : r2; c.drawRect(q.left + 2 * u, q.bottom - 1.6f * u, q.left + 2 * u + (q.width() - 4 * u) * t, q.bottom - .8f * u, p); } }
        stick(c, lcx, lcy, lx, ly); stick(c, rcx, rcy, rx, ry);
    }
    private void key(Canvas c, RectF q, boolean on, float rad) {
        p.setStyle(Paint.Style.FILL); p.setColor(on ? HOT : KEY); c.drawRoundRect(q, rad, rad, p);
        p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.5f * u); p.setColor(on ? INK : EDGE); c.drawRoundRect(q, rad, rad, p); p.setStyle(Paint.Style.FILL);
    }
    private void stick(Canvas c, float x, float y, float dx, float dy) {
        p.setColor(0xFF141C27); c.drawCircle(x, y, sr, p); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.5f * u); p.setColor(EDGE); c.drawCircle(x, y, sr, p); p.setStyle(Paint.Style.FILL);
        p.setColor(dx != 0 || dy != 0 ? HOT : 0xFF3A4B62); c.drawCircle(x + dx * sr * .6f, y + dy * sr * .6f, sr * .5f, p);
    }
    private void glyph(Canvas c, int i, float x, float y) {
        float s = 2.9f * u; Path t = new Path(); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(.9f * u); p.setStrokeJoin(Paint.Join.ROUND); p.setStrokeCap(Paint.Cap.ROUND); p.setColor(INK);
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
