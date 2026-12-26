#!/usr/bin/env python3
"""Монтаж трейлера: сцены из godot/dev/trailer.gd + своя музыка точно под склейки.
   python3 art/trailer.py ПАПКА_СЦЕН L|P выход.mp4   (сцены: L_splash.avi… ; нужны numpy и ffmpeg)"""
import sys, os, subprocess, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from music import SR, Tape, hz, piano, reed, pad, bass, thud, box
WARM = .4   # разогрев в начале каждой сцены
# сцена: (откуда, сколько секунд)
CUT = {'L': [('splash', 0, 5.4), ('perron', 0, 6.0), ('docs', .2, 5.4), ('checks', 0, 5.3), ('stamps', 0, 2.35), ('black', 0, 2.6), ('car', 0, 6.0), ('hunt', 0, 6.95), ('frozen', 0, 3.0), ('knock', .2, 2.8), ('scare', 0, .97), ('title', 0, 8.0)],
       'P': [('hook', 0, 2.9), ('perron', 3.15, 2.6), ('docs', .1, 4.4), ('checks', 0, 5.3), ('stamps', 0, 2.35), ('black', .1, 2.4), ('car', 2.87, 2.85), ('hunt', .2, 6.7), ('knock', .2, 2.8), ('scare', 0, .97), ('title', 0, 7.6)]}
def boom(r, f=46, d=2.6):
    t = np.arange(int(d * SR)) / SR; return np.sin(2 * np.pi * (f * t + 3.2 * (1 - np.exp(-t * 16)))) * np.exp(-t * 2.4) + .3 * r.standard_normal(len(t)) * np.exp(-t * 26)
def stab(r, ns, d=.9):  # струнный удар: резкий и расстроенный
    t = np.arange(int(d * SR)) / SR; y = 0
    for n in ns:
        for k in range(1, 9): y = y + np.sin(2 * np.pi * hz(n) * k * t * (1 + r.uniform(-.004, .004)) + r.random() * 6) / k ** 1.1
    return y * np.minimum(1, t / .008) * np.exp(-t * 5) / len(ns)
def swell(T, ns, d, r):  # нарастает и обрывается
    t = np.arange(int(d * SR)) / SR; y = 0
    for n in ns:
        for k in (1, 2, 3, 5): y = y + np.sin(2 * np.pi * hz(n) * k * t + 2.2 * np.sin(2 * np.pi * (5.5 + r.random()) * t)) / k
    return (y / len(ns) + .5 * r.standard_normal(len(t))) * (t / d) ** 2.6 * np.minimum(1, (d - t) / .012)
def drone(n, d, r):
    t = np.arange(int(d * SR)) / SR; e = np.minimum(1, t / 1.2) * np.minimum(1, (d - t) / .5)
    return sum(np.sin(2 * np.pi * hz(n + o) * t + q) * a for o, a, q in ((0, 1, 0), (.12, .8, 1), (7, .4, 2), (12, .3, 3), (13, .1, 4))) * e * (1 + .25 * np.sin(2 * np.pi * .31 * t)) / 2
