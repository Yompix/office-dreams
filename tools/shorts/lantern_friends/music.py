# Свой лоу-фай бит и звуки для шортса LANTERN. Всё синтезировано здесь, без сэмплов.
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
SR=48000; END=58.0; N=int(SR*END); rng=np.random.default_rng(3)
L=np.zeros(N); R=np.zeros(N); FX=np.zeros(N)
def t_(d): return np.arange(int(SR*d))/SR
def put(buf,x,at,g=1.):
    i=int(at*SR)
    if i>=N or i<0: return
    x=x[:N-i]; buf[i:i+len(x)]+=x*g
def st(x,at,g=1.,pan=0.):
    put(L,x,at,g*np.cos((pan+1)*np.pi/4)*1.414); put(R,x,at,g*np.sin((pan+1)*np.pi/4)*1.414)
lp=lambda x,f,o=2: sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
hp=lambda x,f,o=2: sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
bp=lambda x,a,b,o=2: sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
hz=lambda n: 440*2**((n-69)/12)
def kick(): t=t_(.4); f=50+90*np.exp(-t*30); return np.tanh(np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*7)*2)*.8
def snare(): t=t_(.3); return (bp(rng.standard_normal(len(t)),1200,6000)*np.exp(-t*22)*.5+np.sin(2*np.pi*200*t)*np.exp(-t*30)*.3)
def hat(): t=t_(.05); return hp(rng.standard_normal(len(t)),8000,4)*np.exp(-t*90)*.18
def ep(notes,dur):  # электропиано
    t=t_(dur); x=np.zeros(len(t))
    for n in notes:
        f=hz(n); x+=np.sin(2*np.pi*f*t+.9*np.sin(2*np.pi*f*t)*np.exp(-t*3))*np.exp(-t*1.1)
    env=np.minimum(1,t/.01)*np.clip((dur-t)/.3,0,1); return lp(x*env,2600)*.07
def pad(notes,dur):
    t=t_(dur); x=np.zeros(len(t))
    for n in notes:
        for d in(-.004,.004): ph=hz(n)*(1+d)*t; x+=2*(ph-np.floor(ph+.5))
    env=np.minimum(1,t/.8)*np.clip((dur-t)/.8,0,1); return lp(x*env,1400)*.035
def bell(n,d=1.4): t=t_(d); f=hz(n); return np.sin(2*np.pi*f*t+1.6*np.sin(2*np.pi*f*3.5*t)*np.exp(-t*5))*np.exp(-t*3)*.09
def bass(n,d): t=t_(d); return np.tanh(np.sin(2*np.pi*hz(n)*t)*1.5)*np.exp(-t*1.2)*np.clip((d-t)/.05,0,1)*.28
BEAT=60/88; BAR=4*BEAT
sad=[[57,60,64,67],[53,57,60,64],[48,52,55,59],[55,59,62,65]]       # Am7 Fmaj7 Cmaj7 G7
hap=[[53,57,60,64],[48,52,55,62],[55,59,62,67],[57,60,64,69]]       # F C G Am
def groove(a,b,chords,full):
    t=a; k=0
    while t<b-.05:
        ch=chords[k%4]; d=min(BAR,b-t)
        st(ep(ch,d),t,1.0 if full else .8,-.2); st(bass(ch[0]-12,d*.9),t,1)
        if full: st(pad([c+12 for c in ch[:3]],d),t,.9,.3)
        for i in range(4):
            bt=t+i*BEAT
            if bt>=b: break
            if i in(0,2): st(kick(),bt,.9 if full else .6)
            if i in(1,3): st(snare(),bt,.55 if full else .35,.1)
            for h in(0,.5): st(hat(),bt+h*BEAT+(.03 if h else 0),1,.4)
        if full:
            for j,n in enumerate([ch[3]+12,ch[2]+12,ch[1]+24]): st(bell(n),t+BEAT*(j*1.25+.5),1,-.4+j*.4)
        t+=BAR; k+=1
S=lambda x: x+10.05 if x<25.3 else (x+14.7 if x<35 else x+15.0)
# воспоминание: тёплые клавиши
t=0.0
for ch in hap[:3]:
    st(ep([c+12 for c in ch],BAR),t,.9,-.2); st(pad(ch,BAR),t,.8); t+=BAR
for i,n in enumerate([76,79,81,84,81,79]): st(bell(n,1.2),0.4+i*BEAT,.5,(i%2)*.6-.3)
st(pad([57,60,64],2.0),8.15,1.0)
groove(S(0.0),S(20.3),sad,False)
t=S(20.85)
for ch in[[57,60,64],[53,57,60],[48,52,55],[55,59,62],[53,57,60]]:
    st(pad(ch,BAR),t,1.2); t+=BAR
