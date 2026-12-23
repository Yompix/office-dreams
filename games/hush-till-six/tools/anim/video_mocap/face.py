import sys, json, subprocess, numpy as np, mediapipe as mp
from mediapipe.tasks.python import vision, BaseOptions
vid, model, out = sys.argv[1:4]
W, H = 624, 1112
p = subprocess.Popen(['ffmpeg','-v','error','-i',vid,'-f','rawvideo','-pix_fmt','rgb24','-'], stdout=subprocess.PIPE)
opt = vision.FaceLandmarkerOptions(base_options=BaseOptions(model_asset_path=model), running_mode=vision.RunningMode.VIDEO,
      output_face_blendshapes=True, output_facial_transformation_matrixes=True, num_faces=1)
lm = vision.FaceLandmarker.create_from_options(opt)
fr = []; i = 0
while True:
    b = p.stdout.read(W*H*3)
    if len(b) < W*H*3: break
    img = mp.Image(image_format=mp.ImageFormat.SRGB, data=np.frombuffer(b, np.uint8).reshape(H, W, 3))
    r = lm.detect_for_video(img, int(i*1000/30))
    if r.face_blendshapes:
        fr.append({'bs': {c.category_name: round(c.score, 4) for c in r.face_blendshapes[0]},
                   'M': np.array(r.facial_transformation_matrixes[0]).round(5).tolist(),
                   'img': [[round(a.x,4), round(a.y,4)] for a in r.face_landmarks[0]]})
    else: fr.append(None)
    i += 1
json.dump({'fps': 30, 'W': W, 'H': H, 'frames': fr}, open(out, 'w'))
print('done', i, sum(f is None for f in fr))
