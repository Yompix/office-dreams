# babble.py ПАПКА [голоса]: речь на выдуманном языке для тех, у кого нет записанных реплик (английский и украинский — все, русский — голоса не из ElevenLabs).
# Слоги придумывает сам, говорит VoxCPM2 голосами m1…f4 (образцы samples2/), кладёт ПАПКА/<голос>/<вид><номер>.wav (24 кГц). Готовое не переписывает.
# Виды: a короткая, b средняя, c длинная, q вопрос, w восклицание, z «не живой».
# babble.py сборка ПАПКА КУДА: одна громкость, тишина до целого кадра QOA, голос рации (radio) из m1. Потом godot --headless --path godot -- --tool=babble --src=КУДА → voices/babble.bin и .json.
import sys, os, json, re, random, subprocess, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); PACK = sys.argv[1] == 'сборка'; O = sys.argv[2] if PACK else sys.argv[1]; VS = sys.argv[2].split(',') if len(sys.argv) > 2 and not PACK else 'm1 f1 m2 f2 m3 f3 m4 f4'.split()
X = os.environ.get('VOX', '/home/user/tts2'); T = os.environ.get('T', '2'); V = json.load(open(H + '/voices.json'))
KINDS = {'a': (6, (2, 3), '.'), 'b': (7, (5, 7), '.'), 'c': (4, (9, 12), '.'), 'q': (5, (3, 6), '?'), 'w': (3, (2, 5), '!'), 'z': (5, (4, 7), '.')} # сколько фраз, слогов в каждой, знак
BAD = re.compile('маша|саша|даша|миша|ху|пи[зсд]|еб|бл|сук|муд|гов|жо|сра|сс|ман[дт]|гом|дик|фак|ши[тн]|кок|кун|ниг|пу[сш]|дур|гад|нац|хай|рус|укр|тру[пс]|ги[тд]|ле[рн]ин|бог|ал+ах|каки|пук')
REAL = set(re.findall(r'[а-яё]+', open(H + '/../godot/data/story.json').read().lower())) if os.path.exists(H + '/../godot/data/story.json') else set()
def word(R, n):
    while True:
        w = ''.join(R.choice('ввррттлллннммсскдгшйх') + R.choice('аааоооууэии') for _ in range(n)) + R.choice(['', '', 'н', 'р', 'л', 'с', 'м'])
        if R.random() < .25: w = R.choice('аоэу') + w
        if w not in REAL and not BAD.search(w) and not re.search(r'(.)\1|й[иэ]', w): return w
def phrase(R, k):
    n = R.randint(*KINDS[k][1]); W = []
    while n > 0: q = min(n, R.choice([1, 2, 2, 3])); W.append(word(R, q)); n -= q
    if len(W) > 3: W[len(W) // 2 - 1] += ','
    s = ' '.join(W); return s[0].upper() + s[1:] + KINDS[k][2]
def load(f, sr): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(sr), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32)
def trim(a):
    e = np.sqrt(np.convolve(a * a, np.ones(480) / 480, 'same')); i = np.where(e > max(.006, e.max() * .05))[0]; return a[max(0, i[0] - 480):i[-1] + 1200] if len(i) else a[:0]
def f0(a):
    r = []; e = np.sqrt(np.mean(a ** 2))
    for i in range(0, len(a) - 1536, 480):
        x = a[i:i + 1536]
        if np.sqrt(np.mean(x ** 2)) < e * .4: continue
        c = np.fft.irfft(np.abs(np.fft.rfft((x - x.mean()) * np.hanning(1536), 4096)) ** 2); c /= c[0] + 1e-9; l = 60 + np.argmax(c[60:400])
        if c[l] > .45: r.append(24000 / l)
    return float(np.median(r)) if r else 0.0
