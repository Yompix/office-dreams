# Голос → voice.wav + data.json (слова для подписей, END). Реплики подряд с паузами.
import json,subprocess,numpy as np,re,wave
SR=48000
TXT={l.split('\t')[0]:(l.split('\t')[1],l.split('\t')[2].strip()) for l in open('lines.tsv',encoding='utf8') if l.strip()}
def load(p):
  r=subprocess.run(['ffmpeg','-nostdin','-v','error','-i',p,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True);a=np.frombuffer(r.stdout,np.float32).copy()
  h=SR//50;r=np.array([np.sqrt(np.mean(a[i*h:(i+1)*h]**2)) for i in range(len(a)//h)]);r/=r.max();on=r>.15
  # хвост от образца голоса в начале («мы…»): короткая вспышка ≤0,35 с, потом ≥0,3 с тишины — вырезать
  f=np.argmax(on);g=f
  while g<len(on) and r[g]>.04:g+=1
  q=g
  while q<len(on) and r[q]<=.04:q+=1
  if g-f<=17 and q-g>=15 and q<len(on):a=a[q*h-int(.05*SR):]
  # тихий хвост после паузы в конце («…и»)
  r2=r[::-1];k=np.argmax(r2>.15);qq=0
  while qq<k and r2[qq]<=.04:qq+=1
  if k-qq>0 and k*h<len(a): 
    z=qq
    while z<k and r2[z]>.04:z+=1
    if z<k and (k-z)>=10:a=a[:len(a)-(z+(k-z)//2)*h] if False else a[:len(a)-z*h-int(.05*SR)]
  e=np.abs(a)>.02*np.abs(a).max();i=np.argmax(e);j=len(a)-np.argmax(e[::-1]);return a[max(0,i-int(.03*SR)):j+int(.08*SR)]
A={k:load(f'vo/{k}.wav') for k in TXT};dur={k:len(v)/SR for k,v in A.items()}
at={};c=.3;GAP={'e9':.5,'e1':.9,'e2':.55,'e3':.7,'e4':.35,'e5':.7,'e6':.6,'e7':.7,'e8':.7}
for k in TXT:at[k]=c;c+=dur[k]+GAP.get(k,.5)*.55
END=at['e10']+dur['e10']+1.6;print('END',round(END,2))
N=int(END*SR)+SR;V=np.zeros(N,np.float32);words=[];chunks=[]
for vid,t0 in at.items():
  who,txt=TXT[vid];a=A[vid];a=a/(np.abs(a).max()+1e-9)*.9;i0=int(t0*SR);V[i0:i0+len(a)]+=a
  hop=SR//30;fr=len(a)//hop;rms=np.array([np.sqrt(np.mean(a[k*hop:(k+1)*hop]**2)) for k in range(fr)]);rms/=rms.max()+1e-9
  on=rms>.12;segs=[];k=0
  while k<fr:
    if on[k]:
      s=k
      while k<fr and (on[k] or (k+5<fr and on[k:k+5].any())):k+=1
      segs.append([s/30,k/30])
    else:k+=1
  txt=txt.replace('«','').replace('»','')
  phr=[p.strip() for p in re.split(r'(?<=[.!?…:])\s+',txt) if p.strip()]
  if len(phr)>1 and len(segs)>1:
    # границы фраз — в паузах, ближайших к ожидаемой доле текста
    a0,b0=segs[0][0],segs[-1][1];L=sum(len(p) for p in phr);gaps=[(segs[i][1],segs[i+1][0]) for i in range(len(segs)-1)];cut=[];acc=0
    for p in phr[:-1]:
      acc+=len(p);x=a0+(b0-a0)*acc/L;cand=[gp for gp in gaps if gp not in cut and (not cut or gp[0]>cut[-1][0])]
      cut.append(min(cand,key=lambda gp:abs((gp[0]+gp[1])/2-x)) if cand else (x,x))
    bnd=[a0]+[v for gp in cut for v in gp]+[b0];segs=[[bnd[2*i],bnd[2*i+1]] for i in range(len(phr))]
  elif len(phr)>1:
    a0,b0=segs[0][0],segs[-1][1];L=sum(len(p) for p in phr);c=a0;segs=[]
    for p in phr:d=(b0-a0)*len(p)/L;segs.append([c,c+d]);c+=d
  else:segs=[[segs[0][0],segs[-1][1]]]
  for p,(sa,sb) in zip(phr,segs):
    ws=p.split();L=sum(len(w)+1 for w in ws);c=sa;cw=[]
    for w in ws:d=(sb-sa)*(len(w)+1)/L;cw.append({'w':w,'a':round(t0+c,3),'b':round(t0+c+d,3)});c+=d
    words+=cw;chunks.append({'who':who,'a':cw[0]['a'],'b':cw[-1]['b'],'w':cw,'id':vid})
V=V[:int(END*SR)];V=V/(np.abs(V).max()+1e-9)*.95
with wave.open('voice.wav','wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((V*32767).astype(np.int16).tobytes())
json.dump({'words':words,'chunks':chunks,'END':END},open('data.json','w'),ensure_ascii=False)
for c in chunks:print(c['id'],c['who'],round(c['a'],2),round(c['b'],2),' '.join(w['w'] for w in c['w']))
