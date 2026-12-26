#!/usr/bin/env python3
"""Музыка игры — своя, вся синтезируется здесь (numpy). Всё считается по кругу, поэтому петля без шва.
   python3 tools/music.py  → web/snd/{station,night,sea}.mp3 (по 0.2 с запаса с краёв, см. audio.js)"""
import numpy as np, subprocess, os, sys
from concurrent.futures import ProcessPoolExecutor
SR = 32000; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web', 'snd'); PAD = .2
def hz(n): return 440 * 2 ** ((n - 69) / 12)
class Tape:
    def __init__(s, sec, seed): s.n = int(sec * SR); s.dry = np.zeros((2, s.n)); s.wet = np.zeros((2, s.n)); s.r = np.random.default_rng(seed)
    def put(s, x, t, g=1, pan=0, wet=.3):
        i = (int(t * SR) + np.arange(len(x))) % s.n; l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        for c, k in ((0, l), (1, r)): np.add.at(s.dry[c], i, x * g * k * (1 - wet)); np.add.at(s.wet[c], i, x * g * k * wet)
    def filt(s, x, lo, hi, sh=2):  # круговой фильтр в частотах
        f = np.fft.rfftfreq(x.shape[-1], 1 / SR); H = 1 / (1 + (f / hi) ** (2 * sh)) * (1 - 1 / (1 + (f / max(lo, 1)) ** (2 * sh))); return np.fft.irfft(np.fft.rfft(x) * H, x.shape[-1])
    def reverb(s, sec, damp):
        n = min(s.n, int(sec * SR)); t = np.arange(n) / SR; o = np.zeros_like(s.wet)
        for c in (0, 1): h = np.zeros(s.n); h[:n] = s.r.standard_normal(n) * np.exp(-t * 6.9 / sec) * np.minimum(1, t / .02); h = s.filt(h, 120, damp, 1); h /= np.sqrt((h ** 2).sum()); o[c] = np.fft.irfft(np.fft.rfft(s.wet[c]) * np.fft.rfft(h), s.n)
        return o
    def wobble(s, x, depth, cyc):  # плавающая лента: целое число колебаний на петлю
        p = np.arange(s.n); u = p / s.n * 2 * np.pi; d = depth * SR * (np.sin(u * cyc) + .5 * np.sin(u * (cyc * 3 + 1) + 1)); q = p + d; i = np.floor(q).astype(int); f = q - i
        return np.stack([c[i % s.n] * (1 - f) + c[(i + 1) % s.n] * f for c in x])
def piano(n, d, r, soft=1):
    t = np.arange(int(d * SR)) / SR; f = hz(n); y = np.zeros_like(t)
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk < SR * .45: y += np.sin(2 * np.pi * fk * t + r.random() * 6) / k ** (1.4 + soft * .6) * np.exp(-t * (1.1 + k * .55 + f / 500))
    y += .1 * r.standard_normal(len(t)) * np.exp(-t * 90); return y * np.minimum(1, t / .006) * np.minimum(1, (d - t) / .08)
def reed(n, d, r, bright=5):  # старая гармошка: две чуть расстроенные планки
    t = np.arange(int(d * SR)) / SR; f = hz(n); y = 0; tr = 1 + .12 * np.sin(2 * np.pi * 4.6 * t + r.random() * 6)
    for det in (-.0035, .0035):
        for k in range(1, bright * 2, 1): y = y + np.sin(2 * np.pi * f * (1 + det) * k * t + r.random() * 6) / k ** 1.25 * np.exp(-((k - 2.5) / bright) ** 2)
    return y * tr * np.minimum(1, t / .09) * np.minimum(1, (d - t) / .16) * .5
def pad(n, d, r):
    t = np.arange(int(d * SR)) / SR; y = 0
    for det in (-.004, 0, .005):
        for k in (1, 2, 3, 4): y = y + np.sin(2 * np.pi * hz(n) * (1 + det) * k * t + r.random() * 6) / k ** 2
    return y * np.minimum(1, t / (d * .3)) * np.minimum(1, (d - t) / (d * .3)) / 3
def bass(n, d):
    t = np.arange(int(d * SR)) / SR; return (np.sin(2 * np.pi * hz(n) * t) + .25 * np.sin(4 * np.pi * hz(n) * t)) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .1) * np.exp(-t * .5)
