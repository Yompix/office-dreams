# design.py ru|en папка_фраз папка_образцов [голос,голос] [seed]: придумать голос по описанию из voices.json и записать образец (~8 с). Потом say.py говорит этим голосом все фразы.
import json, subprocess, sys, os
H = os.path.dirname(os.path.abspath(__file__)); T = os.environ.get('TTS', '/home/user/tts'); lang, L, O = sys.argv[1:4]; only = sys.argv[4].split(',') if len(sys.argv) > 4 and sys.argv[4] else None; seed = sys.argv[5] if len(sys.argv) > 5 else '1'
V = json.load(open(H + '/voices.json')); lines = json.load(open(f'{L}/lines_{lang}.json')); os.makedirs(O, exist_ok=True)
for v, d in V.items():
    if v == '_' or (only and v not in only) or os.path.exists(f'{O}/{v}_{lang}.wav') and not only: continue
    t = ''
    for x in [x for x in lines if x[0] == v][d.get('from', 0):]: # from — с какой фразы персонажа брать образец
        if len(t) < 85: t = (t + ' ' + x[1]).strip()
    open(f'{O}/{v}_{lang}.txt', 'w').write(t)
    r = subprocess.run([T + '/qwentts.cpp/build/qwen-tts', '--model', T + '/models/qwen-talker-1.7b-voicedesign-Q8_0.gguf', '--codec', T + '/models/qwen-tokenizer-12hz-F32.gguf', '--instruct', d['d'] + ' Natural film acting, clean studio recording.', '--lang', 'Russian' if lang == 'ru' else 'English', '--seed', seed, '--max-new', '260', '-o', f'{O}/{v}_{lang}.wav'], input=t, text=True, capture_output=True)
    n = os.path.getsize(f'{O}/{v}_{lang}.wav') / 48000 if r.returncode == 0 else 0; print(v, lang, 'код', r.returncode, f'{n:.1f} с, {len(t)} знаков, {len(t) / max(n, .1):.1f} зн/с', r.stderr[-200:] if r.returncode else '', flush=True)
