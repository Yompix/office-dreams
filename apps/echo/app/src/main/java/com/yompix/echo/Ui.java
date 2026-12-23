package com.yompix.echo;

import android.app.*;
import android.content.Context;
import android.graphics.*;
import android.graphics.drawable.*;
import android.text.*;
import android.view.*;
import android.widget.*;
import java.util.function.Consumer;

/** Мелкие кирпичи экрана. */
final class Ui {
    static final int BG = 0xFF0B1016, CARD = 0xFF151D27, LINE = 0xFF243140, INK = 0xFFEAF1F7, DIM = 0xFF8C9BAB, ACC = 0xFF5CE0B8, MINE = 0xFF1B4A44, WARN = 0xFFFFB454, BAD = 0xFFFF6B6B;
    private static final int[] FACE = {0xFF3E7BFA, 0xFFB35CE0, 0xFFE0705C, 0xFF2FA37C, 0xFFD19A2E, 0xFF4BA3C7};
    static int dp(Context c, float v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }
    static GradientDrawable box(Context c, int col, float r) { GradientDrawable g = new GradientDrawable(); g.setColor(col); g.setCornerRadius(dp(c, r)); return g; }
    static Drawable tap(Context c, int col, float r) { return new RippleDrawable(android.content.res.ColorStateList.valueOf(0x33FFFFFF), box(c, col, r), box(c, -1, r)); }
    static TextView text(Context c, CharSequence s, float size, int col) { TextView t = new TextView(c); t.setText(s); t.setTextSize(size); t.setTextColor(col); return t; }
    static TextView bold(Context c, CharSequence s, float size) { TextView t = text(c, s, size, INK); t.setTypeface(Typeface.create("sans-serif-medium", 0)); return t; }
    static LinearLayout col(Context c) { LinearLayout l = new LinearLayout(c); l.setOrientation(LinearLayout.VERTICAL); return l; }
    static LinearLayout row(Context c) { LinearLayout l = new LinearLayout(c); l.setGravity(Gravity.CENTER_VERTICAL); return l; }
    static LinearLayout.LayoutParams lp(int w, int h, float weight) { return new LinearLayout.LayoutParams(w, h, weight); }
    static LinearLayout.LayoutParams wide(Context c, int top) { LinearLayout.LayoutParams p = lp(-1, -2, 0); p.topMargin = dp(c, top); return p; }
    static TextView button(Context c, String s, boolean main, Runnable r) { TextView b = text(c, s, 16, main ? 0xFF06241C : INK); b.setTypeface(Typeface.create("sans-serif-medium", 0)); b.setGravity(Gravity.CENTER); b.setPadding(dp(c, 16), dp(c, 14), dp(c, 16), dp(c, 14)); b.setBackground(tap(c, main ? ACC : 0xFF22303F, 14)); b.setOnClickListener(v -> r.run()); return b; }
    /** Значок рисуем сами: на всех телефонах одинаковый. */
    static View icon(Context c, int kind, int col, String say, Runnable r) { View v = new View(c) { final Paint p = new Paint(1); @Override protected void onDraw(Canvas k) { Ui.draw(k, p, (Integer) getTag(), col, getWidth() / 2f, getHeight() / 2f, dp(getContext(), 10)); } }; v.setTag(kind); v.setContentDescription(say); v.setBackground(new RippleDrawable(android.content.res.ColorStateList.valueOf(0x33FFFFFF), null, box(c, -1, 24))); v.setOnClickListener(x -> r.run()); v.setLayoutParams(lp(dp(c, 48), dp(c, 48), 0)); return v; }
    static final int BACK = 0, CALL = 1, MORE = 2, MIC = 3, SEND = 4, PHOTO = 5, PLUS = 6, GEAR = 7, STOP = 8, HANG = 9, PLAY = 10, PAUSE = 11, LOUD = 12, MUTE = 13, BIN = 14;
    static void draw(Canvas k, Paint p, int kind, int col, float x, float y, float s) {
        p.setColor(col); p.setStrokeWidth(s * .2f); p.setStrokeCap(Paint.Cap.ROUND); p.setStrokeJoin(Paint.Join.ROUND); p.setStyle(Paint.Style.STROKE); Path q = new Path();
        switch (kind) {
            case BACK: q.moveTo(x + s * .35f, y - s * .8f); q.lineTo(x - s * .45f, y); q.lineTo(x + s * .35f, y + s * .8f); k.drawPath(q, p); break;
            case MORE: p.setStyle(Paint.Style.FILL); for (int i = -1; i < 2; i++) k.drawCircle(x, y + i * s * .65f, s * .17f, p); break;
            case PLUS: k.drawLine(x - s * .8f, y, x + s * .8f, y, p); k.drawLine(x, y - s * .8f, x, y + s * .8f, p); break;
            case SEND: p.setStyle(Paint.Style.FILL_AND_STROKE); q.moveTo(x - s * .8f, y - s * .75f); q.lineTo(x + s, y); q.lineTo(x - s * .8f, y + s * .75f); q.lineTo(x - s * .5f, y); q.close(); k.drawPath(q, p); break;
            case PLAY: p.setStyle(Paint.Style.FILL_AND_STROKE); q.moveTo(x - s * .45f, y - s * .7f); q.lineTo(x + s * .7f, y); q.lineTo(x - s * .45f, y + s * .7f); q.close(); k.drawPath(q, p); break;
            case PAUSE: k.drawLine(x - s * .35f, y - s * .6f, x - s * .35f, y + s * .6f, p); k.drawLine(x + s * .35f, y - s * .6f, x + s * .35f, y + s * .6f, p); break;
            case STOP: p.setStyle(Paint.Style.FILL_AND_STROKE); k.drawRect(x - s * .5f, y - s * .5f, x + s * .5f, y + s * .5f, p); break;
            case MIC: case MUTE: k.drawRoundRect(x - s * .32f, y - s * .95f, x + s * .32f, y + s * .2f, s * .32f, s * .32f, p); k.drawArc(x - s * .65f, y - s * .6f, x + s * .65f, y + s * .6f, 15, 150, false, p); k.drawLine(x, y + s * .6f, x, y + s * .95f, p); if (kind == MUTE) k.drawLine(x - s * .85f, y - s * .85f, x + s * .85f, y + s * .85f, p); break;
            case PHOTO: k.drawRoundRect(x - s * .95f, y - s * .75f, x + s * .95f, y + s * .75f, s * .25f, s * .25f, p); k.drawCircle(x - s * .4f, y - s * .25f, s * .16f, p); q.moveTo(x - s * .8f, y + s * .6f); q.lineTo(x + s * .1f, y - s * .1f); q.lineTo(x + s * .8f, y + s * .6f); k.drawPath(q, p); break;
            case BIN: k.drawLine(x - s * .8f, y - s * .55f, x + s * .8f, y - s * .55f, p); k.drawLine(x - s * .25f, y - s * .85f, x + s * .25f, y - s * .85f, p); q.moveTo(x - s * .6f, y - s * .5f); q.lineTo(x - s * .5f, y + s * .9f); q.lineTo(x + s * .5f, y + s * .9f); q.lineTo(x + s * .6f, y - s * .5f); k.drawPath(q, p); break;
            case GEAR: for (int i = -1; i < 2; i++) { float d = i == 0 ? s * .3f : -s * .3f; k.drawLine(x - s * .9f, y + i * s * .6f, x + s * .9f, y + i * s * .6f, p); p.setStyle(Paint.Style.FILL); k.drawCircle(x + d, y + i * s * .6f, s * .24f, p); p.setStyle(Paint.Style.STROKE); } break;
            case LOUD: p.setStyle(Paint.Style.FILL_AND_STROKE); q.moveTo(x - s * .9f, y - s * .3f); q.lineTo(x - s * .5f, y - s * .3f); q.lineTo(x, y - s * .75f); q.lineTo(x, y + s * .75f); q.lineTo(x - s * .5f, y + s * .3f); q.lineTo(x - s * .9f, y + s * .3f); q.close(); k.drawPath(q, p); p.setStyle(Paint.Style.STROKE); k.drawArc(x - s * .3f, y - s * .45f, x + s * .6f, y + s * .45f, -50, 100, false, p); k.drawArc(x - s * .4f, y - s * .85f, x + s, y + s * .85f, -50, 100, false, p); break;
            case CALL: case HANG: k.save(); k.rotate(kind == HANG ? 135 : 0, x, y); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(s * .42f); p.setStrokeCap(Paint.Cap.BUTT); k.drawArc(x - s * .55f, y - s * 1.55f, x + s * 1.55f, y + s * .55f, 95, 80, false, p); p.setStrokeWidth(s * .62f); k.drawLine(x - s * .75f, y - s * .85f, x - s * .3f, y - s * .4f, p); k.drawLine(x + s * .4f, y + s * .3f, x + s * .85f, y + s * .75f, p); k.restore(); break;
        }
        p.setStyle(Paint.Style.FILL);
    }
    static View face(Context c, String name, String id, int size) { TextView t = bold(c, name.isEmpty() ? "?" : name.substring(0, name.offsetByCodePoints(0, 1)).toUpperCase(), size / 2.6f); t.setGravity(Gravity.CENTER); t.setBackground(box(c, FACE[Math.abs(id.hashCode() % FACE.length)], size / 2f)); t.setLayoutParams(lp(dp(c, size), dp(c, size), 0)); return t; }
    static void ask(Activity a, String title, String hint, String was, String ok, Consumer<String> r) { EditText e = new EditText(a); e.setHint(hint); e.setText(was); e.setSingleLine(); e.setFilters(new InputFilter[]{new InputFilter.LengthFilter(40)}); e.setSelection(e.length()); FrameLayout f = new FrameLayout(a); f.setPadding(dp(a, 20), dp(a, 8), dp(a, 20), 0); f.addView(e); AlertDialog d = new AlertDialog.Builder(a).setTitle(title).setView(f).setPositiveButton(ok, (x, k) -> { String s = e.getText().toString().trim(); if (!s.isEmpty()) r.accept(s); }).setNegativeButton("Отмена", null).create(); d.getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE); d.show(); e.requestFocus(); }
    static void sure(Activity a, String title, String text, String ok, Runnable r) { new AlertDialog.Builder(a).setTitle(title).setMessage(text).setPositiveButton(ok, (d, k) -> r.run()).setNegativeButton("Отмена", null).show(); }
}
