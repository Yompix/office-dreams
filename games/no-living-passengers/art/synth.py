"""Синтез для роликов: удары, гул и шум (музыка игры теперь на записях инструментов — art/music.py)."""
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
