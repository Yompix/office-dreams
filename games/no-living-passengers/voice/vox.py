# vox.py ru|en папка_фраз [голос,голос]: озвучка сюжета моделью VoxCPM2 (Apache 2.0, 48 кГц) через llama-tts. Готовое не переписывает, можно прервать и продолжить.
# Первый запуск придумывает каждому голосу образец по описанию (voices.json) (высоту держит по старому образцу из samples/) и кладёт его в samples2/, дальше все фразы говорит этот же голос. VOX — папка с моделью и программой, T — потоки.
import json, sys, os, re, subprocess, difflib, tempfile
import numpy as np
H = os.path.dirname(os.path.abspath(__file__)); lang, L = sys.argv[1:3]; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None; X = os.environ.get('VOX', '/home/user/tts2'); T = os.environ.get('T', '4'); STEPS = os.environ.get('STEPS', '0'); SR = int(os.environ.get('RATE', '32000')); Q = os.environ.get('Q', '2') # случайные пассажиры: RATE=24000 Q=0 STEPS=6, потом voice/crowd.py
V = json.load(open(H + '/voices.json')); G = os.environ.get('OUT', H + '/../godot/voices'); OUT = f'{G}/{lang}'; J = f'{G}/{lang}.json'; SM = H + '/samples2'; os.makedirs(OUT, exist_ok=True); os.makedirs(SM, exist_ok=True); rec = json.load(open(J)) if os.path.exists(J) else {}; W1 = os.path.join(tempfile.mkdtemp(), 'a.wav')
NUM = {'ru': [('613-го', 'шестьсот тринадцатого'), ('613-й', 'шестьсот тринадцатый'), ('613', 'шестьсот тринадцать'), ('№ ', 'номер '), ('12.01', 'двенадцатое января'), ('13.01', 'тринадцатое января'), ('14.01', 'четырнадцатое января'), ('15.01', 'пятнадцатое января'), ('16.01', 'шестнадцатое января'), ('17.01', 'семнадцатое января'), ('18.01', 'восемнадцатое января'), ('40 км', 'сороковой километр'), ('Х. А. Вот', 'Хэ, а, вот')], 'en': [('613', 'six thirteen'), ('No. ', 'number ')]}[lang]
BASE = {'ru': 'Снег идёт уже сорок дней, а поезд всё едет. Говорят, у моря теплее.', 'en': 'It has been snowing for forty days, and the train just keeps going. They say it is warmer by the sea.'}
OLD = {'ru': 'Ох, ноги мои, ноги. Сорок дней метёт, а поезд всё едет и едет. Садись рядом, погреемся.', 'en': 'Oh, my poor old legs. Forty days of snow, and the train just keeps on going. Sit by me, let us get warm.'} # старикам свой текст: на нём голос выходит старческий
from faster_whisper import WhisperModel
W = WhisperModel('small', device='cpu', compute_type='int8', cpu_threads=2)
DIG = [-1] + [i for i in range(W.hf_tokenizer.token_to_id('<|endoftext|>')) if re.search(r'\d', W.hf_tokenizer.decode([i]))] # проверка пишет числа словами, как в тексте
norm = lambda t: re.sub(r'[^\w ]+', ' ', t.lower().replace('ё', 'е')).split()
close = lambda a, b: difflib.SequenceMatcher(None, ' '.join(norm(a)), ' '.join(norm(b)), autojunk=False).ratio()
def load(f, sr): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(sr), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32)
def trim(a):
    if not len(a): return a # модель убили из-за памяти: реплику возьмёт следующий запуск
    e = np.sqrt(np.convolve(a * a, np.ones(640) / 640, 'same')); i = np.where(e > max(.006, e.max() * .03))[0]; return a[max(0, i[0] - 1900):i[-1] + 3200] if len(i) else a
def f0(a): # высота голоса, Гц: чтобы персонаж не заговорил чужим голосом
    r = []; e = np.sqrt(np.mean(a ** 2))
    for i in range(0, len(a) - 1024, 320):
        x = a[i:i + 1024]
        if np.sqrt(np.mean(x ** 2)) < e * .4: continue
        c = np.fft.irfft(np.abs(np.fft.rfft((x - x.mean()) * np.hanning(1024), 2048)) ** 2); c /= c[0] + 1e-9; l = 40 + np.argmax(c[40:267])
        if c[l] > .45: r.append(16000 / l)
    return float(np.median(r)) if r else 0.0
