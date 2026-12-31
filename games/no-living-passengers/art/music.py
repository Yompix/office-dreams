#!/usr/bin/env python3
"""Музыка игры: темы и аранжировки свои, играют записи настоящих инструментов (VSCO 2 Community Edition, CC0 1.0).
   git clone --depth 1 https://github.com/sgossner/VSCO-2-CE  → VSCO=папка python3 -I art/music.py [тема …] → godot/snd/*.ogg
   Всё считается по кругу, поэтому петля без шва. Тема одна на всю игру: мотив Норы «ля – до – си♭ – ля – фа» (его же играет пианино в ресторане)."""
import numpy as np, subprocess, os, sys, re, glob, pickle
from concurrent.futures import ProcessPoolExecutor
SR = 44100; HERE = os.path.dirname(os.path.abspath(__file__)); V = os.environ.get('VSCO', 'VSCO-2-CE'); OUT = os.environ.get('OUT', HERE + '/../godot/snd')
I = {  # имя: (папка, тихий слой, громкий слой, самая низкая и высокая нота инструмента)
 'piano': ('Keys/Upright Nr1/*', '_pp_', '_mf_', 21, 108), 'pianof': ('Keys/Upright Nr1/*', '_mf_', '_f_', 21, 108),
 'bass': ('Strings/Solo Contrabass/Pizz/*', '_v1_', '_v3_', 22, 60), 'basso': ('Strings/Solo Contrabass/SusVib/*', '_v1_', '_v3_', 22, 60),
 'cello': ('Strings/Cello Section/susvib/*', '_v1_', '_v3_', 34, 80), 'cspic': ('Strings/Cello Section/spic/*', '_v1_', '_v2_', 34, 80), 'cpizz': ('Strings/Cello Section/pizzT/*', '_v1_', '_v2_', 34, 80), 'ctrem': ('Strings/Cello Section/trem/*', '_v1_', '_v2_', 34, 80),
 'violin': ('Strings/Solo Violin/Arco Vib/*', '_p.', '_f.', 54, 100), 'vtrem': ('Strings/Violin Section/Trem/*', '_v1', '_v2', 54, 100), 'pizz': ('Strings/Viola Section/pizz/*', '_v1_', '_v2_', 46, 90),
 'clar': ('Woodwinds/Clarinet/susLong/*', '_v1_', '_v2_', 48, 92), 'clars': ('Woodwinds/Clarinet/stac/*', '_v1_', '_v2_', 48, 92), 'bsn': ('Woodwinds/Bassoon/vib/*', '_v1_', '_v2_', 33, 74), 'bsns': ('Woodwinds/Bassoon/stac/*', '_v1_', '_v2_', 33, 74),
 'btrem': ('Strings/Solo Contrabass/Trem/*', '_v1', '_v2', 22, 60),
 'tuba': ('Brass/Tuba/stac/*', '_v1_', '_v2_', 26, 60), 'mute': ('Brass/Trumpet/harmonM-sus/*', '_v1_', '_v3_', 52, 88), 'harp': ('Strings/Harp/*', '_m', '_m', 23, 104)}
NN = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def wav(p):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-'], stdin=subprocess.DEVNULL, capture_output=True, check=True).stdout, 'f4').astype('f8')
    pk = np.abs(x).max() + 1e-9; i = int(np.argmax(np.abs(x) > pk * .03)); x = x[max(0, i - 90):].copy(); x[:60] *= np.linspace(0, 1, 60); return x
def pitch(x, pc, lo, hi):  # в именах файлов октава у каждого инструмента своя: слушаем сами
    a = x[int(.12 * SR):int(.12 * SR) + 16384]; a = a * np.hanning(len(a)); n = 1 << 17; F = np.abs(np.fft.rfft(a, n)); best = (-1, 60, 0)
    for m in range(pc, 109, 12):
        if m < lo - 7 or m > hi + 7: continue
        for c in (-30, -20, -10, 0, 10, 20, 30):
            f = 440 * 2 ** ((m - 69 + c / 100) / 12); k = np.arange(1, 9) * f * n / SR; k = k[k < len(F) - 2].astype(int); h = (np.arange(1, 13, 2) * .5 * f * n / SR).astype(int); s = sum(np.log1p(F[k] / F.max() * 60) / np.arange(1, len(k) + 1) ** .3) - .85 * sum(np.log1p(F[h[h < len(F)]] / F.max() * 60) / np.arange(1, 1 + (h < len(F)).sum()) ** .3)
            if s > best[0]: best = (s, m, c)
    return best[1] + best[2] / 100
