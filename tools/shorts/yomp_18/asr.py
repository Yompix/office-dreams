import sys, torch, soundfile as sf, torchaudio
def _load(p, *a, **k):
    x, sr = sf.read(str(p), dtype='float32', always_2d=True); return torch.from_numpy(x.T.copy()), sr
torchaudio.load = _load
from f5_tts.infer.utils_infer import transcribe
for f in sys.argv[1:]: print(f, '→', transcribe(f, 'ru'))