def age(a): # насколько голос старческий: дрожь высоты и хрип (на слух не слышим, меряем)
    r = []; q = []; e = np.sqrt(np.mean(a ** 2))
    for i in range(0, len(a) - 800, 160):
        x = a[i:i + 800]
        if np.sqrt(np.mean(x ** 2)) < e * .5: r.append(0); continue
        c = np.fft.irfft(np.abs(np.fft.rfft((x - x.mean()) * np.hanning(800), 2048)) ** 2); c /= c[0] + 1e-9; l = 40 + np.argmax(c[40:267]); q.append(c[l]); r.append(16000 / l if c[l] > .4 else 0)
    r = np.array(r); d = [abs(np.log2(r[i + 1] / r[i])) for i in range(len(r) - 1) if r[i] and r[i + 1] and abs(np.log2(r[i + 1] / r[i])) < .3]
    return float(np.mean(d) * 1200) if d else 0.0, float(np.mean(q)) # дрожь в центах за 10 мс, чистота 0..1
P = None
def gen(d, s, seed, ref=None): # программа держит модель в памяти и читает фразы строками (правка VOX_LOOP, voice/llama-tts-loop.patch); упала — запускаем заново
    global P
    for _ in range(2):
        if os.path.exists(W1): os.remove(W1)
        if P is None or P.poll() is not None: P = subprocess.Popen([X + '/lc/src/build/bin/llama-tts', '-t', T, '-m', X + '/vox/VoxCPM2-Q8_0.gguf', '-mm', X + '/vox/mmproj-VoxCPM2-BF16.gguf', '-p', 'x'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, env={**os.environ, 'VOX_LOOP': '1'})
        try:
            P.stdin.write('\t'.join([str(seed), ref or '', W1, str(int(40 + len(s) * 1.6)), STEPS, f'({d}){s}']) + '\n'); P.stdin.flush(); r = P.stdout.readline()
            if r.startswith('OK') and os.path.exists(W1): return load(W1, 48000)
        except BrokenPipeError: pass
    return np.zeros(0, np.float32)
def hear(a48): a = np.interp(np.arange(0, len(a48), 3), np.arange(len(a48)), a48).astype(np.float32); return ' '.join(x.text for x in W.transcribe(a, language=lang, beam_size=1, suppress_tokens=DIG)[0]), f0(a)
known = {}
OK = float(os.environ.get('OK', '.86')); SEEDS = [int(x) for x in os.environ.get('SEEDS', '7,21,77,5,33,101').split(',')] # перезапись плохих: OK=.95 SEEDS=другие OUT=отдельная папка
def ref(v):
    f = f'{SM}/{v}_{lang}.flac'
    if not os.path.exists(f) and V[v].get('old'):
        best = None
        for seed in (11, 42, 5):
            a = trim(gen(V[v]['d'], OLD[lang], seed)); g = f'{SM}/{v}_{lang}.s{seed}.flac'
            if len(a) < 48000: continue
            got, h = hear(a); q = close(OLD[lang], got); j, cl = age(np.interp(np.arange(0, len(a), 3), np.arange(len(a)), a)); sc = min(q, .9) + j / 60 - cl * .6 - (.5 if V[v]['g'] == 'm' and h > 190 or V[v]['g'] == 'f' and h < 140 else 0)
            print(f'проба {v} s{seed}: слышно {q:.2f}, {h:.0f} Гц, дрожь {j:.0f}, чистота {cl:.2f}, {len(a) / 48000:.1f} с, итог {sc:.2f}', flush=True); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '48000', '-ac', '1', '-i', '-', os.environ.get('TRY', '/tmp') + '/' + os.path.basename(g)], input=a.tobytes(), check=True)
            if best is None or sc > best[0]: best = (sc, a)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '48000', '-ac', '1', '-i', '-', f], input=best[1].tobytes(), check=True)
    if not os.path.exists(f):
        t = BASE[lang]; best = None
        old = f'{H}/samples/{v}_{lang}.flac'; want = f0(load(old, 16000)) if os.path.exists(old) else 0 # прежний голос роли: новый держится его высоты
        oldw = os.path.join(os.path.dirname(W1), 'old_' + v + '.wav')
        if want: subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', old, '-t', '8', oldw], check=True)
        else: oldw = None
        for seed in (11, 42, 5):
            a = trim(gen(V[v]['d'], t, seed, None if seed == 11 else oldw)) # не попал в высоту — берём тембр прежнего голоса, говорит новая модель
            if len(a) < 48000: continue
            got, h = hear(a); off = abs(np.log2(h / want)) if h and want else .5; q = close(t, got) - off * .5
            if best is None or q > best[0]: best = (q, a, h, seed)
            if close(t, got) > .9 and off < .4: break
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '48000', '-ac', '1', '-i', '-', f], input=best[1].tobytes(), check=True); print(f'ОБРАЗЕЦ {v} {best[0]:.2f} {best[2]:.0f}/{want:.0f} Гц s{best[3]}', flush=True)
    w = os.path.join(os.path.dirname(W1), v + '.wav'); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, w], check=True); return w, f0(load(f, 16000))
