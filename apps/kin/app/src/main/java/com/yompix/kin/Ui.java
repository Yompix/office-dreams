package com.yompix.kin;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.*;
import android.graphics.drawable.*;
import android.view.*;
import android.widget.*;

/** Мелкие кирпичи экрана. */
final class Ui {
    static final int BG = 0xFF0B1016, CARD = 0xFF151D27, LINE = 0xFF243140, INK = 0xFFEAF1F7, DIM = 0xFF94A3B3, ACC = 0xFF5CE0B8, WARN = 0xFFFFB454, BAD = 0xFFFF8B8B;
    static int dp(Context c, float v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }
    static GradientDrawable box(Context c, int col, float r) { GradientDrawable g = new GradientDrawable(); g.setColor(col); g.setCornerRadius(dp(c, r)); return g; }
    static Drawable tap(Context c, int col, float r) { return new RippleDrawable(ColorStateList.valueOf(0x33FFFFFF), box(c, col, r), box(c, -1, r)); }
    static TextView text(Context c, CharSequence s, float size, int col) { TextView t = new TextView(c); t.setText(s); t.setTextSize(size); t.setTextColor(col); return t; }
    static TextView bold(Context c, CharSequence s, float size) { TextView t = text(c, s, size, INK); t.setTypeface(Typeface.create("sans-serif-medium", 0)); return t; }
    static LinearLayout col(Context c) { LinearLayout l = new LinearLayout(c); l.setOrientation(LinearLayout.VERTICAL); return l; }
    static LinearLayout row(Context c) { LinearLayout l = new LinearLayout(c); l.setGravity(Gravity.CENTER_VERTICAL); return l; }
    static LinearLayout.LayoutParams lp(int w, int h, float weight) { return new LinearLayout.LayoutParams(w, h, weight); }
    static LinearLayout.LayoutParams wide(Context c, int top) { LinearLayout.LayoutParams p = lp(-1, -2, 0); p.topMargin = dp(c, top); return p; }
    static TextView button(Context c, String s, boolean main, Runnable r) { TextView b = text(c, s, 16, main ? 0xFF06241C : INK); b.setTypeface(Typeface.create("sans-serif-medium", 0)); b.setGravity(Gravity.CENTER); b.setMinHeight(dp(c, 52)); b.setPadding(dp(c, 14), dp(c, 12), dp(c, 14), dp(c, 12)); b.setBackground(tap(c, main ? ACC : 0xFF22303F, 14)); b.setOnClickListener(v -> r.run()); return b; }
    static View back(Context c, Runnable r) { View v = new View(c) { final Paint p = new Paint(1); @Override protected void onDraw(Canvas k) { float x = getWidth() / 2f, y = getHeight() / 2f, s = dp(getContext(), 10); p.setColor(INK); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(s * .2f); p.setStrokeCap(Paint.Cap.ROUND); p.setStrokeJoin(Paint.Join.ROUND); Path q = new Path(); q.moveTo(x + s * .35f, y - s * .8f); q.lineTo(x - s * .45f, y); q.lineTo(x + s * .35f, y + s * .8f); k.drawPath(q, p); } }; v.setContentDescription("Назад"); v.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33FFFFFF), null, box(c, -1, 24))); v.setOnClickListener(x -> r.run()); v.setLayoutParams(lp(dp(c, 48), dp(c, 48), 0)); return v; }
    static ProgressBar bar(Context c) { ProgressBar b = new ProgressBar(c, null, android.R.attr.progressBarStyleHorizontal); b.setMax(1000); b.setProgressTintList(ColorStateList.valueOf(ACC)); b.setProgressBackgroundTintList(ColorStateList.valueOf(0xFF3A4A5C)); return b; }
}