def thud(r, f=62, d=.22):  # колесо на стыке
    t = np.arange(int(d * SR)) / SR; return np.sin(2 * np.pi * (f * t + 1.6 * (1 - np.exp(-t * 40)))) * np.exp(-t * 20) + .22 * r.standard_normal(len(t)) * np.exp(-t * 70)
def puff(r, d=.16, k=26):
    t = np.arange(int(d * SR)) / SR; x = r.standard_normal(len(t)); x = np.diff(x, prepend=0); return x * np.exp(-t * k) * np.minimum(1, t / .01)
def box(n, r, d=2.6):
    t = np.arange(int(d * SR)) / SR; f = hz(n); return sum(np.sin(2 * np.pi * f * m * t) * a * np.exp(-t * q) for m, a, q in ((1, 1, 1.6), (2.76, .4, 4), (5.4, .2, 9))) * np.minimum(1, t / .002)
def crackle(T, amount):
    x = np.zeros(T.n); i = T.r.integers(0, T.n, int(T.n / SR * amount)); x[i] = T.r.standard_normal(len(i)) ** 3; return T.filt(x, 700, 6000, 1)
def finish(T, name, x, hum=.0):
    x = x - x.mean(1, keepdims=True); x = np.tanh(x / np.sqrt((x ** 2).mean()) * .16 * 1.15); k = int(PAD * SR); x = np.concatenate([x[:, -k:], x, x[:, :k]], 1); rms = 20 * np.log10(np.sqrt((x ** 2).mean())); pk = np.abs(x).max()
    os.makedirs(OUT, exist_ok=True); p = f'{OUT}/{name}.mp3'; q = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libmp3lame', '-b:a', '96k', p], stdin=subprocess.PIPE); q.communicate(x.T.astype('<f4').tobytes()); return f'{name}: петля {T.n / SR:.3f} с, rms {rms:.1f} дБ, пик {pk:.2f}, {os.path.getsize(p) // 1024} КБ'
# тема: четыре аккорда по кругу и мелодия, которая каждый раз не доезжает до тоники
CH = [(38, [53, 57, 60, 64]), (34, [53, 57, 58, 62]), (31, [53, 55, 58, 62]), (33, [52, 55, 58, 61])]
MEL = [(0, 69, 1.5), (1.5, 72, .5), (2, 70, 1), (3, 69, 1), (4, 65, 3), (8, 67, 1.5), (9.5, 70, .5), (10, 69, 1), (11, 67, 1), (12, 64, 3.4)]
def station():
    b = 60 / 76; T = Tape(b * 64, 5); r = T.r
    for bar in range(16):
        t = bar * 4 * b; root, ch = CH[bar % 4]
        for q in (0, 2):
            for k, (o, g) in enumerate(((0, 1), (.27, .72))): T.put(thud(r, 60 - k * 6), t + (q + o) * b, .95 * g, -.1 + .2 * k, .12)
        for q in range(8): T.put(puff(r), t + (q * .5 + (.09 if q % 2 else 0)) * b, .16 * (1 if q % 2 else .5), .25, .25)
        T.put(bass(root, 1.8 * b), t, .55, 0, .04); T.put(bass(root + (7 if bar % 2 else 0), 1.4 * b), t + 2.27 * b, .4, 0, .04)
        for i, q in enumerate((0, .75, 1.5, 2, 2.75, 3.5)):
            if bar >= 0: T.put(piano(ch[(i * (3 if bar % 8 > 3 else 1)) % 4] + (12 if i == 4 else 0), 2.4, r), t + q * b + r.random() * .02, .3 * (.75 + .25 * r.random()), -.25, .38)
        for n in ch[:3]: T.put(pad(n, 4.4 * b, r), t, .07, .2, .6)
        if bar in (3, 7, 11, 15): T.put(box(81 + (bar % 8 == 7) * 3, r), t + 3 * b, .09, .5, .7)
    for rep, off in ((1, 16), (3, 48)):
        for q, n, d in MEL: T.put(reed(n - (0 if rep == 1 else 12), d * b * .98, r), (off + q) * b, .2 if rep == 1 else .24, .12, .42)
    x = T.wobble(T.dry + 1.1 * T.reverb(2.6, 3200), .0011, 21); x = np.stack([T.filt(c, 32, 5200, 1) for c in x]); x += .045 * crackle(T, 9) + .006 * T.filt(r.standard_normal(T.n), 200, 3000); return finish(T, 'station', x)
def night():
    T = Tape(72, 9); r = T.r; u = np.arange(T.n) / T.n * 2 * np.pi
    d = sum(np.sin(u * round(hz(n) * 72 + e)) * a * (1 + .5 * np.sin(u * c + e)) for n, a, c, e in ((26, 1, 3, 0), (26, .8, 5, 7), (33, .5, 4, 3), (38, .32, 7, 11), (39, .13, 2, 5), (45, .12, 9, 2)))
    T.dry += d * .3; w = T.filt(r.standard_normal(T.n), 180, 700) * (1 + .8 * np.sin(u * 5) * np.sin(u * 2)); T.wet += np.stack([w, np.roll(w, 900)]) * 1.0
    for i in range(24):
        for o, g in ((0, 1), (.34, .7)): T.put(thud(r, 48), i * 3 + o, .55 * g, 0, .3)
    for t, n in ((4, 74), (5.2, 77), (7.6, 75), (17, 74), (18.1, 70), (31, 81), (32.3, 77), (33.5, 75), (34.7, 74), (47, 69), (49, 70), (58, 86), (59.2, 81), (60.4, 75)): T.put(box(n, r, 4), t, .2, r.random() * 1.2 - .6, .75)
    for t, n in ((11, 50), (25, 51), (40, 49), (54, 50), (66, 51)): T.put(reed(n, 5, r, 3), t, .1, -.3, .7)
    for t in (14.5, 37.2, 63): T.put(piano(26, 6, r), t, .9, 0, .6); T.put(piano(27, 6, r), t + .03, .5, .3, .6)
    x = T.wobble(T.dry + 1.3 * T.reverb(4.5, 1900), .0016, 17); x = np.stack([T.filt(c, 28, 3800, 1) for c in x]) + .02 * crackle(T, 4); return finish(T, 'night', x)
def sea():
    b = 60 / 66; T = Tape(b * 48, 3); r = T.r; ch = [(29, [57, 60, 65, 69]), (36, [55, 60, 64, 67]), (38, [57, 60, 62, 65]), (34, [58, 62, 65, 69])]
    for bar in range(12):
        t = bar * 4 * b; root, c = ch[bar % 4]
        for i in range(8): T.put(piano(c[(0, 1, 2, 3, 2, 1, 3, 2)[i]] + (12 if i in (3, 6) else 0), 3, r), t + i * .5 * b + r.random() * .015, .28, -.2, .4)
        T.put(bass(root + 12 * (root < 30), 3.6 * b), t, .42, 0, .05)
        for n in c: T.put(pad(n, 4.8 * b, r), t - .2, .1, .25, .6)
        for o, g in ((0, 1), (.25, .7)): T.put(thud(r, 58), t + o * b, .4 * g, 0, .2)
    for q, n, d in ((16, 72, 1.5), (17.5, 74, .5), (18, 72, 1), (19, 69, 1), (20, 67, 3.5), (24, 69, 1.5), (25.5, 72, .5), (26, 70, 1), (27, 69, 1), (28, 65, 3.6), (32, 77, 2), (34, 76, 1), (35, 72, 1), (36, 74, 3.4), (40, 72, 1.5), (41.5, 69, .5), (42, 70, 1), (43, 67, 1), (44, 65, 3.8)): T.put(reed(n, d * b, r), q * b, .2, .15, .45)
    u = np.arange(T.n) / T.n * 2 * np.pi; w = T.filt(r.standard_normal(T.n), 250, 1500, 1) * (.5 + .5 * np.sin(u * 6)) ** 2; T.wet += np.stack([w, np.roll(w, 3000)]) * .35
    x = T.wobble(T.dry + 1.1 * T.reverb(3.4, 3600), .0009, 13); return finish(T, 'sea', np.stack([T.filt(c, 32, 6000, 1) for c in x]))
if __name__ == '__main__':
    with ProcessPoolExecutor(3) as ex: print('\n'.join(f.result() for f in [ex.submit(station), ex.submit(night), ex.submit(sea)]))
