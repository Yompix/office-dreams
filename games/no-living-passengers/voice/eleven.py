# eleven.py НАРЕЗКА СПИСКИ КУДА [роль,роль]: чистые записи ElevenLabs (НАРЕЗКА/<роль>/<ключ>.wav + gen.json) → КУДА/ru/<ключ>.ogg и КУДА/ru.json, как у vox.py.
# Звук по ситуации: рация — старый приёмник (узкая полоса, лампа, шипение, треск, щелчки; к Стилле связь хуже, приманка хуже всех), «За дверью» и с подножки — глухо, сквозь железо и ветер, остальное — чистый голос рядом.
# Список ролей и голосов — eleven.json. СПИСКИ — папка с lines_ru.json и lines_cast.json (--tool=lines).
import json, sys, os, re, subprocess, hashlib
import numpy as np
H = os.path.dirname(os.path.abspath(__file__)); SR = 44100
S = json.load(open(H + '/../godot/data/story.json'))
def forms(t): # {он|она} → оба текста
    r = [t]
    while any('{' in x for x in r): r = [re.sub(r'\{([^{}|]*)\|([^{}]*)\}', lambda m: m[i + 1], x) for x in r for i in (0, 1)]
    return r
DOOR = {x for t in [*S['leftBy'].values(), *S['leftH'], *S['leftR'], *[k[0] for k in S['knockH']], *S['knockR'], S['patrol'], S['fin']['empty_warm'][1]] for x in forms(t)}
def load(f): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).astype(np.float64)
def load_b(b): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', '-', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], input=b, capture_output=True, check=True).stdout, np.float32).astype(np.float64)
def save(y, m, f, rate, q): # y — что слышно, m — чистый голос: по нему двигается рот. 3 — запись ElevenLabs
    n = int(.04 * SR); e = [float(np.sqrt(np.mean(m[x:x + n] ** 2))) for x in range(0, len(m), n)]; mx = max(e) or 1
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-af', 'alimiter=limit=0.82:attack=3:release=60:level=false', '-ar', str(rate), '-c:a', 'libvorbis', '-q:a', str(q), f], input=y.astype(np.float32).tobytes(), check=True)
    return [round(len(y) / SR, 2), ''.join('0' if x < mx * .07 else str(min(9, 1 + int(x / mx * 8.9))) for x in e), 3]
def eq(a, pts): # частотная кривая: [(Гц, дБ)…]
    n = len(a) + 4096; f = np.fft.rfftfreq(n, 1 / SR); g = np.interp(np.log(np.maximum(f, 10)), [np.log(p[0]) for p in pts], [p[1] for p in pts])
    return np.fft.irfft(np.fft.rfft(a, n) * 10 ** (g / 20), n)[:len(a)]