BANK = {}
def bank(n):
    if n in BANK: return BANK[n]
    d, q, l, lo, hi = I[n]; B = {}; cf = f'{V}/.{n}.pkl'
    if os.path.exists(cf): BANK[n] = pickle.load(open(cf, 'rb')); return BANK[n]
    for p in sorted(glob.glob(f'{V}/{d}.wav')):
        b = os.path.basename(p); lay = 1 if l in b else 0 if q in b else -1
        if q == l and lay == 1: lay = 0
        g = re.search(r'_([A-G])(#?)(-?\d)', b)
        if lay < 0 or not g: continue
        x = wav(p); w = NN[g[1]] + bool(g[2]) + 12 * int(g[3]); m = pitch(x, w % 12, lo, hi); B.setdefault(lay, []).append((m, w, x / (np.sqrt((x[:SR // 2] ** 2).mean()) + 1e-9) * .1))
    if not B: sys.exit(f'нет записей: {n} ({V}/{d})')
    o = 12 * round(float(np.median([m - w for L in B.values() for m, w, _ in L])) / 12); B = {k: [(w + o + ((m - w + 6) % 12 - 6), x) for m, w, x in L] for k, L in B.items()} # октава по большинству, центы — на слух
    if 1 not in B: B[1] = B[0]
    if 0 not in B: B[0] = B[1]
    pickle.dump(B, open(cf, 'wb')); BANK[n] = B; return B
HITS = {}
def hit(pat, r):
    if pat not in HITS:
        L = sorted(glob.glob(f'{V}/VSCO 1 Percussion/**/{os.path.basename(pat)}', recursive=True)) or sorted(glob.glob(f'{V}/Percussion/{os.path.basename(pat)}')); HITS[pat] = [wav(p) for p in L]; HITS[pat] = [x / (np.abs(x).max() + 1e-9) * .5 for x in HITS[pat]]
        if not L: sys.exit('нет ударных: ' + pat)
    return HITS[pat][r.integers(len(HITS[pat]))]
class Tape:
    """круг длиной beats долей; темп чуть дышит (rub), каждая нота чуть мимо сетки, как у живых людей"""
    def __init__(s, beats, bpm, seed, rub=.012, cyc=4):
        s.b = 60 / bpm; s.beats = beats; s.n = int(beats * s.b * SR); s.dry = np.zeros((2, s.n)); s.wet = np.zeros((2, s.n)); s.r = np.random.default_rng(seed); s.rub = rub; s.cyc = cyc; s.last = {}; s.lev = {}
    def at(s, q): return (q + s.rub * s.beats / s.cyc * np.sin(2 * np.pi * q / s.beats * s.cyc) / np.pi) * s.b
    def put(s, x, t, g=1, pan=0, wet=.3):
        i = (int(round(t * SR)) + np.arange(len(x))) % s.n; l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        for c, k in ((0, l), (1, r)): np.add.at(s.dry[c], i, x * g * k * (1 - wet)); np.add.at(s.wet[c], i, x * g * k * wet)
    def note(s, ins, m, q, d, v=.5, g=1, pan=0, wet=.3, late=0, slide=0, att=.012, rel=.12):
        """v — сила: от неё и громкость, и тембр (тихая и громкая запись)"""
        r = s.r; v = np.clip(v * (1 + r.normal(0, .07)), .05, 1); B = bank(ins); L = B[1 if v > .55 else 0]; ds = min(abs(x[0] - m) for x in L); C = [x for x in L if abs(x[0] - m) < ds + .9]; k = s.last.get((ins, m), -1) + 1; s.last[(ins, m)] = k; m0, x = C[(k + r.integers(2)) % len(C)]
        t0 = s.at(q) + r.normal(0, .007) + late; sec = max(.05, s.at(q + d) - s.at(q)); n = int((sec + rel) * SR); st = 2 ** ((m - m0 + r.normal(0, .035)) / 12); u = np.arange(n) / SR; c = np.full(n, st)
        if slide: c = c * 2 ** (slide * np.exp(-u / .07) / 12) # подъезд к ноте
        p = np.cumsum(c); p -= p[0]; ln = len(x) - 2
        if p[-1] > ln: # запись короче ноты: середина повторяется с перекрытием
            if ln > SR * 1.2 and ins in ('cello', 'basso', 'violin', 'clar', 'bsn', 'mute', 'ctrem', 'vtrem', 'btrem'):
                a, e = int(ln * .35), int(ln * .8); w = int((e - a) * .3); y = [x[:e]]; seg = x[a:e].copy(); fi = np.linspace(0, 1, w)
                while sum(map(len, y)) < p[-1] + SR: y[-1] = y[-1].copy(); y[-1][-w:] = y[-1][-w:] * np.sqrt(1 - fi) + seg[:w] * np.sqrt(fi); y.append(seg[w:])
                x = np.concatenate(y); ln = len(x) - 2
            else: n = int(np.searchsorted(p, ln)); p = p[:n]; u = u[:n]
        i = p.astype(int); f = p - i; y = x[i] * (1 - f) + x[i + 1] * f; y = y * np.minimum(1, u / att + .02) * np.clip((n / SR - u) / rel, 0, 1) ** 1.3
        s.put(y, t0, g * (.25 + .95 * v), pan, wet)
        k = '%s%+d' % (ins, round(g * 100)); e = s.lev.setdefault(k, [0, 0]); e[0] += float((y ** 2).sum()) * (g * (.25 + .95 * v)) ** 2; e[1] += len(y)
    def hit(s, pat, q, g=.5, pan=0, wet=.3, late=0, cut=0, rate=1):
        x = hit(pat, s.r); 
        if rate != 1: i = np.arange(0, len(x) - 2, rate); x = np.interp(i, np.arange(len(x)), x)
        if cut: k = min(len(x), int(cut * SR)); x = x[:k] * np.linspace(1, 0, k) ** .7
        s.put(x, s.at(q) + s.r.normal(0, .005) + late, g * (1 + s.r.normal(0, .1)), pan, wet)
    def mel(s, ins, L, off=0, up=0, v=.55, g=1, pan=0, wet=.35, late=.012, leg=1.04, **k):
        """мелодия: (доля, нота, длина[, сила]); фраза дышит — к середине громче, к концу тише"""
        T0, T1 = L[0][0], L[-1][0] + L[-1][2]
        for i, e in enumerate(L):
            q, m, d = e[:3]; w = np.sin(np.pi * np.clip((q - T0 + .7) / (T1 - T0 + .7), 0, 1)); vv = (e[3] if len(e) > 3 else v) * (.78 + .34 * w); s.note(ins, m + up, off + q, d * (leg if d < 2.5 else .94), vv, g, pan, wet, late, slide=-.35 if d >= 1.5 and ins in ('violin', 'cello') and s.r.random() < .6 else 0, att=.05 if ins in ('cello', 'violin') else .02, rel=.16 if ins in ('cello', 'violin', 'clar', 'bsn', 'mute') else .1, **k)
    def filt(s, x, lo, hi, sh=1):
        f = np.fft.rfftfreq(x.shape[-1], 1 / SR); H = 1 / (1 + (f / hi) ** (2 * sh)) * (1 - 1 / (1 + (f / max(lo, 1)) ** (2 * sh))); return np.fft.irfft(np.fft.rfft(x) * H, x.shape[-1])
    def room(s, sec, damp, pre=.012):
        n = min(s.n, int(sec * SR)); t = np.arange(n) / SR; o = np.zeros_like(s.wet)
        for c in (0, 1):
            h = np.zeros(s.n); h[:n] = s.r.standard_normal(n) * np.exp(-t * 6.9 / sec) * np.minimum(1, t / .015); h = s.filt(h, 140, damp)
            for k in range(7): h[int((pre + s.r.random() * .05) * SR)] += s.r.normal(0, 1) * 6 / (k + 2) # первые отражения от стен
            h /= np.sqrt((h ** 2).sum()); o[c] = np.fft.irfft(np.fft.rfft(s.wet[c]) * np.fft.rfft(h), s.n)
        return o
    def out(s, name, sec=1.9, damp=3600, wet=.9, lo=34, hi=9500, rms=.105):
        x = s.dry + wet * s.room(sec, damp); x = np.stack([s.filt(c, lo, hi) for c in x]); x *= rms / np.sqrt((x ** 2).mean()); x = np.tanh(x * 1.1) / 1.1; pk = np.abs(x).max(); x *= min(1, .93 / pk); os.makedirs(OUT, exist_ok=True); p = f'{OUT}/{name}.ogg'
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '2.2', p], input=x.T.astype('f4').tobytes(), check=True); return f'{name}: {s.n / SR:.1f} с, пик {pk:.2f}, {os.path.getsize(p) // 1024} КБ | ' + ' '.join('%s %.0f' % (k, 10 * np.log10(e / n + 1e-12)) for k, (e, n) in s.lev.items())
def ch(s, ins, ns, q, d, v, g, pan=0, wet=.3, roll=.006, **k):
    for i, n in enumerate(ns): s.note(ins, n, q, d, v * (1 - .04 * i), g, pan, wet, late=i * roll + s.r.random() * .004, **k)
# ---------- тема Норы: 16 тактов по три доли, ре минор
A = [(0, 69, 1), (1, 72, 1), (2, 70, 1), (3, 69, 2), (5, 65, 1), (6, 67, 1), (7, 70, 1), (8, 69, 1), (9, 67, 2.8), (12, 64, 1), (13, 67, 1), (14, 70, 1), (15, 69, 1.5), (16.5, 67, .5), (17, 64, 1), (18, 65, 2.6), (21, 62, 1.6), (23, 65, .5), (23.5, 67, .5)]
B_ = [(24, 65, 1), (25, 70, 1), (26, 74, 1), (27, 72, 2), (29, 69, 1), (30, 70, 1), (31, 74, .5), (31.5, 72, .5), (32, 70, 1), (33, 69, 2.7), (36, 70, 1.5), (37.5, 67, .5), (38, 63, 1), (39, 64, 1), (40, 73, 1), (41, 76, 1), (42, 74, 3.4)]
H3 = [(38, [62, 65, 69]), (45, [62, 65, 69]), (43, [62, 67, 70]), (38, [62, 67, 70]), (45, [61, 64, 67]), (40, [61, 64, 67]), (38, [62, 65, 69]), (41, [62, 65, 69]), (46, [62, 65, 70]), (41, [60, 65, 69]), (43, [58, 62, 67]), (45, [57, 62, 65]), (39, [58, 63, 67]), (45, [57, 61, 67]), (38, [57, 62, 65]), (45, [57, 61, 64])]
def menu():  # вальс вокзального оркестрика: контрабас, пианино, кларнет, потом скрипка и виолончель
    T = Tape(144, 116, 11, .014, 6); r = T.r
    for rep in range(3):
        for i, (b, c) in enumerate(H3):
            q = rep * 48 + i * 3; T.note('bass', b if b > 39 else b, q, 1.6, .62 if i % 4 == 0 else .5, .95, -.08, .16)
            if rep == 1 and i % 2: T.note('bass', b + (7 if i % 4 == 1 else 5), q + 2, .8, .4, .6, -.08, .16)
            for k in (1, 2): ch(T, "piano", c, q + k, .55, .42 - .06 * (k == 2), .52, -.34, .26, late0(r))
            if rep > 0 and i % 4 == 3: T.hit('varMetal/triangle/triangle*_hit_p*.wav', q + 2, .035, .5, .6)
            if rep == 2: T.hit('drums/snare/snare1_pp*_*.wav', q + 1, .045, .22, .3, cut=.2); T.hit('drums/snare/snare1_pp*_*.wav', q + 2, .035, .22, .3, cut=.2)
            if rep == 2: T.hit('drums/bass/bdrum_muted_pp*.wav', q, .22, 0, .2)
    T.mel('clar', A + B_, 0, 0, .5, .72, .2)
    T.mel('violin', A + B_, 48, 12, .45, .5, .34, .42)
    T.mel('clar', [(3, 65, 2.8), (9, 62, 2.6), (15, 61, 2.6), (21, 57, 2.6), (27, 65, 2.8), (33, 60, 2.6), (39, 55, 2.6), (45, 61, 2.5)], 48, 0, .36, .42, -.1, .42)
    T.mel('cello', A + B_, 96, -12, .55, .72, .12, .36); T.mel('violin', A[:8] + B_, 96, 12, .4, .36, .4, .5)
    for q in (46.5, 94.5): T.mel('clars', [(0, 64, .3), (.5, 67, .3), (1, 68, .3)], q, 0, .5, .5, .2)
    return T.out('menu', 1.7, 3800)
def late0(r): return .007 + r.random() * .006
C4 = [(38, [62, 65, 69]), (38, [62, 65, 70]), (43, [62, 65, 70]), (45, [61, 64, 67]), (34, [62, 65, 70]), (41, [60, 65, 69]), (40, [62, 67, 70]), (45, [61, 64, 67])]
def st0():  # Винтерхольм: поезд дёргает, контрабас ходит, кларнет насмехается
    T = Tape(128, 104, 21, .006, 4); r = T.r; sw = .17
    for bar in range(32):
        q = bar * 4; b, c = C4[bar % 8]; nx = C4[(bar + 1) % 8][0]; sec = bar // 8
        w = [b, b + (3 if bar % 8 in (0, 1, 6) else 4), b + 7, nx + (1 if nx < b + 7 else -1)]
        for k in range(4): T.note('bass', w[k] if w[k] < 53 else w[k] - 12, q + k, .92, .62 - .1 * (k % 2), .9, -.06, .14)
        if sec != 3:
            for k in (1, 3): T.hit('drums/snare/snare1_pp*_*.wav', q + k, .11, .2, .22, cut=.16)
            for k in range(4): T.hit("varWood/Camo's Shaker/shake*.wav", q + k + .5 + sw, .1, .4, .2, cut=.12)
        T.hit('drums/bass/bdrum_muted_p*.wav', q, .3, 0, .15); T.hit('drums/bass/bdrum_muted_pp*.wav', q + .5 + sw, .22, 0, .15)
        for k in ((1.5 + sw, 3) if bar % 2 else (1, 2.5 + sw)): ch(T, 'piano', c, q + k, .3, .5, .48, -.36, .22)
        if sec == 3 and bar % 2 == 0: ch(T, 'pianof', [c[0] - 12, c[2] - 12], q, 1.4, .4, .3, -.36, .3)
    R = [(0, 69, .4), (.67, 72, .3), (1, 70, .4), (2, 69, .4), (2.67, 65, .3), (3, 62, .7)]
    for o, u in ((0, 0), (4, 0), (8, 1), (12, 0), (16, 1), (20, 0), (24, 1)): T.mel('clars', [(q, m + (0 if u == 0 else (-2 if m > 69 else 0)), d) for q, m, d in R], o, 0, .55, .62, .18, .28)
    T.mel('clar', [(28, 64, .6), (28.67, 67, .3), (29, 70, 1), (30, 69, .6), (30.67, 67, .3), (31, 64, .9)], 0, 0, .5, .6, .18)
    M = [(0, 69, 1.5), (1.67, 72, .33), (2, 70, 1), (3, 69, 1), (4, 65, 2.8), (8, 67, 1.5), (9.67, 70, .33), (10, 69, 1), (11, 67, 1), (12, 64, 2.6), (15, 61, .9), (16, 62, 1.5), (17.67, 65, .33), (18, 70, 1), (19, 74, 1), (20, 72, 2), (22, 69, 1.6), (24, 70, 1), (25, 67, .67), (25.67, 65, .33), (26, 64, 1), (27, 67, .9), (28, 69, 3)]
    T.mel('mute', M, 32, 0, .42, .5, .3, .34); T.mel('clar', M, 64, 0, .5, .66, .16, .34); T.mel('violin', [(4, 77, 3), (12, 76, 3), (20, 77, 3), (28, 73, 3)], 64, 0, .3, .3, .45, .5)
    T.mel('cello', M, 96, -12, .5, .7, .1, .36)
    for o in (99, 107, 115): T.mel('clars', [(0, 74, .3), (.33, 77, .3), (.67, 74, .3)], o + 1, 0, .4, .4, .3)
    return T.out('st0', 1.3, 4000)
def st1():  # Рудник: туба и молот, фагот бормочет
    T = Tape(96, 76, 31, .008, 3); r = T.r; H = [(38, [57, 62, 65]), (38, [57, 62, 65]), (34, [58, 62, 65]), (33, [57, 61, 64]), (38, [57, 62, 65]), (31, [58, 62, 67]), (39, [58, 63, 67]), (33, [57, 61, 67])]
    for bar in range(24):
        q = bar * 4; b, c = H[bar % 8]
        T.note('tuba', b, q, .5, .6, .85, -.1, .25); T.note('tuba', b + (7 if b < 38 else -5), q + 2, .45, .5, .75, -.1, .25)
        for k in (1, 3): ch(T, 'cpizz', c, q + k, .5, .45, .36, .25, .25)
        T.hit('varMetal/various/brake_m*.wav', q + 1, .075, .5, .55, rate=.8); T.hit('drums/bass/bdrum_p_1.wav', q, .3, 0, .3)
        if bar % 2: T.hit('varMetal/various/brake_m*.wav', q + 3.5, .045, .5, .6, rate=.8)
        for k in range(8): T.hit('varWood/log_drum/slitdrum1_ppp*.wav', q + k * .5, .07 + .05 * (k % 4 == 0), -.45, .3)
        if bar % 4 == 3: T.hit('drums/bass/bdrum_mp*.wav', q + 3, .24, 0, .35); T.hit('drums/bass/bdrum_mp*.wav', q + 3.5, .28, 0, .35)
    M = [(0, 57, 1), (1, 60, .5), (1.5, 58, .5), (2, 57, 1), (3, 53, 1), (4, 50, 2.5), (7, 53, .5), (7.5, 55, .5), (8, 58, 1), (9, 57, .5), (9.5, 55, .5), (10, 53, 1), (11, 50, 1), (12, 52, 1.5), (13.5, 49, .5), (14, 45, 1.8), (16, 57, 1), (17, 60, .5), (17.5, 58, .5), (18, 57, 1), (19, 62, 1), (20, 58, 2.5), (23, 55, .9), (24, 58, 1), (25, 55, .5), (25.5, 51, .5), (26, 55, 1), (27, 58, 1), (28, 57, 1.5), (29.5, 55, .5), (30, 52, 1.8)]
    T.mel('bsn', M, 0, 0, .55, .85, .12, .3); T.mel('bsn', M, 64, 0, .6, .7, .12, .3); T.mel('cello', M, 64, 12, .5, .5, .3, .4)
    T.mel('mute', [(0, 69, 2.6), (3, 72, .9), (4, 70, 3.4), (8, 69, 2), (10, 67, 2), (12, 64, 3.6), (16, 65, 2.6), (19, 69, .9), (20, 67, 3.4), (24, 70, 2), (26, 67, 2), (28, 69, 3.4)], 32, 0, .42, .5, .3, .45)
    for q in range(32, 64, 4): T.mel('bsns', [(2.5, 50, .3), (3, 53, .3), (3.5, 52, .3)], q, 0, .45, .5, .05)
    return T.out('st1', 2.2, 2800)
def st2():  # Тальвальд: лесной вальс, всё щиплют и крадутся
    T = Tape(96, 100, 41, .016, 4); r = T.r; H = [(38, [62, 65, 69]), (37, [61, 65, 69]), (36, [60, 65, 69]), (35, [59, 65, 68]), (34, [58, 62, 65]), (43, [58, 62, 67]), (40, [58, 61, 67]), (45, [57, 61, 64])]
    for bar in range(32):
        q = bar * 3; b, c = H[bar % 8]; T.note('bass', b, q, 1.3, .5, .8, -.1, .2)
        P = [0, 1, 2, 1, 2, 1] if bar % 2 else [0, 2, 1, 2, 1, 2]
        for k in range(6):
            if bar < 24 or k % 2 == 0: T.note('pizz', c[P[k]], q + k * .5, .5, .42 if k else .55, .42, -.35 + .1 * (k % 2), .3)
        if bar % 4 == 1: T.note('harp', c[2] + 12, q + 1, 3, .4, .28, .5, .5); T.note('harp', c[0] + 24, q + 1.5, 3, .3, .22, .5, .5)
        if bar % 8 in (3, 7): T.hit('varWood/log_drum/slitdrum3_ppp*.wav' if 0 else 'varWood/log_drum/slitdrum2_ppp*.wav', q + 2, .1, .5, .5)
    M = [(0, 74, 2), (2, 77, 1), (3, 76, 2.7), (6, 72, 2), (8, 69, 1), (9, 71, 1.5), (10.5, 68, 1.2), (12, 70, 2), (14, 74, 1), (15, 70, 1), (16, 67, 1.7), (18, 73, 1), (19, 70, 1), (20, 67, 1), (21, 69, 2.6)]
    T.mel('clar', M, 0, 0, .42, .62, .15, .4); T.mel('clar', M, 24, -12, .5, .62, .1, .36); T.mel('violin', [(0, 81, 5.6), (6, 77, 5.6), (12, 77, 5.6), (18, 79, 2.8), (21, 76, 2.8)], 24, 0, .3, .3, .45, .55)
    T.mel('violin', M, 48, 0, .5, .56, .3, .42); T.mel('cello', [(0, 50, 2.8), (3, 49, 2.8), (6, 48, 2.8), (9, 47, 2.8), (12, 46, 2.8), (15, 43, 2.8), (18, 52, 2.8), (21, 45, 2.8)], 48, 0, .42, .5, -.1, .4)
    T.mel('bsn', [(0, 57, 1), (1, 60, 1), (2, 58, 1), (3, 57, 2.6), (12, 57, 1), (13, 60, 1), (14, 58, 1), (15, 55, 2.6)], 72, 0, .5, .6, .1, .4)
    return T.out('st2', 2.4, 3200)
def st3():  # переезд, метель: струнные рубят, литавры, засурдиненная труба
    T = Tape(128, 126, 51, .004, 4); r = T.r; H = [(38, 57), (38, 58), (38, 56), (38, 57), (34, 53), (31, 55), (39, 55), (33, 52)]
    for bar in range(32):
        q = bar * 4; b, a = H[bar % 8]; b2 = b + 12 if b < 38 else b
        for k in range(8): T.note('cspic', a if k in (3, 6) else b2 + (12 if k == 7 and bar % 2 else 0), q + k * .5, .4, .72 if k in (0, 3, 6) else .42, .62, -.12, .2)
        T.note('basso', b if b < 38 else b - 0, q, 3.9, .4, .38, 0, .25, att=.08)
        for k in ((0, 1.5, 3) if bar % 2 == 0 else (0, 1.5, 3, 3.5)): T.hit('drums/bass/bdrum_mp*.wav', q + k, .2 if k else .34, 0, .3)
        if bar >= 8:
            for k in range(8): T.hit('drums/snare/snare1_pp*_*.wav', q + k * .5, .1 if k in (3, 6) else .045, .3, .25, cut=.14)
        if bar % 8 == 7: T.hit('drums/bass/bdrum_roll_short*.wav', q + 2, .3, 0, .4)
    for o, v in ((0, .3), (16, .34), (64, .42), (80, .46)): T.mel('vtrem', [(0, 69, 7.8), (8, 68, 7.8)], o, 0, v, .4, .35, .45)
    M = [(0, 69, 1.5), (1.5, 72, .5), (2, 70, 1), (3, 69, 1), (4, 65, 3.4), (8, 68, 1.5), (9.5, 71, .5), (10, 69, 1), (11, 68, 1), (12, 65, 3.4), (16, 70, 1.5), (17.5, 74, .5), (18, 72, 1), (19, 70, 1), (20, 67, 3.4), (24, 70, 1), (25, 67, 1), (26, 63, 1), (27, 67, 1), (28, 64, 3.4)]
    T.mel('mute', M, 32, 0, .6, .6, .22, .36); T.mel('violin', M, 64, 12, .62, .5, .34, .4); T.mel('cello', M, 64, 0, .6, .5, .05, .34); T.mel('mute', M[:9], 96, 0, .5, .5, .22, .4); T.mel('vtrem', [(16, 70, 7.8), (24, 67, 3.8), (28, 64, 3.8)], 96, 0, .5, .5, .35, .45)
    return T.out('st3', 1.8, 3400)
def st4():  # Стилле: одно пианино в пустом зале; мотив не может доиграть до конца
    T = Tape(64, 50, 61, .03, 4); r = T.r
    P = [(0, 69, 1.3), (1.5, 72, .6), (2, 70, 1.4), (3.5, 69, .8), (4, 65, 3), (9, 69, 1.3), (10.5, 72, .6), (11, 70, 3), (17, 69, 1), (18, 72, .6), (18.5, 70, 1), (19.5, 69, 1), (20.5, 65, .8), (21, 67, 2.4), (25, 64, 3), (32, 81, 1.3), (33.5, 84, .6), (34, 82, 1.4), (35.5, 81, .8), (36, 77, 3), (41, 69, 1.3), (42.5, 72, .6), (43, 70, 1), (44, 74, 3), (49, 72, 1), (50, 70, 1), (51, 69, 1), (52, 65, 1), (53, 64, 3.4), (58, 69, 1.6), (60, 72, 3)]
    for q, m, d in P: T.note('piano', m, q, d + 1.6, .42, .8, -.12, .42, rel=.6)
    for q, L in ((4, [38, 57]), (12, [34, 53, 58]), (21, [31, 55]), (25, [33, 57]), (36, [38, 57, 62]), (44, [34, 58]), (53, [33, 55]), (60, [38, 53])): ch(T, 'piano', L, q, 3.6, .34, .6, -.2, .4, .05, rel=.8)
    T.mel('basso', [(0, 38, 15.5), (16, 34, 7.7), (24, 33, 7.7), (32, 38, 15.5), (48, 31, 7.7), (56, 33, 7.7)], 0, 0, .25, .42, 0, .5); T.mel('cello', [(28, 57, 3.6), (32, 58, 3.6), (36, 57, 5.6), (44, 53, 3.6), (56, 52, 3.6), (60, 50, 3.6)], 0, 0, .28, .4, .25, .6)
    T.mel('vtrem', [(12, 81, 4), (26, 82, 5), (54, 81, 5)], 0, 0, .14, .13, .5, .8)
    return T.out('st4', 4.2, 2600, 1.1)
def night():  # ночь в вагоне: колёса, низкий смычок, кто-то наигрывает и бросает
    T = Tape(120, 72, 71, .02, 5); r = T.r
    for i in range(60):
        for o, g in ((0, .15), (.34, .1)): T.hit('drums/bass/bdrum_muted_ppp*.wav', i * 2 + o, g, 0, .3)
        if i % 4 == 2: T.hit("varWood/Camo's Shaker/shake*.wav", i * 2 + .34, .03, .5, .4, cut=.1)
    T.mel('basso', [(0, 38, 23), (24, 39, 11), (36, 38, 23), (60, 34, 11), (72, 33, 23), (96, 38, 23)], 0, 0, .3, .5, 0, .35)
    T.mel('cello', [(8, 50, 7), (16, 51, 7), (32, 53, 5), (38, 50, 7), (64, 50, 6), (72, 49, 7), (84, 52, 7), (100, 50, 8)], 0, 0, .28, .4, -.2, .5)
    T.mel('ctrem', [(24, 45, 6), (72, 46, 7)], 0, 0, .25, .3, .3, .5)
    for o, L in ((4, [(0, 74, .6), (.75, 77, .6), (1.5, 75, 2)]), (20, [(0, 69, .6), (.75, 72, .5), (1.4, 70, .6), (2.2, 69, 2)]), (44, [(0, 81, .6), (.7, 77, .6), (1.4, 75, .6), (2.1, 74, 2)]), (66, [(0, 69, .6), (.75, 72, .5), (1.4, 70, 2.4)]), (90, [(0, 65, 1), (1.2, 64, 2.6)]), (108, [(0, 69, .6), (.75, 72, .5), (1.4, 70, .6), (2.2, 69, .7), (3.2, 66, 3)])):
        for q, m, d in L: T.note('piano', m, o + q, d + 1.5, .34, .62, .25, .55, rel=.6)
    T.mel('clar', [(29, 57, 1.5), (30.5, 60, .5), (31, 58, 3)], 0, 0, .3, .5, -.3, .5); T.mel('clar', [(80, 53, 2), (82, 52, 3.5)], 0, 0, .3, .5, -.3, .5); T.mel('bsn', [(54, 45, 2), (56, 46, 3.6)], 0, 0, .3, .5, .3, .5)
    for q in (14, 52, 98): T.note('piano', 26, q, 6, .5, .7, -.2, .5, rel=1); T.note('piano', 33, q + .05, 6, .4, .4, -.2, .5, rel=1)
    for q in (36, 86): T.hit('varMetal/triangle/triangle*_hit_p*.wav', q, .03, .6, .8)
    return T.out('night', 3, 2600, 1, rms=.075)
def hunt():  # попутчик вышел в коридор: всё дрожит и подгоняет
    T = Tape(48, 132, 81, 0, 1); r = T.r
    for bar in range(12):
        q = bar * 4; a = [38, 38, 39, 38, 41, 39][bar % 6]
        for k in range(16): T.note('cspic', a + (12 if k % 8 == 6 else 1 if k % 8 == 3 else 0), q + k * .25, .22, .7 if k % 4 == 0 else .4, .55, -.1, .2)
        for k in (0, .5, 2, 2.5): T.hit('drums/bass/bdrum_mp*.wav', q + k, .36 if k % 2 == 0 else .24, 0, .25) # два удара, как сердце
        if bar % 2: T.hit('drums/bass/bdrum_roll_short*.wav', q + 2, .2, 0, .4)
    T.mel('vtrem', [(0, 74, 7.9), (8, 75, 7.9), (16, 77, 7.9), (24, 75, 7.9), (32, 80, 7.9), (40, 78, 7.9)], 0, 0, .5, .34, .35, .4); T.mel('vtrem', [(0, 68, 15.9), (16, 69, 15.9), (32, 74, 15.9)], 0, 0, .5, .3, .1, .4)
    T.mel('ctrem', [(0, 50, 15.9), (16, 51, 15.9), (32, 53, 15.9)], 0, 0, .5, .4, -.3, .35)
    for q in (6, 14, 22, 30, 38, 45): T.mel('mute', [(0, 69, .4), (.5, 72, .4), (1, 70, 1.4)], q, 0, .75, .45, .3, .4)
    return T.out('hunt', 1.4, 3400)
def sea():  # тема Норы наконец в мажоре и доходит до конца
    T = Tape(96, 72, 91, .02, 4); r = T.r; H = [(41, [57, 60, 65, 69]), (40, [55, 60, 64, 67]), (38, [57, 62, 65, 69]), (36, [55, 60, 64, 67]), (34, [58, 62, 65, 70]), (41, [57, 60, 65, 69]), (43, [58, 62, 65, 67]), (36, [55, 58, 64, 67])]
    for bar in range(24):
        q = bar * 4; b, c = H[bar % 8]
        if bar == 23: b, c = 41, [57, 60, 65, 69]
        for k in range(8): T.note('piano', c[(0, 1, 2, 3, 2, 1, 3, 2)[k]] + (12 if k in (3, 6) and bar % 2 else 0), q + k * .5, 1.6, .38 + .1 * (k == 0), .72, -.22, .34, rel=.35)
        T.note('bass' if 8 <= bar < 16 else 'basso', b, q, 3.8, .42, .7 if 8 <= bar < 16 else .5, 0, .25, att=.03)
        if bar >= 16: T.note('cello', c[0] - 0, q, 3.9, .35, .3, -.35, .45, att=.12); T.note('cello', c[2], q, 3.9, .32, .26, .4, .45, att=.12)
        if bar % 4 == 0: 
            for k, m in enumerate(c + [c[0] + 12, c[1] + 12]): T.note('harp', m + 12, q + k * .09, 3, .35, .24, .45, .5)
    M = [(0, 69, 1.5), (1.5, 72, .5), (2, 70, 1), (3, 69, 1), (4, 67, 3), (7, 64, .9), (8, 65, 1.5), (9.5, 69, .5), (10, 72, 1), (11, 74, 1), (12, 72, 3.5), (16, 74, 1.5), (17.5, 77, .5), (18, 76, 1), (19, 74, 1), (20, 72, 2), (22, 69, 1.8), (24, 70, 1.5), (25.5, 69, .5), (26, 67, 1), (27, 65, .9), (28, 67, 1.5), (29.5, 64, .5), (30, 65, 1.9)]
    T.mel('clar', M, 0, 0, .45, .62, .15, .4); T.mel('cello', M, 32, -12, .55, .72, .1, .36); T.mel('violin', M, 64, 12, .5, .52, .3, .42); T.mel('clar', [(4, 72, 3), (12, 67, 3), (20, 65, 3), (28, 64, 1.8), (30, 65, 1.8)], 64, 0, .35, .4, .1, .4)
    return T.out('sea', 2.8, 3800)
def dread():  # тихо и плохо: тебя кто-то ждёт. Без пульса — скрип смычка по тарелке, трение по барабану, две виолончели в полутоне; иногда обломок темы Норы, фальшивый
    T = Tape(48, 60, 303, .01, 2)
    T.mel('btrem', [(0, 26, 15.9), (16, 25, 15.9), (32, 27, 15.9)], 0, 0, .35, .55, 0, .35, leg=1.05)
    T.mel('ctrem', [(4, 50, 10), (20, 49, 10), (34, 51, 12)], 0, 0, .3, .3, -.4, .5); T.mel('ctrem', [(7, 51, 7), (23, 50, 7), (38, 52, 8)], 0, 0, .3, .3, .4, .5)
    T.mel('vtrem', [(10, 86, 5), (27, 85, 5), (42, 87, 5.5)], 0, 0, .25, .16, .5, .7)
    for q, n, g in ((1, 'susCymb1-bow-1.wav', .13), (12, 'susCymb1-bow-3.wav', .12), (24.5, 'susCymb1-bow-2.wav', .13), (36, 'susCymb1-bow-4.wav', .12)): T.hit(n, q, g, .3 if q % 8 else -.4, .75, rate=.62)
    for q, k in ((6, 1), (17, 2), (30, 3), (45, 4)): T.hit(f'bassdrum_rub{k}_v1.wav', q, .34, -.2 if k % 2 else .25, .55, rate=.8)
    T.hit('gongscrape_pp.wav', 21, .16, -.3, .7, rate=.7); T.hit('gongscrape_mf.wav', 40, .13, .3, .7, rate=.6)
    for q, m in ((3, 26), (19, 25), (35, 27)): T.note('piano', m, q, 6, .3, .8, 0, .6, rel=.8)
    for q, m in ((13.5, 81), (14.6, 84), (15.8, 82), (29.4, 80), (30.7, 77), (43.4, 81), (44.7, 84), (46.2, 83)): T.note('piano', m, q, 2.4, .22, .3, .35, .85, rel=.6)
    return T.out('dread', 4.2, 2600, 1.1, lo=26, rms=.085)
def kill():  # после удара: гул в ушах, одна виолончель доигрывает тему Норы всё ниже и медленнее
    T = Tape(40, 56, 404, .01, 1)
    T.mel('btrem', [(0, 26, 39)], 0, 0, .3, .5, 0, .3); T.mel('basso', [(0, 38, 9.6), (10, 37, 9.6), (20, 34, 9.6), (30, 33, 9.4)], 0, 0, .35, .5, .1, .4)
    T.mel('cello', [(3, 57, 2.6), (6, 60, 2.2), (8.5, 58, 2.4), (11.5, 57, 3), (15, 53, 4.5), (21, 55, 2.4), (24, 53, 2.6), (27, 49, 3), (31, 50, 6.5)], 0, 0, .4, .62, -.12, .5)
    T.mel('vtrem', [(1, 81, 9), (12, 80, 9), (24, 77, 10)], 0, 0, .2, .13, .4, .8); T.hit('susCymb1-bow-2.wav', 0, .16, .2, .8, rate=.55); T.hit('susCymb1-bow-4.wav', 19, .12, -.3, .8, rate=.5); T.hit('bassdrum_rub2_v1.wav', 9, .3, 0, .5, rate=.7); T.hit('bassdrum_rub4_v1.wav', 26, .3, 0, .5, rate=.66)
    return T.out('kill', 4.6, 2200, 1.1, lo=26, rms=.085)
def siege():  # осада и тёмный обход: они рядом, но ещё не бросились — низкий шаг, удары по коже, струны поднимаются и срываются
    T = Tape(64, 88, 505, .004, 2)
    for bar in range(16):
        q = bar * 4; a = [26, 26, 27, 26, 25, 25, 27, 28][bar % 8]
        T.note('btrem', a, q, 3.95, .45, .55, 0, .3); T.note('cspic', a + 12, q, .3, .6, .6, -.2, .25); T.note('cspic', a + 12, q + 1.5, .25, .4, .5, -.2, .25); T.note('cspic', a + 13, q + (3.5 if bar % 2 else 2.5), .25, .5, .5, -.2, .25)
        T.hit('bdrum_mp*.wav', q, .4, 0, .3); T.hit('bdrum_pp*.wav', q + 1.5, .3, 0, .3)
        if bar % 4 == 3: T.hit('bdrum_roll_short*.wav', q + 2, .22, .1, .45); T.hit('susCymb1-cresc-Short_v1.wav', q + 1.6, .12, .3, .5)
        if bar % 8 == 5: T.hit('gongscrape_mf.wav', q, .14, -.4, .6, rate=.8)
    for k in range(4): T.mel('ctrem', [(0, 50 + k, 7.9), (8, 51 + k, 7.6)], k * 16, 0, .4 + k * .08, .34, -.35, .4); T.mel('vtrem', [(4, 74 + k, 5.5), (10, 75 + k, 5.6)], k * 16, 0, .3 + k * .08, .22, .4, .5)
    for q in (14, 30, 46, 61): T.mel('cello', [(0, 57, .5), (.6, 60, .5), (1.2, 58, 1.5)], q, 0, .5, .3, .35, .5)
    return T.out('siege', 2.2, 3000, 1, lo=28, rms=.09)
ALL = [dread, kill, siege, menu, st0, st1, st2, st3, st4, night, hunt, sea]
if __name__ == '__main__':
    W = [f for f in ALL if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(int(os.environ.get('J', 3))) as ex:
        for f in [ex.submit(w) for w in W]: print(f.result(), flush=True)
