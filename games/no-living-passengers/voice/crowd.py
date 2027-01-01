# crowd.py папка: реплики случайных пассажиров (папка/ru/*.ogg и папка/ru.json от vox.py) → godot/voices/crowd/<голос>.bin и godot/voices/ru_crowd.json.
# Рядом со списком может лежать lines_cast.json: общие реплики голосами именных пассажиров, они складываются так же.
# Голос — один файл: ogg подряд, в списке [длина, рот, голос, откуда, сколько байт]. В браузере эти файлы догружаются отдельно (web/pack.js, snd.gd). Прежние записи остаются, если новой нет, а текст ещё в игре.
import json, sys, os, hashlib
H = os.path.dirname(os.path.abspath(__file__)); G = H + '/../godot/voices'; C = G + '/crowd'; J = G + '/ru_crowd.json'; src = sys.argv[1]; lines = [l for l in json.load(open(sys.argv[2])) if len(l[0]) == 2]; cast = os.path.join(os.path.dirname(sys.argv[2]), "lines_cast.json"); lines += json.load(open(cast)) if os.path.exists(cast) else []; os.makedirs(C, exist_ok=True)
new = json.load(open(src + '/ru.json')); old = json.load(open(J)) if os.path.exists(J) else {'v': {}, 'k': {}}; keep = {v: open(f'{C}/{v}.bin', 'rb').read() for v in old['v']}; out = {'v': {}, 'k': {}}; B = {}; miss = 0
wait = [v for v, e in json.load(open(H + '/eleven.json')).items() if 'ещё не записан' in e.get('теги', '')] # голос ещё не записан в ElevenLabs: старые записи VoxCPM2 не берём, он говорит на выдуманном языке (babble.py)
for v, t, k, *_ in lines:
    if k in out['k'] or v in wait and k not in new: continue
    f = f'{src}/ru/{k}.ogg'
    if k in new and os.path.exists(f): d = open(f, 'rb').read(); r = new[k]
    elif k in old['k']: r = old['k'][k]; d = keep[r[2]][r[3]:r[3] + r[4]]
    else: miss += 1; continue
    b = B.setdefault(v, bytearray()); out['k'][k] = [r[0], r[1], v, len(b), len(d)] + (r[3:] if k in new and os.path.exists(f) else r[5:]); b += d
for v, b in B.items(): open(f'{C}/{v}.bin', 'wb').write(b); out['v'][v] = [f"v-{v}-{hashlib.sha1(b).hexdigest()[:8]}.bin", len(b)]
for f in os.listdir(C):
    if f.endswith('.bin') and f[:-4] not in B: os.remove(f'{C}/{f}')
json.dump(out, open(J, 'w'), separators=(',', ':')); print('реплик', len(out['k']), 'нет', miss, 'МБ', round(sum(map(len, B.values())) / 1e6, 1), {v: len(b) // 1000 for v, b in B.items()})
