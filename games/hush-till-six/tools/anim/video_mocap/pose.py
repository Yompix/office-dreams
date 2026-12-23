import sys, json, subprocess, numpy as np, mediapipe as mp
from mediapipe.tasks.python import vision, BaseOptions
vid, model, out = sys.argv[1:4]
W, H = 624, 1112   # after autorotate
p = subprocess.Popen(['ffmpeg','-v','error','-i',vid,'-f','rawvideo','-pix_fmt','rgb24','-'], stdout=subprocess.PIPE)
opt = vision.PoseLandmarkerOptions(base_options=BaseOptions(model_asset_path=model), running_mode=vision.RunningMode.VIDEO,
      min_pose_detection_confidence=.5, min_tracking_confidence=.5)
lm = vision.PoseLandmarker.create_from_options(opt)
fr = []; i = 0
while True:
    b = p.stdout.read(W*H*3)
    if len(b) < W*H*3: break
    img = mp.Image(image_format=mp.ImageFormat.SRGB, data=np.frombuffer(b, np.uint8).reshape(H, W, 3))
    r = lm.detect_for_video(img, int(i*1000/30))
    if r.pose_landmarks:
        fr.append({'img': [[a.x, a.y, a.z, a.visibility] for a in r.pose_landmarks[0]],
                   'w': [[a.x, a.y, a.z] for a in r.pose_world_landmarks[0]]})
    else: fr.append(None)
    i += 1
    if i % 150 == 0: print(i, flush=True)
json.dump({'fps': 30, 'W': W, 'H': H, 'frames': fr}, open(out, 'w'))
print('done', i, sum(f is None for f in fr))
