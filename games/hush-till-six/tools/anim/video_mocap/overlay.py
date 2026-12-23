import sys, json, subprocess, numpy as np, cv2
vid, js, out, kind = sys.argv[1:5]
W, H = 624, 1112
d = json.load(open(js))
p = subprocess.Popen(['ffmpeg','-v','error','-i',vid,'-f','rawvideo','-pix_fmt','bgr24','-'], stdout=subprocess.PIPE)
o = subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','30','-i','-','-c:v','libx264','-crf','18','-pix_fmt','yuv420p',out], stdin=subprocess.PIPE)
E = [(11,12),(11,13),(13,15),(12,14),(14,16),(11,23),(12,24),(23,24),(23,25),(25,27),(24,26),(26,28),(27,29),(29,31),(27,31),(28,30),(30,32),(28,32),(15,19),(16,20),(15,17),(16,18),(0,7),(0,8)]
i = 0
while True:
    b = p.stdout.read(W*H*3)
    if len(b) < W*H*3: break
    f = np.frombuffer(b, np.uint8).reshape(H, W, 3).copy()
    if kind == 'body' and i < len(d['img']):
        pt = [(int(x*W), int(y*H)) for x, y in d['img'][i]]
        dim = (f * .55).astype(np.uint8); f = dim
        for a, c in E: cv2.line(f, pt[a], pt[c], (80, 230, 255), 4, cv2.LINE_AA)
        for k in range(33): cv2.circle(f, pt[k], 6, (40, 60, 255), -1, cv2.LINE_AA)
    if kind == 'face' and d['frames'][i]:
        for x, y in d['frames'][i]['img'][::2]: cv2.circle(f, (int(x*W), int(y*H)), 1, (80, 230, 255), -1, cv2.LINE_AA)
    o.stdin.write(f.tobytes()); i += 1
o.stdin.close(); o.wait(); print('ok', i)
