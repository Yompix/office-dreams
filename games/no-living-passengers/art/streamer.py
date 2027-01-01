#!/usr/bin/env python3
"""Трейлер для стримеров: сцены из godot/dev/streamer.gd + «эфир» поверх (веб-камера, чат, перемотка, обрыв связи) + своя музыка под склейки.
   python3 art/streamer.py ПАПКА_СЦЕН ru|en выход.mp4   (сцены: ruL_arrive.mkv, enL_arrive.mkv…; cold, cam_calm и cam_shock общие, из ruL_)"""
import sys, os, subprocess, random, numpy as np
from multiprocessing import Pool
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
from trailer import boom, stab, swell, drone, SR, Tape, thud, box, WARM
from short import song
W, HH, FPS = 1920, 1080, 30
# сцена, сколько секунд
CUT = [('cold', 1.3), ('rewind', 1.4), ('arrive', 4.4), ('meet', 4.2), ('docs', 4.0), ('checks', 4.2), ('stamp', 2.5), ('black', 2.3), ('car', 4.7), ('hunt', 6.95), ('cam_final', 9.4), ('off', 3.6), ('card', 8.8)]
LONG = {'meet': 5.0, 'car': 5.5, 'cam_final': 10.9} # по-английски говорят выдуманным языком, он длиннее
SHARED = ('cold', 'cam_calm', 'cam_shock')
INK, CREAM, RED, OCHRE, TEAL = (14, 12, 12), (236, 222, 184), (226, 66, 42), (214, 160, 84), (122, 168, 150)
NICK = {'ru': ['кот_в_тамбуре', 'варежка', 'туман77', 'Лёд', 'чай_с_лимоном', 'полярник', 'Мышь', 'сова_не_спит'], 'en': ['cat_in_coach', 'mitten', 'fog77', 'Icicle', 'lemon_tea', 'northbound', 'Mouse', 'owl_awake']}
TXT = {'ru': {'chat': 'ЧАТ', 'live': 'ЭФИР', 'rew': 'ДЕСЯТЬ МИНУТ НАЗАД', 'off': 'ЭФИР ПРЕРВАН', 'who': 'Попутчик', 'last': 'Я подожду вас на следующем стриме.'}, 'en': {'chat': 'CHAT', 'live': 'LIVE', 'rew': 'TEN MINUTES EARLIER', 'off': 'STREAM OFFLINE', 'who': 'The Rider', 'last': "I'll wait for you at the next stream."}}
# чат: сцена → (секунда, ru, en)
CHAT = {
 'cold': [(.0, 'не открывай', "don't open it"), (.25, 'ААААА', 'AAAAA'), (.33, 'ЧТО ЭТО', 'WHAT IS THAT'), (.42, 'ААААААА', 'AAAAAAA'), (.5, 'я ушёл', "I'm out"), (.58, 'КЛИП КЛИП КЛИП', 'CLIP IT CLIP IT'), (.68, 'мамочки', 'nope nope nope'), (.78, 'ААААА', 'AAAAA')],
 'arrive': [(.3, 'всем привет', 'hi everyone'), (.9, 'рисовка огонь', 'this art style wow'), (2.1, 'какой из них?', 'which one?'), (2.9, 'тот, что стоит', "the one who's standing"), (3.6, 'они все стоят', "they're all standing")],
 'meet': [(1.3, 'я человек, ага', 'he has a ticket'), (2.0, 'вежливый', 'so polite'), (3.0, 'мне его жалко', 'I feel bad for him')],
 'docs': [(.7, 'дата сходится', 'date checks out'), (1.4, 'билет в порядке', "ticket's fine"), (2.1, 'пускай', 'let him in'), (2.7, 'холодно же', "it's cold out"), (3.3, 'пускай уже', 'let him in already')],
 'checks': [(.4, 'стекло запотело?', 'did the glass fog?'), (1.3, 'глаза как глаза', 'eyes look fine'), (2.3, 'ЗУБЫ', 'TEETH'), (3.2, 'посчитай пальцы', 'count the fingers'), (3.7, 'да нормальный он', "he's fine")],
 'stamp': [(.05, 'ПУСКАЙ', 'LET HIM IN'), (.15, 'ПУСКАЙ', 'LET HIM IN'), (.25, 'пускай', 'let him in'), (.35, 'ПУСКАЙ', 'LET HIM IN'), (.45, 'ПУСКАЙ', 'LET HIM IN'), (.55, 'пускаааай', 'let him innn'), (.65, 'ПУСКАЙ', 'LET HIM IN'), (.75, 'ПУСКАЙ', 'LET HIM IN'), (1.55, 'стоп', 'wait'), (1.9, 'что у него с лицом', "what's with his face")],
 'black': [(.9, 'ой', 'oops'), (1.3, 'на фото был другой', 'the photo was some other guy')],
 'car': [(.5, 'он не моргает', "he isn't blinking"), (1.4, 'бабушка, уходи', 'grandma, leave'), (3.0, 'кто его пустил??', 'who let him in??'), (3.7, 'ты', 'you did')],
 'hunt': [(.7, 'свет', 'the lights'), (1.5, 'ОН ВСТАЛ', 'HE GOT UP'), (2.1, 'запри дверь', 'lock the door'), (2.6, 'ФОНАРЬ', 'FLASHLIGHT'), (3.0, 'ФОНАРЬ!!!', 'FLASHLIGHT!!!'), (3.4, 'СВЕТИ', 'USE IT'), (4.3, 'фух', 'phew'), (5.0, 'где он', 'where is he'), (5.65, 'ААААА', 'AAAAA'), (5.75, 'ААААААА', 'AAAAAAA'), (5.85, 'НЕТ', 'NO'), (5.95, 'ААААА', 'AAAAA')],
 'cam_final': [(.5, 'это было близко', 'that was close'), (1.4, 'лучший стрим', 'best stream'), (2.75, 'эм', 'um'), (3.15, 'сзади', 'behind you'), (3.6, 'СЗАДИ', 'BEHIND YOU'), (4.2, 'это не игра', "that's not the game"), (4.5, 'ОБЕРНИСЬ', 'TURN AROUND'), (4.75, 'ОБЕРНИСЬ', 'TURN AROUND'), (5.0, 'у тебя кто-то в комнате', "someone's in your room"), (5.3, 'СЗАДИ', 'BEHIND YOU'), (5.45, 'СЗАДИ СЗАДИ', 'BEHIND YOU'), (5.6, 'БЕГИ', 'RUN')]}
