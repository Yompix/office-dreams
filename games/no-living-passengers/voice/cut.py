# cut.py РОЛЬ СПИСКИ НАРЕЗКА СТАТУС.json…: длинные записи ElevenLabs → реплики НАРЕЗКА/<роль>/<ключ>.wav (44,1 кГц), режет в самой тихой точке паузы.
# СТАТУС — ответы creative_get_flow_run_status. Метки слов есть не у всех записей: остальные слушает своя модель и привязывает известный текст. Дальше — eleven.py.
import sys, json, os, re, subprocess
import numpy as np
v, LS, OUT = sys.argv[1:4]; o = f'{OUT}/{v}'; os.makedirs(o, exist_ok=True); SR = 44100
NUM=[('613-го','шестьсот тринадцатого'),('613-й','шестьсот тринадцатый'),('613','шестьсот тринадцать'),('№ ','номер '),('12.01','двенадцатое января'),('13.01','тринадцатое января'),('14.01','четырнадцатое января'),('15.01','пятнадцатое января'),('16.01','шестнадцатое января'),('17.01','семнадцатое января'),('18.01','восемнадцатое января'),('40 км','сороковой километр'),('Х. А. Вот','Хэ, а, вот')]
def num(t):
    for a, b in NUM: t = t.replace(a, b)
    return t
n=lambda t:[x for x in re.sub(r'[^\w ]+',' ',t.lower().replace('ё','е').replace('-',' ')).split()]
L={k:n(num(t)) for f in ('lines_ru','lines_cast') for r,t,k,*_ in json.load(open(f'{LS}/{f}.json')) if r==v}; by=sorted(L,key=lambda k:-len(L[k])); done=set(f[:-4] for f in os.listdir(o) if f.endswith('.wav')); M=o+'/gen.json'; G=json.load(open(M)) if os.path.exists(M) else {}
VID=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/eleven.json'))[v]['voice_id']; VID=VID if isinstance(VID,list) else [VID]
def dl(u,f):
    if not os.path.exists(f): assert u.startswith('https://elevenlabsusercontent.com/'); subprocess.run(['curl','-sfL','--retry','4','--proto','=https','-o',f,u],check=True)
    return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32)
WM=None
def align(m,a):
    # нет меток слов от сервиса: слушаем своей моделью и привязываем известный текст
    global WM; import difflib
    c=f"{o}/_{m['generation_id']}.words.json"
    if os.path.exists(c): return json.load(open(c))
    from faster_whisper import WhisperModel
    WM=WM or WhisperModel('small',device='cpu',compute_type='int8',cpu_threads=2)
    b=np.interp(np.arange(0,len(a)/SR,1/16000),np.arange(len(a))/SR,a).astype(np.float32)
    H=[(y,w.start,w.end) for s in WM.transcribe(b,language='ru',beam_size=2,temperature=0,max_new_tokens=220,word_timestamps=True,condition_on_previous_text=False)[0] for w in s.words for y in n(w.word)]
    P=n(re.sub(r'\[.*?\]','',m['prompt'])); T=[None]*len(P); ok=0
    for t,i1,i2,j1,j2 in difflib.SequenceMatcher(None,P,[h[0] for h in H],autojunk=False).get_opcodes():
        if t=='equal':
            for k in range(i2-i1): T[i1+k]=H[j1+k][1:]; ok+=1
        elif t=='replace':
            t0,t1=H[j1][1],H[j2-1][2]
            for k in range(i2-i1): T[i1+k]=(t0+(t1-t0)*k/(i2-i1),t0+(t1-t0)*(k+1)/(i2-i1))
    last=0.
    for i,x in enumerate(T):
        if x is None: nx=next((y[0] for y in T[i:] if y),len(a)/SR); T[i]=(last,min(nx,last+.05))
        last=T[i][1]
    print(m['generation_id'],f'сверка с текстом {ok/len(P):.2f}'); r=[dict(text=p,start=x[0],end=x[1]) for p,x in zip(P,T)]; json.dump(r,open(c,'w'),ensure_ascii=False); return r
def save(k,a,g):
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-',f'{o}/{k}.wav'],input=a.tobytes(),check=True); G[k]=g; done.add(k)
for f in sys.argv[4:]:
    t=open(f).read(); d=json.loads(t[t.index('{'):])
    for m in d['media']:
        if m['voice']['voice_id'] not in VID: continue
        a=dl(m['master_url'],f"{o}/_{m['generation_id']}.mp3")
        W=[];tag=False
        for w in m.get('words') or align(m,a):
            x=w['text']
            if x.startswith('['): tag=True
            if not tag:
                for y in n(x): W.append((y,w['start'],w['end']))
            if x.endswith(']'): tag=False
        i=0;C=[]
        while i<len(W):
            k=next((k for k in by if [x[0] for x in W[i:i+len(L[k])]]==L[k] and k not in [c[0] for c in C]),None)
            if not k: k=next((k for k in by if [x[0] for x in W[i:i+len(L[k])]]==L[k]),None)
            if not k: print('!! не узнал текст:',' '.join(x[0] for x in W[i:i+8])); i+=1; continue
            C.append((k,W[i][1],W[i+len(L[k])-1][2])); i+=len(L[k])
        e=np.convolve(a*a,np.ones(int(.05*SR))/int(.05*SR),'same'); B=[0]; g=[]
        for (k,s,q),(k2,s2,q2) in zip(C,C[1:]):
            l,r=int(max(0,q-.12)*SR),int(min(len(a)/SR,s2+.12)*SR); r=max(r,l+int(.15*SR)); z=e[l:r]; p=l+int(np.median(np.where(z<=z.min()*1.5+1e-9)[0])); B.append(p); g.append(20*np.log10(np.sqrt(z.min())/np.sqrt(np.percentile(e,90))+1e-6))
        B.append(len(a))
        for q,(c0,c1) in zip(g,zip(C,C[1:])):
            if q>-26: print('   слабая пауза',f'{q:.0f} дБ',' '.join(L[c0[0]][-3:]),'|',' '.join(L[c1[0]][:3]))
        for j,(k,s,q) in enumerate(C): save(k,a[B[j]:B[j+1]],m['generation_id'])
        print(v,m['generation_id'],len(C),'реплик, худшая пауза',f'{max(g) if g else -99:.0f} дБ, знаков/с {sum(len(" ".join(L[c[0]])) for c in C)/(len(a)/SR):.1f}')
json.dump(G,open(M,'w'),indent=0); print(v,'готово',len(done & set(L)),'из',len(L),'осталось:',[ ' '.join(L[k][:5]) for k in L if k not in done][:80])
