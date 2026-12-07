# Пачка озвучки ESpeech: python espeech_batch.py jobs.tsv  (ref.wav \t out.wav \t текст [\t скорость])
import sys, os, json, torch, soundfile as sf, torchaudio
def _load(p, *a, **k):
    x, sr = sf.read(str(p), dtype='float32', always_2d=True); return torch.from_numpy(x.T.copy()), sr
torchaudio.load = _load
from f5_tts.infer.utils_infer import infer_process, load_model, load_vocoder, preprocess_ref_audio_text, transcribe
from f5_tts.model import DiT
D=os.path.dirname(os.path.abspath(__file__))+'/espeech/'
torch.set_num_threads(4)
model=load_model(DiT, dict(dim=1024, depth=22, heads=16, ff_mult=2, text_dim=512, conv_layers=4), D+'espeech_tts_rlv2.pt', vocab_file=D+'vocab.txt', device='cpu')
voc=load_vocoder(device='cpu')
from ruaccent import RUAccent
acc=RUAccent(); acc.load(omograph_model_size='turbo3.1', use_dictionary=True)
cache=D+'reftext.json'; RT=json.load(open(cache)) if os.path.exists(cache) else {}
for ln in open(sys.argv[1], encoding='utf-8'):
    p=ln.rstrip('\n').split('\t')
    if len(p)<3 or p[0].startswith('#'): continue
    ref,out,text=p[:3]; speed=float(p[3]) if len(p)>3 else 1.0
    if os.path.exists(out): print('skip',out); continue
    ra, rt = preprocess_ref_audio_text(ref, RT.get(ref,''))
    RT[ref]=rt; json.dump(RT, open(cache,'w'), ensure_ascii=False)
    t=acc.process_all(text)
    wav, sr, _ = infer_process(ra, rt, t, model, voc, nfe_step=32, speed=speed, device='cpu')
    sf.write(out, wav, sr); print('OK', out, round(len(wav)/sr,2), t, flush=True)