def score(cut):
    at = {}; t = 0; ln = {}; off = {}
    for n, o, d in cut: at[n] = t; ln[n] = d; off[n] = o; t += d
    T = Tape(t + 1, 7); r = T.r; P = T.put; g = lambda n, x: at[n] + x - off[n] - WARM   # время события внутри сцены → время ролика
    if 'splash' in at: P(drone(26, 5.4, r), 0, .5, 0, .3); P(boom(r, 40), .5, .5, 0, .5)
    if 'hook' in at:
        for i in range(3): P(boom(r, 52 - i * 5), .02 + i * .75, .9, 0, .35)
        P(stab(r, [62, 63, 69], 1.4), 1.5, .5, .1, .6); P(drone(26, 3.2, r), 0, .4)
    b = 60 / 92; a = at['perron']; e = at['checks']; i = 0   # поезд идёт от перрона до проверок
    while a + i * b < e - .05:
        q = a + i * b; k = min(1, i / 10)
        P(thud(r, 60), q, .75, -.1, .12); P(thud(r, 54), q + .24 * b, .5, .1, .12)
        if i % 4 == 0: P(bass([38, 34, 31, 33][i // 4 % 4], 2.4), q, .5, 0, .05); [P(pad(n, 3.0, r), q, .09, .2, .6) for n in [(53, 57, 60), (53, 58, 62), (55, 58, 62), (52, 55, 61)][i // 4 % 4]]
        for h in (0, .5): P(piano([62, 65, 69, 65, 62, 65, 70, 69][int(i * 2 + h * 2) % 8] + (12 if i % 8 == 7 else 0), 2.2, r), q + h * b, .2 + .16 * k, -.3, .4)
        i += 1
    for q, n in ((.2, 81), (1.5, 84), (2.0, 82), (2.9, 81)):
        if q < ln['perron']: P(box(n, r, 4), a + q, .22, .4, .7)
    for i in range(5):    # каждая проверка — удар выше предыдущего
        q = g('checks', .4 + i * .96); P(boom(r, 50 + i * 3, 1.4), q, .8, 0, .25); P(stab(r, [50 + i, 57 + i, 62 + i * 2], .7), q, .34, (-1) ** i * .3, .45)
        if i < 4: [P(thud(r, 70 + 6 * i, .12), q + z * .12, .3 + .06 * z, .3, .2) for z in range(2, 8)]
    P(stab(r, [74, 75, 80], 1.5), g('checks', .4 + 4 * .96), .5, 0, .6)
    for i in range(2): P(boom(r, 44, 1.8), g('stamps', .83 + i * 1.18), 1.1, 0, .4)
    c = at['car']; P(drone(26, ln['car'] + 1.0, r), c, .3)
    for q, n in ((.4, 74), (1.3, 77), (2.6, 75), (3.6, 74), (4.6, 70)):
        if q < ln['car'] - .3: P(box(n, r, 4), c + q, .24, .4 * (-1) ** n, .75)
    for i in range(int(ln['car'] / 1.3)): P(thud(r, 48), c + .1 + i * 1.3, .5, 0, .3); P(thud(r, 48), c + .4 + i * 1.3, .35, 0, .3)
    off_t, beam, close = g('hunt', .9), g('hunt', HB), g('hunt', HB + 1.8)
    P(boom(r, 36, 3), off_t + .35, .9, 0, .5); P(drone(25, beam - off_t + .4, r), off_t, .55); P(swell(T, [68, 69, 74, 75], beam - off_t - .5, r), off_t + .5, .34, 0, .5)
    q, gap = off_t + .6, .9
    while q < beam - .1: P(thud(r, 44, .3), q, .9, 0, .15); P(thud(r, 40, .3), q + .19, .6, 0, .15); q += gap; gap = max(.42, gap * .84)
    P(stab(r, [57, 58, 63, 64], 1.6), beam, .75, 0, .5); P(boom(r, 42), beam, .9, 0, .3); P(stab(r, [69, 70, 75, 76, 81], 1.0), close, 1.0, 0, .4); P(boom(r, 38), close, 1.2, 0, .3)
    if 'frozen' in at: P(drone(33, 3.4, r), at['frozen'], .25, 0, .6); P(swell(T, [81, 82, 86], 2.3, r), at['frozen'], .12, .2, .7); P(box(86, r, 4), g('frozen', 2.35), .4, 0, .8)
    P(boom(r, 32, 3.5), at['scare'], 1.7, 0, .3); P(stab(r, [60, 61, 66, 67, 72, 73, 79], 1.6), at['scare'], 1.5, 0, .35)
    s = at['title']
    for i in range(3): P(boom(r, 44 - 3 * i), s + .5 + i * .35, .7, 0, .4)
    for ch, q in (((38, 53, 57, 60, 64), 1.5), ((34, 53, 58, 62, 65), 3.4), ((31, 55, 58, 62, 65), 5.2)):
        if q < ln['title'] - .8: P(bass(ch[0], 2.6), s + q, .6, 0, .1); [P(piano(n, 3.5, r), s + q + k * .06, .34, -.2, .5) for k, n in enumerate(ch[1:])]; [P(pad(n, 3.4, r), s + q, .1, .2, .6) for n in ch[1:]]
    for q, n in ((1.9, 81), (2.4, 84), (2.9, 82), (3.8, 81), (5.6, 76)):
        if q < ln['title'] - .5: P(box(n, r, 4), s + q, .3, .4, .75)
    x = T.dry + 1.1 * T.reverb(3.2, 2600); x = np.stack([T.filt(z, 28, 7500, 1) for z in x]); x = x[:, :int(t * SR)]
    k0, k1 = int(at['knock'] * SR), int(at['scare'] * SR); x[:, k0:k1] *= np.exp(-np.arange(k1 - k0) / SR * 3.2)   # перед скримером тишина
    b0 = int(at['black'] * SR); b1 = int(at['car'] * SR); x[:, b0:b1] *= .25 + .75 * np.exp(-np.arange(b1 - b0) / SR * 2.0)
    x[:, -int(1.2 * SR):] *= np.linspace(1, 0, int(1.2 * SR)); return np.tanh(x * .55), t
GAIN = os.environ.get('GAIN', '4.5')   # общая громкость: подобрать под −14…−16 LUFS, динамику не сжимать
HB = float(os.environ.get('HB', '4.2'))   # когда в сцене hunt вспыхивает фонарь
if __name__ == '__main__':
    d, o, out = sys.argv[1:4]; cut = CUT[o]; x, T = score(cut); wav = out + '.f32'; x.T.astype('<f4').tofile(wav); a = ['ffmpeg', '-nostdin', '-y', '-v', 'error']; f = ''
    for i, (n, q, l) in enumerate(cut):
        a += ['-ss', f'{WARM + q:.3f}', '-t', f'{l:.3f}', '-i', f'{d}/{o}_{n}.avi']
        f += f'[{i}:v]fps=30,setpts=PTS-STARTPTS,format=yuv420p[v{i}];[{i}:a]aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:{l:.3f},afade=t=in:d=0.01,afade=t=out:st={l - .03:.3f}:d=0.03,asetpts=PTS-STARTPTS[a{i}];'
    n = len(cut); a += ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', wav]
    f += ''.join(f'[v{i}][a{i}]' for i in range(n)) + f'concat=n={n}:v=1:a=1[v][g];[v]fade=t=out:st={T - .7:.2f}:d=0.7[vo];[g]volume=1.15[g1];[{n}:a]aresample=48000,volume=0.8[m];[g1][m]amix=2:normalize=0,volume={GAIN}dB,alimiter=limit=0.87:attack=2:release=60:level=0[ao]'
    subprocess.run(a + ['-filter_complex', f, '-map', '[vo]', '-map', '[ao]', '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '256k', '-t', f'{T:.3f}', '-movflags', '+faststart', out], check=True); os.remove(wav); print(out, round(T, 2), 'с')
