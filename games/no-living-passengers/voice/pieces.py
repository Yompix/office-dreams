# pieces.py: случайные пассажиры дешевле. Фразы-шаблоны («Гельт. Соседи разъехались…», «Торвик. Соседи разъехались…») делим на предложения, повторяющееся пишем один раз: 19 700 знаков на голос вместо 22 800.
#   python3 voice/pieces.py текст СПИСКИ ПАПКА m2 f2 …  → ПАПКА/<голос>_<n>.txt (готовые тексты для creative_generate_speech) и ПАПКА/lines_ru.json + lines_cast.json (список кусков для cut.py)
#   python3 voice/cut.py m2 ПАПКА КУСКИ СТАТУС.json…    → КУСКИ/m2/*.wav
#   python3 voice/pieces.py склеить СПИСКИ КУСКИ НАРЕЗКА m2 f2 … → НАРЕЗКА/m2/<ключ>.wav + gen.json, дальше eleven.py и crowd.py как обычно
import json, re, sys, os, hashlib, difflib, collections, subprocess
NUM = [('613-го', 'шестьсот тринадцатого'), ('613-й', 'шестьсот тринадцатый'), ('613', 'шестьсот тринадцать'), ('№ ', 'номер '), ('12.01', 'двенадцатое января'), ('13.01', 'тринадцатое января'), ('14.01', 'четырнадцатое января'), ('15.01', 'пятнадцатое января'), ('16.01', 'шестнадцатое января'), ('17.01', 'семнадцатое января'), ('18.01', 'восемнадцатое января'), ('40 км', 'сороковой километр'), ('Х. А. Вот', 'Хэ, а, вот')]
def num(t):
    for a, b in NUM: t = t.replace(a, b)
    return t
spl = lambda t: [p.strip() for p in re.findall(r'.+?(?:[.!?…]+(?=\s|$)|$)\s*', t) if p.strip()]
pid = lambda p: hashlib.sha1(p.encode()).hexdigest()[:12]
def plan(D, v): # реплики голоса и их куски
    L = [(k, num(t)) for r, t, k, *_ in json.load(open(D + '/lines_ru.json')) if r == v]; c = collections.Counter(p for _, t in L for p in set(spl(t))); out = {}
    for k, t in L:
        P = spl(t); r = []
        for p in P:
            s = c[p] > 1 and len(p) >= 5
            if r and not s and not r[-1][1]: r[-1] = (r[-1][0] + ' ' + p, False)
            elif r and s and r[-1][1] and sum(r[-1][0] + ' ' + p in u for _, u in L) == c[p]: r[-1] = (r[-1][0] + ' ' + p, True)
            else: r.append((p, s))
        out[k] = [x[0][0].upper() + x[0][1:] for x in r]
    return L, out
EERIE = set() # номера реплик m1, которые говорит «не живой»: у других голосов ищем ту же реплику по похожести
for a, b in ((17, 26), (42, 51), (70, 71), (78, 89), (96, 100), (104, 106), (115, 120), (130, 135), (155, 161), (166, 169), (172, 175), (278, 327), (331, 333), (337, 339), (343, 345), (349, 351), (354, 362), (367, 367), (374, 377), (418, 426), (429, 432)): EERIE |= set(range(a, b + 1))
def texts(D, v, mx=3000):
    M = [t for _, t in plan(D, 'm1')[0]]; L, o = plan(D, v); seen = set(); A = [[], []]; B = []
    for i, (k, t) in enumerate(L):
        j = i if v == 'm1' else max(range(max(0, i - 9), min(len(M), i + 10)), key=lambda j: difflib.SequenceMatcher(None, M[j], t, autojunk=False).ratio())
        for p in o[k]:
            if p not in seen: seen.add(p); A[j in EERIE].append(p)
    for e, X in enumerate(A):
        s = sum(len(x) + 2 for x in X); s /= -(-s // mx); cur = []; c = 0
        for x in X:
            if cur and c + len(x) + 2 > s + 40: B.append((e, cur)); cur = []; c = 0
            cur.append(x); c += len(x) + 2
        if cur: B.append((e, cur))
    return [('[flat, eerie] ' if e else '[tired] ') + '\n\n'.join(X) for e, X in B], sorted(seen)
if __name__ == '__main__':
    if sys.argv[1] == 'текст':
        D, O = sys.argv[2:4]; os.makedirs(O, exist_ok=True); W = []
        for v in sys.argv[4:]:
            T, P = texts(D, v); W += [[v, p, pid(p)] for p in P]; print(v, 'текстов', len(T), 'кусков', len(P), 'знаков', sum(map(len, T)))
            for i, t in enumerate(T): open(f'{O}/{v}_{i}.txt', 'w').write(t)
        json.dump(W, open(O + '/lines_ru.json', 'w'), ensure_ascii=False); json.dump([], open(O + '/lines_cast.json', 'w'))
    else:
        import numpy as np
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from eleven import load, trim, loud, SR
        D, I, O = sys.argv[2:5]
        for v in sys.argv[5:]:
            L, o = plan(D, v); os.makedirs(f'{O}/{v}', exist_ok=True); G = json.load(open(f'{I}/{v}/gen.json')); g = {}; C = {}; bad = []
            for k, t in L:
                P = [pid(p) for p in o[k]]
                if any(not os.path.exists(f'{I}/{v}/{p}.wav') for p in P): bad.append(t); continue
                for p in P:
                    if p not in C: a = trim(load(f'{I}/{v}/{p}.wav')); C[p] = (a, loud(a))
                m = max(P, key=lambda p: len(C[p][0])); y = []; # куски — к громкости самого длинного, между ними обычная пауза на точке
                for p in P:
                    a, l = C[p]; a = a * 10 ** (np.clip(C[m][1] - l, -5, 5) / 20); y += ([np.zeros(int((.2 + .08 * (int(k[:4], 16) % 3) / 2) * SR))] if y else []) + [a]
                subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', f'{O}/{v}/{k}.wav'], input=np.concatenate(y).astype(np.float32).tobytes(), check=True); g[k] = G[m]
            json.dump(g, open(f'{O}/{v}/gen.json', 'w'), indent=0); print(v, 'реплик', len(g), 'из', len(L), 'нет:', bad)
