# Голос → voice.wav + data.json (слова для подписей) + timeline.json (реальные времена сцен под длину реплик).
# Сцены нарисованы в «проектном» времени (scenes.js); render делает кусочно-линейную подгонку WARP: реальное → проектное.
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
at={};R={}
c=.4;at['n1']=c;R['game']=c+dur['n1']+.35
at['n2']=R['game']+.35;R['rej0']=at['n2']+dur['n2']+.5;R['title']=R['rej0']-1.5
c=R['rej0']+.2;R['rej']=[]
for k in('r1','r2','r3'):at[k]=c+.25;R['rej'].append(c);c=at[k]+dur[k]+.45
R['cens']=c+.1;at['n3']=R['cens']+.3;R['cens_on']=at['n3']+.9;R['cens_off']=at['n3']+dur['n3']-.9
R['logo']=at['n3']+dur['n3']+1.0;at['n4']=R['logo']-.55;R['phone']=max(R['logo']+1.0,at['n4']+dur['n4']+.15)
P=R['phone'];R['tap0']=P+1.35;R['d1']=P+1.6;R['d2a']=P+3.0
at['n5']=P+.35;s6=max(R['d2a']+.5,at['n5']+dur['n5']+.3);at['n6']=s6
R['tap18']=s6+.35;R['d2b']=R['tap18']+.2;R['tapchk']=R['d2b']+1.0;R['d3']=R['tapchk']+.1
R['tapsend']=max(R['d3']+.9,s6+dur['n6']*.6);R['ok']=R['tapsend']+.15
at['n7']=max(R['ok']+.25,s6+dur['n6']+.25);R['d5']=at['n7']+dur['n7']*.55;R['taptile']=R['d5']+1.6;R['d6']=R['taptile']+.2
R['tapyes']=R['d6']+1.0;R['d7']=R['tapyes']+.15;R['win']=max(R['d7']+1.8,at['n7']+dur['n7']+.3)
at['n8']=R['win']+.8;R['fin']=max(at['n8']+dur['n8']+.6,R['win']+7.0);at['n9']=R['fin']+.4;END=at['n9']+dur['n9']+3.2
print('END',round(END,2))
# опорные точки: (реальное, проектное)
WARP=[[0,0],[R['game'],3.9],[R['title'],7.6],[R['rej0'],9.1]]+[[r,d] for r,d in zip(R['rej'],[9.3,10.9,12.4])]+[[R['cens'],14.0],[R['cens_on'],15.2],[R['cens_off'],20.2],[R['logo'],22.6],[P,23.6],
 [R['tap0'],24.95],[R['d1'],25.2],[R['d2a'],26.9],[R['tap18'],29.75],[R['d2b'],29.95],[R['tapchk'],31.0],[R['d3'],31.1],[R['tapsend'],32.15],[R['ok'],32.3],
 [R['d5'],34.6],[R['taptile'],36.3],[R['d6'],36.5],[R['tapyes'],37.45],[R['d7'],37.6],[R['win'],41.4],[R['fin'],51.4],[END,60]]
for i in range(1,len(WARP)):assert WARP[i][0]>WARP[i-1][0],WARP[i-1:i+1]
card=json.load(open('site/card.json'));R['taps']=[[np.interp(tp[0],[w[1] for w in WARP],[w[0] for w in WARP])]+tp[1:] for tp in card['taps']]
R['END']=END;json.dump(R,open('timeline.json','w'))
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
json.dump({'words':words,'chunks':chunks,'END':END,'WARP':WARP},open('data.json','w'),ensure_ascii=False)
for c in chunks:print(c['id'],c['who'],round(c['a'],2),round(c['b'],2),' '.join(w['w'] for w in c['w']))