CAMW, CAMH, PX, PY = 384, 288, 24, 24
def font(z, w=500): f = ImageFont.truetype(FONT, z); f.set_variation_by_axes([w, 1, 2]); return f
def ttf(): # шрифт игры для Pillow
    p = os.path.join(D, 'handjet.ttf')
    if not os.path.exists(p):
        from fontTools.ttLib import TTFont
        f = TTFont(H + '/../godot/fonts/handjet.woff2'); f.flavor = None; f.save(p)
    return p
def clip(n): return f'{D}/{"ru" if n in SHARED else L}L_{n}.mkv'
def frames(n, t0, dur): # кадры сцены; кончились — держим последний
    p = subprocess.Popen(['ffmpeg', '-v', 'quiet', '-ss', f'{t0:.3f}', '-i', clip(n), '-t', f'{dur + .1:.3f}', '-vf', f'fps={FPS}', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-'], stdout=subprocess.PIPE); last = None
    while True:
        b = p.stdout.read(W * HH * 3)
        if len(b) < W * HH * 3: break
        last = Image.frombuffer('RGB', (W, HH), b, 'raw', 'RGB', 0, 1); yield last
    while True: yield last
def bubble(nick, text, col, w=CAMW): # одна строка чата
    fn, ft = font(25, 700), font(30, 500 if text != text.upper() else 750); rows = ['']; d = ImageDraw.Draw(Image.new('L', (1, 1)))
    for q in text.split(' '):
        if rows[-1] and d.textlength(rows[-1] + ' ' + q, ft) > w - 34: rows.append(q)
        else: rows[-1] = (rows[-1] + ' ' + q).strip()
    im = Image.new('RGBA', (w, 37 + 31 * len(rows))); d = ImageDraw.Draw(im); d.text((17, 2), nick, col, fn)
    for i, r in enumerate(rows): d.text((17, 29 + i * 31), r, CREAM, ft)
    return im
def timeline(): # все сообщения: (время ролика, картинка, номер сцены)
    o = []; t = 0; r = random.Random(3); last = ''
    for i, (n, d) in enumerate(CUT):
        for q in CHAT.get(n, []):
            k = r.choice([x for x in range(8) if NICK[L][x] != last]); last = NICK[L][k]; o.append((t + q[0], bubble(last, q[1 if L == 'ru' else 2], [RED, OCHRE, TEAL, (190, 130, 120)][k % 4]), i))
        t += d
    return o
def chat(im, M, now, i, x=PX, y0=PY + CAMH + 14, y1=905): # панель чата; после перемотки чат начинается заново
    lo = 0 if i < 2 else 2; M = [(a, b) for a, b, k in M if a <= now and k >= lo]; ov = Image.new('RGBA', (CAMW, y1 - y0), (10, 9, 10, 205)); d = ImageDraw.Draw(ov); y = y1 - y0 - 8
    if M: y += (1 - min(1, (now - M[-1][0]) / .1)) * M[-1][1].height
    for a, b in reversed(M[-16:]):
        y -= b.height
        if y < -b.height: break
        if y >= 0: ov.alpha_composite(b, (0, int(y)))
        else: ov.alpha_composite(b.crop((0, int(-y), b.width, b.height)), (0, 0))
    d.rectangle((0, 0, CAMW, 38), fill=(24, 20, 19, 255)); d.text((17, 3), TXT[L]['chat'], CREAM, font(28, 700)); d.rectangle((0, 0, CAMW - 1, y1 - y0 - 1), outline=(120, 82, 42, 255), width=3); im.paste(ov, (int(x), y0), ov)
def face(im, f, x, y, w, h, now): # окно веб-камеры из полного кадра cam_*; растёт до всего экрана
    k = (w - CAMW) / (W - CAMW); cw = 1120 + (W - 1120) * k; ch = cw * h / w; cx = 945 + (W / 2 - 945) * k; cy = min(585 + (HH / 2 - 585) * k, HH - ch / 2)
    im.paste(f.resize((int(w), int(h)), Image.NEAREST if k > .98 else Image.BILINEAR, (max(0, cx - cw / 2), max(0, cy - ch / 2), min(W, cx + cw / 2), min(HH, cy + ch / 2))), (int(x), int(y))); d = ImageDraw.Draw(im)
    if k < .99: d.rectangle((x, y, x + w - 1, y + h - 1), outline=(200, 50, 30), width=4)
    z = font(26, 700); q = TXT[L]['live']; lw = d.textlength(q, z); X, Y = x + 14, y + 12; d.rectangle((X, Y, X + lw + 42, Y + 34), fill=(200, 50, 30)); d.text((X + 33, Y + 2), q, (255, 240, 210), z)
    if now % 1.0 < .6: d.rectangle((X + 11, Y + 11, X + 22, Y + 22), fill=(255, 240, 210))
def noise(im, r, a=1.0, tear=0): # помехи и срыв строк
    x = np.array(im).astype(np.int16)
    for _ in range(tear): q = r.integers(0, HH - 90); z = r.integers(12, 90); x[q:q + z] = np.roll(x[q:q + z], int(r.integers(-260, 260)), 1)
    n = np.repeat(np.repeat(r.integers(-120, 120, (HH // 4, W // 4)), 4, 0), 4, 1)[..., None]; return Image.fromarray(np.clip(x + n * a, 0, 255).astype(np.uint8))
def big(im, t, y, z, col=CREAM, bg=None, jit=0):
    d = ImageDraw.Draw(im); f = font(z, 650); w = d.textlength(t, f); x = (W - w) / 2 + jit
    if bg: d.rectangle((x - 34, y - 12, x + w + 34, y + z * 1.12 + 10), fill=bg)
    d.text((x, y), t, col, f)
def render(a):
    i, n, dur, t0 = a; N = round((t0 + dur) * FPS) - round(t0 * FPS); M = timeline(); r = np.random.default_rng(i); out = f'{D}/seg_{L}_{i:02d}.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{HH}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-threads', '2', out], stdin=subprocess.PIPE)
    G = frames(n, WARM, dur) if n not in ('rewind', 'off') else None; calm = frames('cam_calm', WARM + (t0 * .8) % 2.5, dur) if n not in ('rewind', 'off', 'cam_final', 'card') else None
    BOO = {'cold': .22, 'hunt': 5.6}.get(n, 99); shock = frames('cam_shock', WARM, 2.2) if BOO < 99 else None
    if n == 'rewind': # кадры игры назад, быстро
        B = [next(frames(a, b, .1)) for a, b in [('hunt', 5.3), ('hunt', 3.9), ('car', 1.2), ('stamp', 2.2), ('checks', 3.6), ('checks', 2.6), ('checks', 1.5), ('docs', 3.0), ('docs', 1.6), ('meet', 2.4), ('arrive', 3.6), ('arrive', 1.2)]]
    for k in range(N):
        t = k / FPS; now = t0 + t
        if n == 'rewind': im = noise(B[min(len(B) - 1, k * len(B) // N)], r, .35, 7); big(im, '<<  ' + TXT[L]['rew'], 470, 104, CREAM, INK, int(r.integers(-5, 6)))
        elif n == 'off':
            im = Image.new('RGB', (W, HH), (7, 7, 8))
            if t < .28: im = noise(im, r, 1.0)
            elif t < 3.45:
                big(im, TXT[L]['off'], 390, 120, (150, 140, 120)); ty = TXT[L]['last']; q = int(max(0, t - 1.25) * 26) # печатает последний, кто остался в чате
                if t > .95: d = ImageDraw.Draw(im); g = font(56, 500); x = (W - d.textlength(ty, g)) / 2; d.text((x, 600), TXT[L]['who'], RED, font(46, 700)); d.text((x, 652), ty[:q] + ('_' if t % .5 < .3 and q < len(ty) else ''), CREAM, g)
        else:
            im = next(G).copy()
            if n == 'cam_final': # окошко камеры вырастает на весь экран
                f = im; u = min(1, max(0, (t - .45) / .75)); u = u * u * (3 - 2 * u); im = Image.new('RGB', (W, HH), (6, 6, 7)); face(im, f, PX * (1 - u), PY * (1 - u), CAMW + (W - CAMW) * u, CAMH + (HH - CAMH) * u, now); chat(im, M, now, i, PX + (W - CAMW - 24 - PX) * u, 352, 905)
                if t > dur - .2: im = noise(im, r, .8, 10)
            elif n == 'card':
                if t > dur - .7: im = Image.blend(im, Image.new('RGB', (W, HH)), min(1, (t - dur + .7) / .65))
            else:
                sh = t >= BOO; f = next(shock) if sh else next(calm); j = 16 * np.exp(-(t - BOO) * 4) if sh else 0; face(im, f, PX + r.uniform(-j, j), PY + r.uniform(-j, j), CAMW, CAMH, now); chat(im, M, now, i)
                if n == 'cold' and t > dur - .12: im = noise(im, r, .7, 12)
        p.stdin.write(im.tobytes())
    p.stdin.close(); p.wait(); return out
def score(): # удары и гул под склейки, под ними живая музыка игры
    at = {}; t = 0
    for n, d in CUT: at[n] = t; t += d
    T = Tape(t + 1, 7); r = T.r; P = T.put; g = lambda n, x: at[n] + x - WARM
    P(boom(r, 32, 3.0), g('cold', .6), 1.7, 0, .3); P(stab(r, [60, 61, 66, 67, 72, 73, 79], 1.4), g('cold', .6), 1.4, 0, .35); P(swell(T, [64, 65, 71], 1.35, r)[::-1] * .8, at['rewind'], .32, 0, .3)
    P(boom(r, 46), at['arrive'], .7, 0, .5); P(drone(26, at['stamp'] - at['arrive'], r), at['arrive'], .3); q = at['arrive'] + .6
    while q < at['stamp'] - .1: P(thud(r, 48), q, .55, 0, .25); P(thud(r, 44), q + .2, .38, 0, .25); q += 1.25 if q < at['docs'] else 1.0 if q < at['checks'] else .7
    P(boom(r, 50, 1.6), at['meet'], .6, 0, .35); P(boom(r, 50, 1.6), at['docs'], .5, 0, .35)
    for i in range(4): P(boom(r, 50 + i * 3, 1.4), g('checks', .4 + i * 1.04), .8, 0, .25); P(stab(r, [50 + i, 57 + i, 62 + i * 2], .7), g('checks', .4 + i * 1.04), .3, (-1) ** i * .3, .45)
    P(swell(T, [62, 65, 69, 70], 1.2, r), at['stamp'], .3, 0, .4); P(boom(r, 42, 2.2), g('stamp', 1.33), 1.3, 0, .4); P(stab(r, [67, 68, 74, 75], 1.5), g('stamp', 1.78), .8, 0, .6)
    P(boom(r, 40), g('black', .62), .7, 0, .5); P(drone(26, at['hunt'] - at['car'] + 1, r), at['car'], .32)
    for q, n in ((.4, 74), (1.3, 77), (2.6, 75), (3.9, 70)): P(box(n, r, 4), at['car'] + q, .22, .4 * (-1) ** n, .75)
    off_t, beam, close = g('hunt', .9), g('hunt', 4.2), g('hunt', 6.0)
    P(boom(r, 36, 3), off_t + .35, .9, 0, .5); P(drone(25, beam - off_t + .4, r), off_t, .5); P(swell(T, [68, 69, 74, 75], beam - off_t - .5, r), off_t + .5, .3, 0, .5); P(stab(r, [57, 58, 63, 64], 1.6), beam, .75, 0, .5); P(boom(r, 42), beam, .9, 0, .3); P(stab(r, [69, 70, 75, 76, 81], 1.0), close, 1.0, 0, .4); P(boom(r, 38), close, 1.2, 0, .3)
    f = lambda x: g('cam_final', x); P(drone(25, 6.6, r), f(2.5), .4)
    for i, q in enumerate([f(2.72), f(4.17), f(5.52)]): P(boom(r, 40 - 2 * i, 2.4), q, .8 + .15 * i, 0, .45); P(stab(r, [[74, 75], [70, 71, 76], [66, 67, 72, 73]][i], 1.5), q, .25 + .17 * i, 0, .6)
    P(swell(T, [80, 81, 86, 87], 2.6, r), f(6.45), .17, 0, .5); z = at['off']; P(r.standard_normal(int(.28 * SR)) * .5, z, .5, 0, .1); P(drone(33, 3.0, r), z + .4, .12, 0, .5); P(box(81, r, 4), z + .95, .3, 0, .8); P(box(74, r, 4), z + 1.25 + len(TXT[L]['last']) / 26, .25, .2, .8)
    for i in range(3): P(boom(r, 44 - 3 * i), at['card'] + .3 + i * .33, .7, 0, .4)
    for m, _, i in timeline(): P(thud(r, 1100, .03), m, .05, -.6, .05) # сообщение в чате: тихий щелчок
    x = T.dry + 1.1 * T.reverb(3.0, 2600); x = np.stack([T.filt(v, 28, 7500, 1) for v in x])[:, :int(t * SR)]; x = np.tanh(x * .5)
    for f, a, b, e, v in [('dread', 2, 'arrive', 'stamp', .55), ('hunt', 0, 'hunt', 'cam_final', .55), ('st4', 0, 'card', None, .95)]:
        i = int(at[b] * SR); y = song(f, a, (at[e] if e else t) - at[b]); m = min(y.shape[1], x.shape[1] - i); y = y[:, :m] * v; k = int(.35 * SR); y[:, :k // 4] *= np.linspace(0, 1, k // 4); y[:, -k:] *= np.linspace(1, 0, k); x[:, i:i + m] += y
    n = int(.6 * SR); x[:, -n:] *= np.linspace(1, 0, n); return np.clip(x, -1, 1), t
if __name__ == '__main__':
    D, L, out = sys.argv[1:4]; FONT = ttf(); CUT = [(n, LONG.get(n, d) if L == 'en' else d) for n, d in CUT]; J = []; t = 0
    for i, (n, d) in enumerate(CUT): J.append((i, n, d, t)); t += d
    only = os.environ.get('ONLY'); J = [j for j in J if only is None or j[1] in only.split(',')] # ONLY=arrive,docs — только эти куски; ONLY= — один звук
    with Pool(4) as p: p.map(render, sorted(J, key=lambda j: -j[2]), 1)
    x, T = score(); wav = out + '.f32'; x.T.astype('<f4').tofile(wav); open(f'{D}/seg_{L}.txt', 'w').write(''.join(f"file 'seg_{L}_{i:02d}.mp4'\n" for i in range(len(CUT)))); a = ['ffmpeg', '-nostdin', '-y', '-v', 'error', '-f', 'concat', '-i', f'{D}/seg_{L}.txt']; f = ''; n = len(CUT)
    for i, (c, l) in enumerate(CUT):
        a += ['-f', 'lavfi', '-t', str(l), '-i', 'anullsrc=r=48000:cl=stereo'] if c in ('rewind', 'off') else ['-ss', str(WARM), '-i', clip(c)]
        f += f'[{i + 1}:a]aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:{l:.3f},afade=t=in:d=0.01,afade=t=out:st={l - .04:.3f}:d=0.04,asetpts=PTS-STARTPTS[a{i}];'
    a += ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', wav]; f += ''.join(f'[a{i}]' for i in range(n)) + f'concat=n={n}:v=0:a=1[g];[g]asplit[g1][k];[{n + 1}:a]aresample=48000,volume={os.environ.get("MUS", "0.6")}[m];[m][k]sidechaincompress=threshold=0.05:ratio=4:attack=15:release=300[md];[g1][md]amix=2:normalize=0,volume={os.environ.get("GAIN", "2")}dB,alimiter=limit=0.84:attack=2:release=60:level=0[ao]'
    subprocess.run(a + ['-filter_complex', f, '-map', '0:v', '-map', '[ao]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-t', f'{T:.3f}', '-movflags', '+faststart', out], check=True); os.remove(wav); print(out, round(T, 2), 'с')