if PACK:
    import glob
    def put(a, f):
        e = np.sqrt(np.convolve(a * a, np.ones(1200) / 1200, 'same')); a = a * 10 ** (-18 / 20) / np.sqrt(np.mean(a[e > e.max() * .15] ** 2)); p = np.abs(a).max()
        if p > .89: a = np.tanh(a / .89 * .9) / np.tanh(p / .89 * .9) * .89
        n = 240; a = a.copy(); a[:n] *= np.linspace(0, 1, n); a[-n * 3:] *= np.linspace(1, 0, n * 3); N = -(-(len(a) + 2400) // 5120) * 5120; a = np.concatenate([a, np.zeros(N - len(a))]) # пауза после фразы 0,1–0,3 с
        os.makedirs(os.path.dirname(f), exist_ok=True); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '24000', '-ac', '1', '-i', '-', '-c:a', 'pcm_s16le', '-fflags', '+bitexact', '-map_metadata', '-1', f], input=a.astype(np.float32).tobytes(), check=True)
    for f in sorted(glob.glob(f'{O}/[mf]?/[a-z][0-9]*.wav')):
        v, b = f.split('/')[-2:]; a = load(f, 24000); put(a, f'{sys.argv[3]}/{v}/{b}')
        if v == 'm1':
            r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-af', 'highpass=f=420,highpass=f=420,lowpass=f=2600,lowpass=f=2600,acompressor=threshold=-26dB:ratio=9:makeup=8,volume=7dB,alimiter=limit=0.7', '-ac', '1', '-ar', '24000', '-f', 'f32le', '-'], capture_output=True, check=True).stdout; r = np.frombuffer(r, np.float32); z = np.random.default_rng(len(a)).normal(0, 1, len(r)); z = np.convolve(z, np.ones(5) / 5, 'same'); put(r + z * .02, f'{sys.argv[3]}/radio/{b}')
    sys.exit()
P = None
def gen(d, s, seed, ref, out):
    global P
    for _ in range(2):
        if P is None or P.poll() is not None: P = subprocess.Popen([X + '/lc/src/build/bin/llama-tts', '-t', T, '-m', X + '/vox/VoxCPM2-Q8_0.gguf', '-mm', X + '/vox/mmproj-VoxCPM2-BF16.gguf', '-p', 'x'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, env={**os.environ, 'VOX_LOOP': '1'})
        try:
            P.stdin.write('\t'.join([str(seed), ref, out, str(int(40 + len(s) * 1.6)), os.environ.get('STEPS', '8'), f'({d}){s}']) + '\n'); P.stdin.flush()
            if P.stdout.readline().startswith('OK') and os.path.exists(out): return load(out, 24000)
        except BrokenPipeError: pass
    return np.zeros(0, np.float32)
REF = {'m3': 'groom', 'm4': 'beekeeper', 'f2': 'widow', 'f3': 'operator', 'f4': 'zoya'} # образцы других ролей: мужчины ниже ~140 Гц, женщины выше ~180 — на слух не спутать
MOOD = {'z': {'m': 'Flat, emotionless, slow male voice', 'f': 'Flat, emotionless, slow female voice'}, 'w': {'m': 'Frightened man, loud', 'f': 'Frightened woman, loud'}}
for v in VS:
    os.makedirs(f'{O}/{v}', exist_ok=True); ref = f'{O}/{v}/_ref.wav'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{H}/samples2/{REF.get(v, v)}_ru.flac', ref], check=True); h0 = f0(load(ref, 24000)); R = random.Random('поезд' + v); print(v, 'образец', round(h0), 'Гц', flush=True)
    for k, (n, _, _) in KINDS.items():
        for i in range(n):
            s = phrase(R, k); f = f'{O}/{v}/{k}{i}.wav'; best = None
            if os.path.exists(f): continue
            for seed in (7, 21, 77):
                a = trim(gen(MOOD.get(k, {}).get(V[v]['g'], V[v]['d']), s, seed, ref, f'{O}/{v}/_t.wav'))
                if len(a) < 6000: continue
                syl = len(re.findall('[аоуэи]', s)); d = len(a) / 24000; h = f0(a); off = abs(np.log2(h / h0)) if h else 1; q = -off - abs(np.log2(d / syl / (.24 if k == 'z' else .19))) * .5 # та же высота голоса, обычный темп
                if best is None or q > best[0]: best = (q, a, h, d)
                if off < .25 and .11 < d / syl < .36: break
            if best is None: print('НЕ ВЫШЛО', v, k, s, flush=True); continue
            a = best[1]; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '24000', '-ac', '1', '-i', '-', f], input=a.tobytes(), check=True); print(v, k, i, f'{best[3]:.2f} с {best[2]:.0f} Гц', s, flush=True)
print('ГОТОВО')