def loud(a): # громкость на слух, LUFS с отсечкой пауз
    k = eq(a, [(20, -40), (60, -4), (120, 0), (1200, 0), (2500, 4), (16000, 4)]); w = int(.1 * SR); m = np.array([np.mean(k[i:i + w] ** 2) for i in range(0, max(1, len(k) - w), w // 2)]) + 1e-12; m = m[m > m.max() * 10 ** -2.2]; return -.691 + 10 * np.log10(m.mean())
def env(a, ms): w = int(ms * SR / 1000); return np.sqrt(np.convolve(a * a, np.ones(w) / w, 'same') + 1e-12)
def trim(a):
    e = env(a, 15); i = np.where(e > max(.0025, np.percentile(e, 95) * .035))[0]
    if not len(i): return a
    a = a[max(0, i[0] - int(.045 * SR)):i[-1] + int(.11 * SR)].copy(); f, t = int(.006 * SR), int(.05 * SR); a[:f] *= np.linspace(0, 1, f); a[-t:] *= np.linspace(1, 0, t) ** 2; return a
def slow(R, n, hz): k = max(4, int(n / SR * hz) + 3); return np.interp(np.arange(n), np.linspace(0, n, k), R.uniform(0, 1, k))
def radio(a, lv, seed): # lv: 0 хорошо слышно … 3 чужой голос на волне
    R = np.random.default_rng(seed); a = a / np.percentile(env(a, 30), 95); lead, tail = int((.24 + .05 * lv) * SR), int(.34 * SR); hi = 3300 - 330 * lv
    band = [(60, -70), (220, -30), (330, -4), (480, 0), (900, 1), (1500, 5), (2100, 4), (hi, -3), (hi * 1.3, -30), (hi * 2, -70)]
    v = eq(np.concatenate([np.zeros(lead), a, np.zeros(tail)]), band); n = len(v); e = env(v, 25); v = v * (np.maximum(e, .06) ** -.45); d = 1.7 + .55 * lv; v = np.tanh(v * d + .22) - np.tanh(.22); v = eq(v, [(60, -60), (260, -12), (400, 0), (hi, 0), (hi * 1.5, -24), (hi * 2.4, -70)]); v /= np.percentile(env(v, 30), 95)
    if lv: v *= 1 - (.16 * lv) * slow(R, n, 1.6 + lv) ** 2 - .05 * lv * np.sin(2 * np.pi * (4.7 + lv) * np.arange(n) / SR) * slow(R, n, 1)
    ab = env(v, 80); nz = eq(R.normal(0, 1, n), [(60, -60), (300, -6), (700, 0), (2600, 2), (hi * 1.1, -4), (hi * 1.8, -50)]); nz /= nz.std(); amp = .030 * 1.75 ** lv * (1 - .55 * np.minimum(1, ab)) * (.7 + .6 * slow(R, n, 2.5))
    cr = np.zeros(n + 2000)
    for _ in range(R.poisson((3 + 7 * lv) * n / SR)): i = R.integers(0, n); m = R.integers(20, 160); cr[i:i + m] += R.normal(0, 1, m) * np.exp(-np.arange(m) / (m / 4)) * R.exponential(.16 + .07 * lv)
    y = v * .9 + nz * amp + eq(cr[:n], [(60, -40), (400, 0), (hi * 1.2, 0), (hi * 2, -40)])
    if lv >= 2: f = 760 + 520 * slow(R, n, .7); y += .012 * lv * np.sin(2 * np.pi * np.cumsum(f) / SR) * slow(R, n, 1.2) # свист соседней волны
    on, off = int(.05 * SR), n - int(.14 * SR); g = np.zeros(n); g[on:off] = 1; y *= np.convolve(g, np.ones(90) / 90, 'same')
    def click(i, k): m = 700; t = np.arange(m) / SR; y[i:i + m] += k * (np.sin(2 * np.pi * 430 * t) * np.exp(-t * 420) + .6 * R.normal(0, 1, m) * np.exp(-t * 900))
    q = int(.085 * SR); y[off - q:off] += nz[off - q:off] * .16 * np.linspace(1, .5, q); click(on, .5); click(off, .42) # нажали кнопку … «кшш», отпустили
    return y, np.concatenate([np.zeros(lead), a, np.zeros(tail)])
def door(a, seed): # сквозь дверь и ветер
    R = np.random.default_rng(seed); a = a / np.percentile(env(a, 30), 95); a = np.concatenate([np.zeros(int(.22 * SR)), a, np.zeros(int(.4 * SR))]); n = len(a)
    v = eq(a, [(60, -14), (140, -3), (260, 2), (700, 1), (1300, -5), (2200, -11), (3800, -20), (7000, -38), (12000, -60)]); d = int(.013 * SR); v[d:] += .28 * v[:-d] # железо тамбура чуть отзывается
    w = eq(R.normal(0, 1, n), [(40, -30), (180, -6), (420, 0), (800, -8), (1800, -22), (6000, -50)]); w /= w.std(); w *= .075 * (.45 + slow(R, n, 1.1)); f = int(.18 * SR); w[:f] *= np.linspace(0, 1, f); w[-f:] *= np.linspace(1, 0, f); return v + w, a
def lvl(i): return min(3, [0, .3, .8, 1.2, 2, 1.6, 2.2][i // 3]) if i < 21 else 2.5 if i < 24 else [2.4, 1.2, 1.2][min(2, i - 24)] # строки рации идут по ночам
if __name__ == '__main__':
    if sys.argv[1] == 'толпа': # eleven.py толпа СПИСКИ КУДА: прежние записи случайных пассажиров «за дверью» — тоже глухо; потом crowd.py
        L, OUT = sys.argv[2:4]; os.makedirs(OUT + '/ru', exist_ok=True); J = OUT + '/ru.json'; rec = json.load(open(J)) if os.path.exists(J) else {}; C = json.load(open(H + '/../godot/voices/ru_crowd.json'))['k']; n = 0
        for v, t, k, *_ in json.load(open(L + '/lines_ru.json')):
            if len(v) != 2 or t not in DOOR or k not in C or len(C[k]) > 5: continue
            r = C[k]; f = open(H + f'/../godot/voices/crowd/{r[2]}.bin', 'rb'); f.seek(r[3]); y, m = door(load_b(f.read(r[4])), int(k[:8], 16)); rec[k] = save(y * 10 ** ((-18.5 - loud(y)) / 20), m, f'{OUT}/ru/{k}.ogg', 24000, 0) + ['дверь']; n += 1
        json.dump(rec, open(J, 'w'), ensure_ascii=False); print('толпа за дверью', n); J = H + '/../godot/voices/ru.json'; old = json.load(open(J)); n = 0
        for v, t, k, *_ in json.load(open(L + '/lines_ru.json')): # именные без записи ElevenLabs: их крик с подножки тоже из-за двери
            if len(v) == 2 or t not in DOOR or old.get(k, [0, 0, 3])[2] == 3 or len(old[k]) > 3: continue
            f = H + f'/../godot/voices/ru/{k}.ogg'; y, m = door(load(f), int(k[:8], 16)); old[k] = save(y * 10 ** ((-18.5 - loud(y)) / 20), m, f, 32000, 2)[:2] + [2, 'дверь']; n += 1
        json.dump(old, open(J, 'w'), ensure_ascii=False); print('именные за дверью', n); sys.exit()
    src, L, OUT = sys.argv[1:4]; only = sys.argv[4].split(',') if len(sys.argv) > 4 else None; os.makedirs(OUT + '/ru', exist_ok=True); J = OUT + '/ru.json'; rec = json.load(open(J)) if os.path.exists(J) else {}; ri = -1; todo = {}
    for f in ('lines_ru', 'lines_cast'):
        for v, t, k, *_ in json.load(open(f'{L}/{f}.json')):
            if v == 'radio': ri += 1
            w = f'{src}/{v}/{k}.wav'
            if (not only or v in only) and os.path.exists(w): todo.setdefault(v, []).append((k, t, w, ri))
    for v, q in todo.items():
        g = json.load(open(f'{src}/{v}/gen.json')) if os.path.exists(f'{src}/{v}/gen.json') else {}; A = {k: trim(load(w)) for k, t, w, i in q}; LU = {k: loud(a) for k, a in A.items()}; avg = {}
        for k in LU: avg.setdefault(g.get(k), []).append(LU[k])
        for k, t, w, i in q:
            a = A[k]; seed = int(k[:8], 16); fx = 'рация' if v == 'radio' else 'дверь' if t in DOOR else ''
            y, m = radio(a, lvl(i), seed) if fx == 'рация' else door(a, seed) if fx else (eq(a, [(30, -30), (70, -3), (110, 0), (20000, 0)]), a)
            base = -18.5 if fx else -18 + float(np.clip((LU[k] - np.mean(avg[g.get(k)])) * .45, -3, 2)) # шёпот остаётся тише, крик громче
            rec[k] = save(y * 10 ** ((base - loud(y)) / 20), m, f'{OUT}/ru/{k}.ogg', 32000, 2) + ([fx] if fx else [])
        print(v, len(q), 'реплик,', sum(1 for k, *_ in q if len(rec[k]) > 3), 'с обработкой по месту', flush=True); json.dump(rec, open(J, 'w'), ensure_ascii=False)
