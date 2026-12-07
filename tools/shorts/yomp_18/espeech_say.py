# Озвучка ESpeech (F5-TTS, Apache-2.0) на CPU: python espeech_say.py REF.wav "текст образца|auto" OUT.wav "текст"
import sys, torch, soundfile as sf, torchaudio
def _load(p, *a, **k):   # torchaudio 2.x грузит через torchcodec (собран под CUDA) — читаем через soundfile
    x, sr = sf.read(str(p), dtype='float32', always_2d=True); return torch.from_numpy(x.T.copy()), sr
torchaudio.load = _load
from f5_tts.infer.utils_infer import infer_process, load_model, load_vocoder, preprocess_ref_audio_text
from f5_tts.model import DiT
D='/tmp/claude-0/-home-user/0fa0b1a0-e4f5-529b-a67e-693eb4ab78d1/scratchpad/espeech/'
torch.set_num_threads(4)
cfg=dict(dim=1024, depth=22, heads=16, ff_mult=2, text_dim=512, conv_layers=4)
model=load_model(DiT, cfg, D+'espeech_tts_rlv2.pt', vocab_file=D+'vocab.txt', device='cpu')
voc=load_vocoder(device='cpu')
ref, reft, out, text = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
ra, rt = preprocess_ref_audio_text(ref, '' if reft=='auto' else reft)
print('REF TEXT:', rt)
try:
    from ruaccent import RUAccent
    acc=RUAccent(); acc.load(omograph_model_size='turbo3.1', use_dictionary=True); text=acc.process_all(text); print('ACC:', text)
except Exception as e: print('no accent', e)
wav, sr, _ = infer_process(ra, rt, text, model, voc, nfe_step=32, speed=1.0, device='cpu')
sf.write(out, wav, sr); print('OK', out, len(wav)/sr)
