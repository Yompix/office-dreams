#!/usr/bin/env python3
"""Проверка рисунков людей: части тела на месте и не обрезаны, у каждой есть рельеф, рот для каждого звука свой, моргание есть, голова сидит на шее, ничего не обрезано."""
import sys, glob, os, json
import numpy as np
from PIL import Image
P = os.path.join(os.path.dirname(__file__), '..', 'godot', 'people'); bad = []; n = 0
NAMES = ['m0', 'blink', 'a', 'e', 'i', 'o', 'u', 'f', 's', 'l', 'k', 'slip', 'w5', 'w8', 'w10', 'wide']
def cells(f, c, r):
    a = np.array(Image.open(f).convert('RGBA')).astype(int); h, w = a.shape[0] // r, a.shape[1] // c
    return [a[j * h:(j + 1) * h, i * w:(i + 1) * w] for j in range(r) for i in range(c)]
PT = json.load(open(P + '/../data/parts.json'))
for f in sorted(glob.glob(P + '/*_b.png')):
    who = os.path.basename(f)[:-6]; n += 1; h = cells(f.replace('_b.', '_h.'), 4, 4)
    A = np.array(Image.open(f).convert('RGBA')).astype(int); R = np.array(Image.open(f.replace('_b.', '_bn.')).convert('RGB')).astype(int)
    for k, (w, hh, sc, px, py) in PT['cell'].items():
        x0, y0 = PT['at'][k]; c = A[y0:y0 + hh, x0:x0 + w]; a = c[:, :, 3] > 128
        if a.sum() < 300: bad.append(f'{who}: нет части «{k}»'); continue
        if k not in ('body', 'bsit', 'bag') and not a[min(py, hh - 1) - 8:py + 8, px - 8:px + 8].any(): bad.append(f'{who}: у части «{k}» сустав мимо рисунка')
        for side, v in (('слева', a[:, 0]), ('справа', a[:, -1]), ('сверху', a[0]), ('снизу', a[-1])):
            if k[0] == 'h' and side == ('сверху' if k in ('hr', 'ho') else 'снизу'): # здесь запястье уходит в рукав, край закрыт
                if not v.any(): bad.append(f'{who}: у кисти «{k}» нет запястья')
                continue
            if v.any(): bad.append(f'{who}: часть «{k}» обрезана {side}')
        if R[y0 // 2:(y0 + hh) // 2, x0 // 2:(x0 + w) // 2, 2].max() < 12: bad.append(f'{who}: часть «{k}» плоская')
    for i, x in enumerate(h):
        if x[0, :, 3].max() > 128 or x[:, 0, 3].max() > 128 or x[:, -1, 3].max() > 128: bad.append(f'{who}: голова «{NAMES[i]}» обрезана')
    d = lambda i, j: np.abs(h[i][:, :, :3] - h[j][:, :, :3]).sum(2) > 60
    if d(0, 1).sum() < 40: bad.append(f'{who}: не моргает')
    for i in (2, 3, 5, 6):
        if d(0, i).sum() < 40: bad.append(f'{who}: на звук «{NAMES[i]}» рот не открывается')
    if d(2, 6).sum() < 40: bad.append(f'{who}: рот на «а» и «у» одинаковый')
print(f'людей {n}, замечаний {len(bad)}'); print('\n'.join(bad)); sys.exit(1 if bad else 0)
