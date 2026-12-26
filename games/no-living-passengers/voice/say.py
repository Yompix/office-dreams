# say.py ru|en папка_фраз папка_образцов [голос,голос]: озвучить все фразы. Сначала запустить tts-server (см. voice/README.md). Готовое не переписывает, можно прервать и продолжить.
import json, sys, os, base64, io, re, subprocess, urllib.request, threading, difflib, wave
import numpy as np
H = os.path.dirname(os.path.abspath(__file__)); lang, L, O = sys.argv[1:4]; only = sys.argv[4].split(',') if len(sys.argv) > 4 else None; P = os.environ.get('PORT', '8080')
V = json.load(open(H + '/voices.json')); G = os.environ.get('OUT', H + '/../godot/voices'); OUT = f'{G}/{lang}'; J = f'{G}/{lang}.json'; os.makedirs(OUT, exist_ok=True); rec = json.load(open(J)) if os.path.exists(J) else {}
NUM = {'ru': [('613-го', 'шестьсот тринадцатого'), ('613-й', 'шестьсот тринадцатый'), ('613', 'шестьсот тринадцать'), ('№ ', 'номер ')], 'en': [('613', 'six thirteen')]}[lang]
from faster_whisper import WhisperModel
W = WhisperModel('small', device='cpu', compute_type='int8', cpu_threads=2)
op = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def post(p, d): return op.open(urllib.request.Request(f'http://127.0.0.1:{P}/v1/audio/{p}', json.dumps(d).encode(), {'Content-Type': 'application/json'}), timeout=600).read()
def norm(t): return re.sub(r'[^\w ]+', ' ', t.lower().replace('ё', 'е')).split()
def close(a, b): return difflib.SequenceMatcher(None, ' '.join(norm(a)), ' '.join(norm(b)), autojunk=False).ratio()
def pcm(b): w = wave.open(io.BytesIO(b)); return np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32) / 32768 # 24 кГц моно
def trim(a): # убрать тишину по краям, оставить 60 мс
    e = np.sqrt(np.convolve(a * a, np.ones(480) / 480, 'same')); i = np.where(e > max(.006, e.max() * .03))[0]; return a[max(0, i[0] - 1440):i[-1] + 2400] if len(i) else a
def ref(v): # образец короче = быстрее: берём первые предложения, 4–8 с. Место разреза — пауза после слова, которое услышала распознавалка
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{O}/{v}_{lang}.flac', '-f', 'wav', '-bitexact', '-'], capture_output=True, check=True).stdout; t = open(f'{O}/{v}_{lang}.txt').read(); w0 = wave.open(io.BytesIO(b)); a = np.frombuffer(w0.readframes(w0.getnframes()), '<i2')
    f = np.interp(np.arange(0, len(a), 1.5), np.arange(len(a)), a / 32768).astype(np.float32); ws = [w for x in W.transcribe(f, language=lang, word_timestamps=True)[0] for w in x.words]; n = 0
    for p in re.split(r'(?<=[.!?])\s+', t):
        n += len(p.split()); u = ' '.join(t.split()[:n])
        for i in range(max(1, n - 2), min(len(ws), n + 3)):
            if norm(ws[i - 1].word)[-1:] == norm(p)[-1:] and 4 <= ws[i - 1].end <= 8 and ws[i].start - ws[i - 1].end > .1:
                c = int((ws[i - 1].end + min(.35, (ws[i].start - ws[i - 1].end) / 2)) * 24000); o = io.BytesIO(); w1 = wave.open(o, 'wb'); w1.setparams((1, 2, 24000, 0, 'NONE', '')); w1.writeframes(a[:c].tobytes()); w1.close(); print(f'образец {v}: {c / 24000:.1f} с | {u}', flush=True); return o.getvalue(), u
    print(f'образец {v}: целиком {len(a) / 24000:.1f} с', flush=True); return b, t
known = set(); bad = []
for v, t, k, *_ in json.load(open(f'{L}/lines_{lang}.json')):
    if v not in V or (only and v not in only) or k in rec and os.path.exists(f'{OUT}/{k}.ogg'): continue
    if not os.path.exists(f'{O}/{v}_{lang}.flac'): continue
    if v not in known: b, rt = ref(v); post('voices', {'name': v, 'ref_text': rt, 'wav_b64': base64.b64encode(b).decode()}); known.add(v)
    s = t
    for a, b in NUM: s = s.replace(a, b)
    best = None
    for seed in (7, 21, 77): # до трёх попыток: распознавалка должна услышать тот же текст, темп должен быть человеческий
        a = trim(pcm(post('speech', {'input': s, 'voice': v, 'language': 'Russian' if lang == 'ru' else 'English', 'response_format': 'wav', 'seed': seed, 'max_new_tokens': int(60 + len(s) * 2.2)})))
        got = ' '.join(x.text for x in W.transcribe(np.interp(np.arange(0, len(a), 1.5), np.arange(len(a)), a).astype(np.float32), language=lang, beam_size=1)[0]); q = close(s, got); cps = len(s) / (len(a) / 24000)
        if cps < 6 and len(s) > 25: q -= .15
        if best is None or q > best[0]: best = (q, a, got, seed, cps)
        if q > .88: break
    q, a, got, seed, cps = best; f = 'highpass=f=350,lowpass=f=2900,acompressor=threshold=-24dB:ratio=8:makeup=6,volume=6dB,alimiter=limit=0.8,' if V[v].get('fx') == 'radio' else ''
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '24000', '-ac', '1', '-i', '-', '-af', f + 'loudnorm=I=-18:TP=-2:LRA=9', '-ar', '24000', '-c:a', 'libvorbis', '-q:a', '2', f'{OUT}/{k}.ogg'], input=a.tobytes(), check=True)
    n = 960; e = [float(np.sqrt(np.mean(a[i:i + n] ** 2))) for i in range(0, len(a), n)]; m = max(e) or 1; rec[k] = [round(len(a) / 24000, 2), ''.join('0' if x < m * .07 else str(min(9, 1 + int(x / m * 8.9))) for x in e)]
    json.dump(rec, open(J + '.t', 'w')); os.replace(J + '.t', J); print(f'{v} {q:.2f} {cps:.0f}зн/с s{seed} | {t}' + ('' if q > .88 else f'  <<< СЛЫШНО: {got}'), flush=True)