if L == 'refs': # только образцы: vox.py ru refs
    for v in V:
        if v != '_' and (not re.match(r'[mf]\d$', v) or V[v].get('old')) and (not only or v in only): ref(v)
    sys.exit()
for v, t, k, *_ in json.load(open(f'{L}/lines_{lang}.json')):
    if v not in V or re.match(r'[mf]\d$', v) and not only or only and v not in only or rec.get(k, [0, 0, 0])[2] in (2, 3) and os.path.exists(f'{OUT}/{k}.ogg'): continue
    if v not in known: known[v] = ref(v)
    s = t
    for a, b in NUM: s = s.replace(a, b)
    s = s[0].upper() + s[1:]
    if re.search(r'\d', s): print(f'ЦИФРЫ НЕ ПРОПИСАНЫ СЛОВАМИ {v} | {t}', flush=True) # цифры модель читает по-английски: дописать в NUM
    best = None; w, h0 = known[v]
    for n, seed in enumerate(SEEDS):
        if n > 2 and best and best[0] >= OK - .07: break # явно плохое (съедено начало) пробуем ещё трижды
        a = trim(gen(V[v]['d'], s, seed, w))
        if len(a) < 4800: continue
        got, h = hear(a); q = close(s, got); cps = len(s) / (len(a) / 48000)
        if cps < 6 and len(s) > 25: q -= .15
        if h and h0 and abs(np.log2(h / h0)) > .42: q -= .2 # ушёл больше чем на пять полутонов
        if best is None or q > best[0]: best = (q, a, got, seed, cps, h)
        if q > OK: break
    if best is None: print(f'НЕ ВЫШЛО {v} | {t}', flush=True); continue
    q, a, got, seed, cps, h = best; f = 'highpass=f=350,lowpass=f=2900,acompressor=threshold=-24dB:ratio=8:makeup=6,volume=6dB,alimiter=limit=0.8,' if V[v].get('fx') == 'radio' else ''
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '48000', '-ac', '1', '-i', '-', '-af', f + 'loudnorm=I=-18:TP=-2:LRA=9', '-ar', str(SR), '-c:a', 'libvorbis', '-q:a', Q, f'{OUT}/{k}.ogg'], input=a.tobytes(), check=True)
    n = 1920; e = [float(np.sqrt(np.mean(a[i:i + n] ** 2))) for i in range(0, len(a), n)]; m = max(e) or 1; rec[k] = [round(len(a) / 48000, 2), ''.join('0' if x < m * .07 else str(min(9, 1 + int(x / m * 8.9))) for x in e), 2]   # 2 — новая модель
    json.dump(rec, open(J + '.t', 'w')); os.replace(J + '.t', J); print(f'{v} {q:.2f} {cps:.0f}зн/с {h:.0f}/{h0:.0f}Гц s{seed} | {t}' + ('' if q > .86 else f'  <<< СЛЫШНО: {got}'), flush=True)
print('ГОТОВО', lang)
