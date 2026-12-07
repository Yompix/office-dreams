# голос по таймлайну → voice.wav (48k моно), data.json (слова, фразы, огибающие)
import json,subprocess,numpy as np,re,wave
SR=48000;END=60.0
VO=[('m1',0.5,'M'),('m2',5.1,'M'),('m3',10.9,'M'),('mo',16.9,'A'),('m4',20.5,'M'),('s1',25.2,'S'),('m5',28.0,'M'),('s2',29.3,'S'),('m6',34.0,'M'),('m7',39.3,'M'),('s3',45.2,'S'),('m8',52.2,'M')]
TXT={l.split('\t')[0]:l.split('\t')[2].strip() for l in open('lines.tsv',encoding='utf8') if l.strip()}
def load(p):
  r=subprocess.run(['ffmpeg','-nostdin','-v','error','-i',p,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True);return np.frombuffer(r.stdout,np.float32)
N=int(END*SR);V=np.zeros(N,np.float32);env={'M':np.zeros(int(END*30)+2),'S':np.zeros(int(END*30)+2),'A':np.zeros(int(END*30)+2)}
words=[];chunks=[]
for vid,t0,who in VO:
  a=load(f'vo/{vid}.wav');a=a/ (np.abs(a).max()+1e-9)*0.9
  i0=int(t0*SR);V[i0:i0+len(a)]+=a[:N-i0]
  # огибающая 30 к/с
  hop=SR//30;fr=len(a)//hop
  rms=np.array([np.sqrt(np.mean(a[k*hop:(k+1)*hop]**2)) for k in range(fr)])
  rms=rms/(rms.max()+1e-9)
  for k,v in enumerate(rms):
    j=int(t0*30)+k
    if j<len(env[who]):env[who][j]=max(env[who][j],v)
  # озвученные куски (паузы ≥ .16 с)
  on=rms>0.12;segs=[];k=0
  while k<fr:
    if on[k]:
      s=k
      while k<fr and (on[k] or (k+5<fr and on[k:k+5].any())):k+=1
      segs.append([s/30,k/30])
    else:k+=1
  txt=TXT[vid].replace('«','').replace('»','')
  # фразы по знакам препинания
  phr=[p.strip() for p in re.split(r'(?<=[.!?…])\s+|(?<=\.\.\.)\s*',txt) if p.strip()]
  # склеить сегменты в число фраз
  while len(segs)>len(phr):
    g=[segs[i+1][0]-segs[i][1] for i in range(len(segs)-1)];i=int(np.argmin(g));segs[i]=[segs[i][0],segs[i+1][1]];del segs[i+1]
  if len(segs)<len(phr): # мало пауз — делим по длине текста
    a0,b0=segs[0][0],segs[-1][1];L=sum(len(p) for p in phr);c=a0;segs=[]
    for p in phr:d=(b0-a0)*len(p)/L;segs.append([c,c+d]);c+=d
  for p,(sa,sb) in zip(phr,segs):
    ws=p.split();L=sum(len(w)+1 for w in ws);c=sa;cw=[]
    for w in ws:
      d=(sb-sa)*(len(w)+1)/L;cw.append({'w':w,'a':round(t0+c,3),'b':round(t0+c+d,3)});c+=d
    words+=cw;chunks.append({'who':who,'a':cw[0]['a'],'b':cw[-1]['b'],'w':cw,'id':vid})
V=V/ (np.abs(V).max()+1e-9)*0.95
with wave.open('voice.wav','wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((V*32767).astype(np.int16).tobytes())
json.dump({'words':words,'chunks':chunks,'env':{k:[round(float(x),3) for x in v] for k,v in env.items()},'END':END},open('data.json','w'),ensure_ascii=False)
for c in chunks:print(c['id'],c['who'],round(c['a'],2),round(c['b'],2),' '.join(w['w'] for w in c['w']))
