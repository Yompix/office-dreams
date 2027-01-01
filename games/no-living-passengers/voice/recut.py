# recut.py СПИСКИ НАРЕЗКА ТОЧНАЯ СТАТУС.json: вторая, точная нарезка после cut.py (пишет в другую папку).
# Границы ищем ещё раз по паузам и ожидаемой длине фраз. Где они спорят с cut.py, слушаем оба варианта и берём тот, где фразы звучат целиком.
# Нужна на коротких словах и повторах («Торвик.», «Тринадцатое января…»): там cut.py ошибается. На роль — один процесс: gen.json общий.
# Разные записи одной роли можно резать и параллельно, если дать каждой свою ТОЧНУЮ папку и потом сложить.
import json,re,sys,os,subprocess,numpy as np
def uf(x,n):
    c=np.cumsum(np.concatenate([np.zeros(n//2+1),x,np.zeros(n-n//2-1)])); return (c[n:]-c[:-n])/n
SR=44100
def ld(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32)
def sil(a,mn=.1):
    e=np.sqrt(np.maximum(uf(a.astype(np.float64)**2,882),0)); q=e<np.percentile(e,90)*.05; r=[];s=None
    for i in range(0,len(a),220):
        if q[i] and s is None: s=i
        if not q[i] and s is not None: r.append((s/SR,i/SR)); s=None
    return [x for x in r if x[1]-x[0]>mn]

import difflib
from faster_whisper import WhisperModel
W=WhisperModel('small',device='cpu',compute_type='int8',cpu_threads=1)
n=lambda t:' '.join(re.sub(r'[^\w ]+',' ',t.lower().replace('ё','е').replace('-',' ')).split())
hc={}
def hear(a,x,y,t):
    k=(round(x,2),round(y,2),t)
    if k not in hc:
        z=a[int(x*SR):int(y*SR)]; z=np.interp(np.arange(0,len(z)/SR,1/16000),np.arange(len(z))/SR,z).astype(np.float32); z=np.concatenate([np.zeros(4800,np.float32),z,np.zeros(8000,np.float32)])
        h=' '.join(s.text for s in W.transcribe(z,language='ru',beam_size=1,temperature=0,max_new_tokens=90,condition_on_previous_text=False)[0]); hc[k]=(difflib.SequenceMatcher(None,n(t),n(h),autojunk=False).ratio(),n(h))
    return hc[k]
LS,IN,OUT,ST=sys.argv[1:5]; L=json.load(open(LS+'/lines_ru.json'))
VID={(x['voice_id'] if isinstance(x['voice_id'],str) else x['voice_id'][0]):r for r,x in json.load(open(os.path.dirname(os.path.abspath(__file__))+'/eleven.json')).items() if 'voice_id' in x}; t=open(ST).read(); Z=json.loads(t[t.index('{'):])['media']
for z in Z:
    g=z['generation_id']; v=VID[z['voice']['voice_id']]; b=g; T=[re.sub(r'^\[.*?\] ','',t).strip() for t in z['prompt'].split('\n\n')]; K={t:k for r,t,k in L if r==v}
    a=ld(f'{IN}/{v}/_{g}.mp3'); D=len(a)/SR; S=sil(a,.14); S=[s for s in S if s[1]<D-.25 and s[0]>.2]; N=len(T)
    w=np.array([len(t)+1.5*len(re.findall(r'[.,!?…:]',t))+2 for t in T],float); P=[(0,0)]+S+[(D,D)]; sp=D-sum(min(s[1]-s[0],.45) for s in sorted(S,key=lambda s:s[0]-s[1])[:N-1]); w*=sp/w.sum()
    M=len(P); C=np.full((N+1,M),1e9); B=np.zeros((N+1,M),int); C[0,0]=0
    for i in range(1,N+1):
        for j in range(i,M):
            if i==N and j!=M-1: continue
            for k in range(max(i-1,j-14),j):
                if C[i-1,k]>1e8: continue
                d=P[j][0]-P[k][1]; 
                if d<=.08: continue
                c=C[i-1,k]+abs(np.log(d/w[i-1]))**1.6*2.2-(min(P[j][1]-P[j][0],.5)*3 if j<M-1 else 0)
                if c<C[i,j]: C[i,j]=c; B[i,j]=k
    j=M-1; cut=[]
    for i in range(N,0,-1): cut.append(j); j=B[i,j]
    cut=cut[::-1]; q=[sum(P[c])/2 for c in cut[:-1]]
    old=np.cumsum([len(ld(f'{IN}/{v}/{K[t]}.wav'))/SR for t in T])[:-1]
    bad=[i for i in range(N-1) if not P[cut[i]][0]-.06<=old[i]<=P[cut[i]][1]+.06]
    mid=lambda s:sum(s)/2
    near=[mid(min(S,key=lambda s:abs(mid(s)-x))) for x in old]; res=list(q); G=[]
    for i in bad:
        if G and i<=G[-1][1]+1: G[-1][1]=i
        else: G.append([i,i])
    for i,j in G:
        best=None
        for nm,c in(('тишина',q),('слова',list(old)),('слова+тишина',near)):
            e=[0]+list(c)+[D]
            e[i]=([0]+res)[i]; e[j+2]=(res+[D])[j+1]
            E=e[i:j+3]
            if any(y-x<.12 for x,y in zip(E,E[1:])): continue
            h=[hear(a,x,y,t) for x,y,t in zip(E,E[1:],T[i:j+2])]; sc=sum(x[0] for x in h)/len(h)
            if best is None or sc>best[0]+.005: best=(sc,nm,c[i:j+1],h)
        res[i:j+1]=best[2]; print(b[:9],i,j,best[1],round(best[0],3),'' if best[0]>.9 else ' / '.join(f'{t}→{x[1]}' for t,x in zip(T[i:j+2],best[3])),flush=True)
    E=[0]+[int(x*SR) for x in res]+[len(a)]; os.makedirs(f'{OUT}/{v}',exist_ok=True)
    for t,x,y in zip(T,E,E[1:]): subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-',f'{OUT}/{v}/{K[t]}.wav'],input=a[x:y].tobytes(),check=True)
    M=f'{OUT}/{v}/gen.json'; J=json.load(open(M)) if os.path.exists(M) else {}; J.update({K[t]:g for t in T}); json.dump(J,open(M,'w'),indent=0); print(b[:9],'готово',N)