for i,n in enumerate([72,76,79,84,79,76]*4):
    st(bell(n,.5),34.9+i*BEAT/2,.5,(-.5+(i%3)*.5))
rn=t_(1.6); riser=bp(rng.standard_normal(len(rn)),800,7000)*(rn/1.6)**2*.25; st(riser,S(28.4),1)
groove(S(30.0),END,hap,True)
M=np.stack([L,R],1)
fade=np.clip((END-np.arange(N)/SR)/2.0,0,1); M*=fade[:,None]
# ---- звуки ----
def pop(f=900): t=t_(.12); return np.sin(2*np.pi*np.cumsum(f+600*np.exp(-t*40))/SR)*np.exp(-t*35)*.35
def buzz(): t=t_(.35); x=np.sign(np.sin(2*np.pi*110*t))*.25+np.sign(np.sin(2*np.pi*117*t))*.2; return lp(x,2500)*np.exp(-t*6)
def crackle(d=1.2):
    t=t_(d); x=np.zeros(len(t))
    for i in range(40):
        p=int(rng.random()*len(t)); s=hp(rng.standard_normal(600),3000)*np.exp(-np.arange(600)/80); x[p:p+600]+=s[:len(x)-p]*.5
    return x
def ding(): t=t_(1.5); return (np.sin(2*np.pi*1568*t)+.5*np.sin(2*np.pi*2352*t))*np.exp(-t*3)*.25
def whoosh(d=.6,up=True):
    t=t_(d); n=rng.standard_normal(len(t)); o=np.zeros_like(n); seg=1200
    for i in range(0,len(n),seg):
        r=i/len(n); r=r if up else 1-r; fc=300*(20**r)
        o[i:i+seg]=bp(n[max(0,i-1500):i+seg],fc*.7,min(fc*1.6,20000))[-len(n[i:i+seg]):]
    return o*np.sin(np.pi*t/d)**2*.5
def click(): t=t_(.03); return hp(rng.standard_normal(len(t)),2500)*np.exp(-t*200)*.35
def chime(): t=t_(1.2); return sum(np.sin(2*np.pi*hz(n)*t)*np.exp(-t*4)*np.minimum(1,(t-k*.08).clip(0)*999)*.12 for k,n in enumerate([76,79,84]))
def impact(): t=t_(2.); sub=np.sin(2*np.pi*np.cumsum(35+80*np.exp(-t*8))/SR)*np.exp(-t*2); return np.tanh((sub+lp(rng.standard_normal(len(t)),2500)*np.exp(-t*5)*.4)*1.5)*.6
for a in(9.35,11.6,14.2): put(FX,pop(),S(a))
for a in(13.1,19.9): put(FX,buzz(),S(a))
put(FX,crackle(),S(16.9),.8); put(FX,pop(500),S(18.8),1.2)
put(FX,ding(),S(21.25)); put(FX,whoosh(.7),S(22.1),.8)
put(FX,whoosh(.5),2.75,.6); put(FX,whoosh(.8,False),6.0,.5); put(FX,whoosh(.7),7.9,.7)
put(FX,whoosh(.6),34.75,.7); put(FX,whoosh(.4),35.9,.5); put(FX,click(),38.25,1.5); put(FX,chime(),39.7)
put(FX,pop(1100),39.75); put(FX,click(),40.2,1.5); put(FX,whoosh(.6),S(26.0),.7); put(FX,pop(),S(26.5))
for i in range(8): put(FX,click(),S(26.75)+i*.12)
put(FX,chime(),S(27.85)); put(FX,whoosh(1.0),S(29.2),.9); put(FX,impact(),S(30.0),.9)
put(FX,pop(800),S(31.0)); put(FX,pop(1000),S(31.5)); put(FX,whoosh(.6,False),S(37.55),.7); put(FX,pop(),S(39.1))
V,_=sf.read('voice.wav'); V=V[:N]
# приглушение музыки под голос
e=np.abs(V); k=int(SR*.05); env=np.convolve(e,np.ones(k)/k,'same'); env=np.clip(env/0.05,0,1)
env=np.convolve(env,np.ones(int(SR*.2))/int(SR*.2),'same'); duck=1-.7*env
mus=M*duck[:,None]*0.28
mix=mus+np.stack([V,V],1)*1.25+np.stack([FX,FX],1)*.6
peak=np.abs(mix).max(); mix=mix/peak*.95 if peak>.95 else mix
sf.write('mix.wav',mix,SR); print('peak',peak)
