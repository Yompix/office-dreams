#!/usr/bin/env python3
"""Шумы игры: только настоящие записи (CC0), ничего синтезированного. Список записей — art/SOUNDS.md.
   IA=папка с записями archive.org  OGA=папка OpenGameArt  VSCO=папка VSCO-2-CE  python3 -I art/sounds.py [имя …] → godot/snd/*.wav, *.ogg
   Дорожка: (запись, откуда, сколько, громкость, куда, скорость, низ, верх). Скорость меньше 1 — ниже и медленнее."""
import numpy as np, subprocess, os, sys, glob
E = os.environ; HERE = os.path.dirname(os.path.abspath(__file__)); OUT = E.get('OUT', HERE + '/../godot/snd'); SR = 44100
P = {'i': E.get('IA', 'ia') + '/%s.mp3', 'o': E.get('OGA', 'sfx') + '/%s', 'v': E.get('VSCO', 'VSCO-2-CE') + '/%s'}
def rd(k, t, d):
    p = P[k[0]] % k[2:]; L = sorted(glob.glob(p.replace('[', '[[]')))
    if not L: sys.exit('нет записи ' + p)
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(t), '-t', str(d), '-i', L[0], '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-'], stdin=subprocess.DEVNULL, capture_output=True).stdout, 'f4').astype(float)
    if len(x) < 100: sys.exit(f'пусто {k} {t}+{d}')
    return x
def band(x, lo, hi):  # мягкий срез без звона
    F = np.fft.rfft(x, len(x) + 8192); f = np.fft.rfftfreq(len(x) + 8192, 1 / SR)
    if lo: F *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 6)
    if hi: F *= 1 / np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(F)[:len(x)]
