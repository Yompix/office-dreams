#!/usr/bin/env python3
"""Шортс «Кого не пустишь?»: сцены из godot/dev/short.gd (1080×1920) + своя тихая музыка под склейки, голоса всегда громче.
   python3 art/short.py ПАПКА_СЦЕН выход.mp4"""
import sys, os, subprocess, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from trailer import boom, stab, swell, drone, SR, Tape, thud, WARM
CUT = [('cry', 3.75), ('three', 8.4), ('two', 4.15), ('her', 6.5), ('pick', 4.75), ('steam', 9.99), ('train', 9.15), ('end', 5.1)]
# музыка игры (живые инструменты): файл, откуда, с какой сцены, до какой, громкость
BED = [('night', 6, 'cry', 'steam', .55), ('hunt', 0, 'train', 'end', .6), ('st4', 0, 'end', None, .95)]
def song(n, a, d):
    p = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', f'{d:.3f}', '-i', f'{H}/../godot/snd/{n}.ogg', '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout; return np.frombuffer(p, '<f4').reshape(-1, 2).T.astype(float)
def score():
    at = {}; t = 0
    for n, d in CUT: at[n] = t; t += d
    T = Tape(t + 1, 7); r = T.r; P = T.put; g = lambda n, x: at[n] + x - WARM
    P(boom(r, 46), 0, .5, 0, .4); P(drone(26, at['pick'] + 5, r), 0, .34)
    q = at['three']; i = 0   # медленное сердце, к отсчёту чаще
    while q < at['steam'] - .1:
        P(thud(r, 48), q, .6, 0, .25); P(thud(r, 44), q + .2, .4, 0, .25); i += 1; q += 1.25 if q < at['pick'] else .78
    for n in ('three', 'two', 'her', 'pick'): P(boom(r, 50, 1.6), at[n], .6, 0, .35)
    P(drone(25, 3.2, r), at['steam'], .3); P(swell(T, [68, 69, 74], 1.9, r), g('steam', 6.34), .2, 0, .5)
    P(stab(r, [60, 61, 66, 67, 72, 73], 1.6), g('steam', 8.29), 1.0, 0, .45); P(boom(r, 38, 3), g('steam', 8.29), 1.2, 0, .4)
    P(boom(r, 40), at['train'], .6, 0, .5); P(drone(25, 8.2, r), at['train'], .42); P(boom(r, 36, 3), g('train', 2.98), .9, 0, .5)
    P(swell(T, [69, 70, 75, 76], 1.7, r), g('train', 3.2), .22, 0, .5); P(swell(T, [73, 74, 80], 2.6, r), g('train', 5.6), .16, 0, .6)
    f = g('train', 8.22); P(boom(r, 32, 3.5), f, 1.6, 0, .3); P(stab(r, [60, 61, 66, 67, 72, 73, 79], 1.6), f, 1.35, 0, .35)
    s = at['end']
    for i in range(3): P(boom(r, 44 - 3 * i), s + .3 + i * .3, .6, 0, .4)
    x = T.dry + 1.1 * T.reverb(3.0, 2600); x = np.stack([T.filt(z, 28, 7500, 1) for z in x])[:, :int(t * SR)]; n = int(.5 * SR); x[:, -n:] *= np.linspace(1, 0, n); x = np.tanh(x * .5)
    for f, a, b, e, v in BED:
        i = int(at[b] * SR); y = song(f, a, (at[e] if e else t) - at[b]); m = min(y.shape[1], x.shape[1] - i); y = y[:, :m] * v; k = int(.35 * SR); y[:, :k // 4] *= np.linspace(0, 1, k // 4); y[:, -k:] *= np.linspace(1, 0, k); x[:, i:i + m] += y
    return np.clip(x, -1, 1), t
if __name__ == '__main__':
    d, out = sys.argv[1:3]; x, T = score(); wav = out + '.f32'; x.T.astype('<f4').tofile(wav); a = ['ffmpeg', '-nostdin', '-y', '-v', 'error']; f = ''; n = len(CUT)
    for i, (c, l) in enumerate(CUT):
        a += ['-ss', str(WARM), '-t', f'{l:.3f}', '-i', f'{d}/{c}.avi']
        f += f'[{i}:v]fps=30,setpts=PTS-STARTPTS,format=yuv420p[v{i}];[{i}:a]aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:{l:.3f},afade=t=in:d=0.01,afade=t=out:st={l - .04:.3f}:d=0.04,asetpts=PTS-STARTPTS[a{i}];'
    a += ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', wav]
    f += ''.join(f'[v{i}][a{i}]' for i in range(n)) + f'concat=n={n}:v=1:a=1[v][g];[g]asplit[g1][k];[{n}:a]aresample=48000,volume={os.environ.get("MUS", "0.5")}[m];[m][k]sidechaincompress=threshold=0.03:ratio=5:attack=15:release=350[md];[g1][md]amix=2:normalize=0,volume={os.environ.get("GAIN", "1.6")}dB,alimiter=limit=0.84:attack=2:release=60:level=0[ao]'
    subprocess.run(a + ['-filter_complex', f, '-map', '[v]', '-map', '[ao]', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '256k', '-t', f'{T:.3f}', '-movflags', '+faststart', out], check=True); os.remove(wav); print(out, round(T, 2), 'с')