def mix(L, fi=.004, fo=.06):
    n = max(int((at + d / sp) * SR) for _, _, d, _, at, sp, *_ in L) + 8; o = np.zeros(n)
    for k, t, d, g, at, sp, lo, hi in L:
        x = rd(k, t, d); x = band(x, lo, hi); x /= np.sqrt((x ** 2).max()) + 1e-9
        if sp != 1: x = np.interp(np.arange(0, len(x) - 1, sp), np.arange(len(x)), x)
        a, b = min(int(fi * SR), len(x) // 3), min(int(fo * SR), len(x) // 2); x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b) ** 1.5
        i = int(at * SR); x = x[:n - i]; o[i:i + len(x)] += x * g
    return o
def one(k, t, d, g=1, at=0, sp=1, lo=60, hi=0): return (k, t, d, g, at, sp, lo, hi)
SN = 'o:42-snow-and-gravel-footsteps/*/Corsica_S-Walking_on_snow_covered_gravel_'; M = 'v:Miscellania Raw/Misc 1/'; TR = 'v:Strings/Violin Section/Trem/VlnEns_Trem_'
S = {  # имя: (громкость пика, частота, затухание, дорожки)
 'step': (.5, 22050, .08, [one('i:bootsh', 1.20, .36)]), 'step2': (.5, 22050, .08, [one('i:bootsh', 2.72, .26)]), 'step3': (.5, 22050, .08, [one('i:bootsh', 4.46, .36)]), 'step4': (.5, 22050, .08, [one('i:bootsh', 9.50, .34)]),
 'boot': (.85, 22050, .1, [one('i:bootsh', 7.28, .48, 1, 0, .92)]), 'boot2': (.85, 22050, .1, [one('i:bootsh', 5.84, .48, 1, 0, .92)]),
 'snow': (.45, 32000, .08, [one(SN + '01*', 0, .6)]), 'snow2': (.45, 32000, .08, [one(SN + '06*', 0, .6)]), 'snow3': (.45, 32000, .08, [one(SN + '09*', 0, .6)]), 'snow4': (.45, 32000, .08, [one(SN + '14*', 0, .6)]),
 'punch': (.6, 32000, .1, [one('i:punch', 0, .84)]), 'click': (.55, 32000, .04, [one('o:100-cc0-sfx/switch_02*', 0, .2)]), 'empty': (.35, 32000, .04, [one('o:100-cc0-sfx/switch_01*', 0, .14, 1, 0, 1.15)]),
 'tick': (.4, 32000, .03, [one('i:clkwall', 8.00, .12, 1, 0, 1, 200)]),
 'paper': (.45, 32000, .08, [one('i:page2', .30, .46)]), 'paper2': (.45, 32000, .08, [one('i:page1', .12, .78)]), 'paper3': (.4, 32000, .06, [one('o:various-paper-sound-effects/WAV/Paper Sound - 1*', .08, .4)]), 'paper4': (.4, 32000, .06, [one('o:various-paper-sound-effects/WAV/Paper Sound - 2*', .04, .4)]),
 'stamp': (.9, 32000, .09, [one('i:cup', 5.56, .26, 1, 0, .9), one('o:80-cc0-rpg-sfx/wood_05*', 0, .2, .4)]),
 'knock': (.7, 32000, .06, [one('i:knock2', 8.74, .19)]), 'knock2': (.7, 32000, .06, [one('i:knock2', 4.66, .165)]),
 'pea': (.6, 32000, .05, [one('i:pea2', 5.0, 1.1, 1, 0, 1, 300)]),
 'whistle': (.6, 32000, .7, [one('i:rwh', 2.42, 2.9)]),
 'door': (.6, 32000, .1, [one('i:sld1', .50, .55, .35), one('i:sld1', 1.48, 1.1, 1, .42)]), 'slide': (.5, 32000, .1, [one('i:sld1', .50, .86)]),
 'lock': (.55, 32000, .05, [one('i:dlock', 1.18, .4)]), 'coin': (.5, 32000, .05, [one('o:80-cc0-rpg-sfx/item_coins_02*', 0, .55)]), 'chalk': (.5, 32000, .1, [one('o:drawing-with-chalk/chalk_drawing_01*', 0, 1.2, 1, 0, 1, 150)]), 'pencil': (.4, 32000, .1, [one('o:pencil-sounds/flac/pencil_write*', 0, 1.3, 1, 0, 1, 150)]),
 'bad': (.7, 32000, .5, [one('v:Strings/Solo Contrabass/Trem/*_E1_v2*', .25, 1.1, 1), one('v:Strings/Solo Contrabass/Trem/*_E1_v2*', .5, 1.2, .8, 0, 1.06)]),
 'drip': (.5, 32000, .08, [one('i:drip', 9.86, .30, 1, 0, 1, 200)]), 'heart': (.95, 11025, .1, [one('o:heartbeat-single-sound/*.flac', .06, .9, 1, 0, 1, 25)]),
 'breath': (.42, 32000, .15, [one('i:minout', 2.72, 1.0, 1, 0, 1, 120)]), 'breath2': (.42, 32000, .15, [one('i:minout', 6.04, 1.1, 1, 0, 1, 120)]),
 'breath_near': (.8, 32000, .4, [one('i:mheavy', 27.30, 3.3, 1, 0, .94, 80)]), 'breath_hurt': (.7, 32000, .4, [one('i:mout', 1.20, 4.8, 1, 0, 1, 100)]), 'breath_last': (.55, 32000, .8, [one('i:minout', 9.55, 1.4, 1, 0, .8, 100, 5000)]),
 'gasp': (.75, 32000, .15, [one('i:gasp', 0, 1.34, 1, 0, 1, 90)]), 'gasp_f': (.75, 32000, .15, [one('i:wgasp', 20.36, .7, 1, 0, 1, 200)]),
 'stab': (.98, 32000, .1, [one('o:8-wet-squish-slurp-impacts/*/impactsplat04*', .1, .72, .9), one('i:fallm', 2.55, .4, .8, 0, .9, 40), one('i:jacket', 1.8, .4, .22, 0, 1, 300)]),
 'twist': (.7, 32000, .1, [one('i:flesh', 23.26, .72, 1, 0, .9), one('o:8-wet-squish-slurp-impacts/*/impactsplat02*', .3, .6, .3, .1)]), 'pull': (.75, 32000, .15, [one('o:8-wet-squish-slurp-impacts/*/impactsplat05*', .06, 1.2, 1, 0, .95), one('i:jacket', 2.0, .5, .2, .05, 1, 300)]),
 'cloth': (.4, 32000, .2, [one('i:jacket', 1.70, 1.35, 1, 0, 1, 150)]), 'knees': (.7, 22050, .15, [one('i:falls', 2.62, .6, 1, 0, 1.1, 40)]), 'fall': (.98, 22050, .2, [one('i:fallw', 5.52, 1.1, 1, 0, .95, 35), one('i:jacket', 1.8, .7, .15, .05, 1, 200)]),
 'creak': (.55, 32000, .3, [one('i:creakq', 32.15, 2.1, 1, 0, 1, 70)]),
 'sting': (.8, 32000, 1.0, [one(TR + 'D5_v2*', .3, 2.0, .5, 0, 1.06), one(TR + 'D5_v2*', .5, 2.1, .5, 0, 1.123), one(M + 'metal_hit3*', 0, 1.6, .7, 0, .8)]),
 'scare': (.95, 32000, 1.2, [one(M + 'cymb_gong.*', 0, 2.2, .9, 0, .8, 30), one(TR + 'D5_v2*', .3, 2.2, .5, 0, 1.19), one(TR + 'D5_v2*', .5, 2.3, .5, 0, 1.26), one(TR + 'B4_v2*', .3, 1.9, .4), one(M + 'timpsnare_fff*', 0, 1.4, .8, 0, .85, 30)]),
 'tea': (.5, 32000, .2, [one('i:pour', .5, 1.5, 1, 0, 1, 120), one('i:gding', 0, .5, .25, 1.35, .9)]), 'sip': (.42, 32000, .1, [one('i:suck', 21.95, .56, 1, 0, 1, 200)]), 'gulp': (.5, 32000, .06, [one('o:liquid-bottle-drink-set/*/swallow-01*', 0, .32)]), 'cup': (.45, 32000, .05, [one('i:cup', 10.10, .26), one('i:gding', 0, .3, .2, 0, .95)]),
 'coal': (.7, 32000, .15, [one('i:shovel', 4.38, .54, 1), one('i:shovel', 11.30, .8, .9, .55), one('o:80-cc0-rpg-sfx/stones_02*', 0, .8, .35, .6)]),
 'steam': (.5, 32000, .8, [one('i:hiss', 3.6, 2.4)]), 'radio': (.4, 22050, .15, [one('i:tuning', 33.96, 1.3)]), 'crowd': (.5, 22050, .5, [one('i:murmur', 22.6, 3.0)]),
 'howl': (.6, 22050, .5, [one('i:howl', 14.55, 2.7, 1, 0, .8, 120, 4000)]), 'horn': (.75, 22050, .7, [one('i:horn', 26.8, 2.9, 1, 0, .72, 60)]), 'wave': (.55, 22050, 1.2, [one('i:waveh', 35.8, 4.2)]), 'gull': (.5, 22050, .15, [one('i:gulls', 8.38, .8, 1, 0, 1, 300)]),
 'flick': (.4, 32000, .12, [one('o:100-cc0-sfx/switch_01*', 0, .12, 1), one('i:arc', 4.92, .3, .6, .02, 1, 200)]),
 'wind': (.5, 22050, 1.1, [one('i:windt', 48.5, 4.2, 1, 0, 1, 90)]), 'note': (.8, 32000, .5, [one('v:Keys/Upright Nr1/UR1_G4_mf_RR1*', 0, 1.8, 1, 0, 1.1225)]),
}
LOOP = {'train': (.42, [('i:inside', 1.5, 22, 1, 45)]), 'yard': (.3, [('i:windc', 20, 24, 1, 70)]), 'fire': (.3, [('o:fire-crackling/fire-1.wav', 0, 99, 1, 100)])}
def loop(n):  # фон по кругу: конец перетекает в начало
    pk, L = LOOP[n]; o = 0
    for k, t, d, g, lo in L:
        x = band(rd(k, t, d), lo, 0); c = min(3 * SR, len(x) // 4); w = np.linspace(0, 1, c); y = x[:-c].copy(); y[:c] = y[:c] * np.sqrt(w) + x[-c:] * np.sqrt(1 - w); o = o + y / (np.sqrt((y ** 2).mean()) + 1e-9) * g
    o = np.tanh(o * pk * .3); save(o, f'{OUT}/{n}.ogg', 32000, ['-c:a', 'libvorbis', '-q:a', '2'])
def save(x, p, sr, a): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-ar', str(sr)] + a + [p], input=x.astype('f4').tobytes(), check=True)
for n in sys.argv[1:] or list(S) + list(LOOP):
    if n in LOOP: loop(n); continue
    pk, sr, fo, L = S[n]; x = mix(L, fo=fo); a = np.abs(x); x = x[max(0, int(np.argmax(a > a.max() * .02)) - 60):]; x[:60] *= np.linspace(0, 1, 60)  # начало — сразу на ударе
    w = int(.05 * SR); r = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same').max()); x = np.tanh(x / r * pk * .42) * .98; save(x, f'{OUT}/{n}.wav', sr, ['-c:a', 'pcm_s16le'])
