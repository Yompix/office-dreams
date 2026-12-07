# Музыка и звуки ролика YOMP «Не моя игра» (18+, нуар). Всё синтезировано здесь, без сэмплов.
import numpy as np, soundfile as sf, json
from scipy.signal import butter, sosfilt
SR=48000; rng=np.random.default_rng(11)
T=json.load(open('timeline.json')) if __import__('os').path.exists('timeline.json') else {}
END=T.get('END',60.0); N=int(SR*END)
g=lambda k,d: T.get(k,d)
GAME=g('game',3.9); REJ=g('rej',[9.3,10.9,12.4]); REJ0=g('rej0',9.1); CENS=g('cens',14.0); LOGO=g('logo',22.6); PH=g('phone',23.6)
WIN=g('win',41.4); FIN=g('fin',51.4); OK=g('ok',32.3)
TAPS=T.get('taps') or json.load(open('site/card.json')).get('taps',[])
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
saw=lambda f,t: 2*(f*t-np.floor(f*t+.5))
def kick(): t=t_(.45); f=45+110*np.exp(-t*28); return np.tanh(np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*6)*2.5)*.85
def snare(): t=t_(.45); return hp(rng.standard_normal(len(t)),900)*np.exp(-t*12)*.45+np.sin(2*np.pi*180*t)*np.exp(-t*25)*.3
def hat(o=False): t=t_(.18 if o else .05); return hp(rng.standard_normal(len(t)),7500,4)*np.exp(-t*(20 if o else 90))*.15
def bass(n,d): t=t_(d); x=saw(hz(n),t)+saw(hz(n)*1.005,t); e8=np.exp(-t*8); return (lp(x,1400)*e8+lp(x,500)*(1-e8))*np.clip((d-t)/.03,0,1)*np.minimum(1,t/.005)*.22
def pad(notes,dur,cut=1600):
    t=t_(dur); x=np.zeros(len(t))
    for n in notes:
        for d in(-.006,0,.006): x+=saw(hz(n)*(1+d),t)
    env=np.minimum(1,t/.8)*np.clip((dur-t)/.8,0,1); return lp(x*env,cut)*.03
def lead(n,d):
    t=t_(d); f=hz(n)*(1+.004*np.sin(2*np.pi*5.5*t)*np.minimum(1,t/.3)); ph=np.cumsum(f)/SR
    x=2*(ph-np.floor(ph+.5))+.5*np.sign(np.sin(2*np.pi*ph*.5)); env=np.minimum(1,t/.02)*np.clip((d-t)/.15,0,1)*np.exp(-t*.6)
    return lp(x*env,2400)*.05
def drone(d,n=33): t=t_(d); x=saw(hz(n),t)+saw(hz(n)*1.01,t)+.6*np.sin(2*np.pi*hz(n-12)*t); return lp(x,280)*(1+.25*np.sin(2*np.pi*.15*t))*np.minimum(1,t/1.5)*np.clip((d-t)/1.0,0,1)*.12
BPM=100; B=60/BPM; BAR=4*B
CH=[[45,48,52],[41,45,48],[43,47,50],[40,44,47]]   # Am F G E — нуар
def drive(a,b,lvl=2,cut=None):
    t=a;k=0;mx_L=np.zeros(0)
    while t<b-.05:
        ch=CH[k%4]; d=min(BAR,b-t)
        st(pad([c+12 for c in ch],d+.6),t,1.0 if lvl>1 else .7,.25)
        for i in range(8):
            bt=t+i*B/2
            if bt>=b: break
            st(bass(ch[0]-12+(12 if i%2 else 0),B/2*.85),bt,1)
            if lvl>=2: st(hat(i%2==1 and i%4==3),bt+B/4,1,.35)
        for i in range(4):
            bt=t+i*B
            if bt>=b: break
            st(kick(),bt,.9 if lvl>=2 else .6)
            if i in(1,3) and lvl>=2: st(snare(),bt,.55,-.1)
        if lvl>=3:
            mel=[ch[2]+24,ch[1]+24,ch[0]+24,ch[2]+24-12+12]
            for j,n in enumerate(mel):
                if t+j*B<b: st(lead(n,B*.95),t+j*B,1,-.3)
        t+=BAR;k+=1
# 0–GAME: ночь, монитор — дрон и тиканье
st(drone(GAME+.8),0,1)
# игра: погоня
drive(GAME,REJ0,3)
# отказы: тишина, глухой дрон
st(drone(CENS-REJ0+.5,28),REJ0,1.1)
# цензура: та же игра, но «из-под подушки» (рисуем в отдельный буфер и режем НЧ)
L0,R0=L.copy(),R.copy(); L[:]=0;R[:]=0
drive(CENS,LOGO-.2,2)
L[:]=L0+lp(L,700);R[:]=R0+lp(R,700)
for i,ch in enumerate([[45,48,52],[41,45,48]]): st(pad(ch,4.5,900),CENS+i*4,1.3)
# логотип: подъём и удар
rt=t_(1.6); st(bp(rng.standard_normal(len(rt)),400,8000)*(rt/1.6)**3*.4,LOGO-1.0,1)
# сайт: ровный грув
drive(PH,WIN,2)
# окна: полный трек с мелодией
drive(WIN,END,3)
M=np.stack([L,R],1); tt=np.arange(N)/SR
gate=np.ones(N); gate[(tt>REJ0)&(tt<CENS)]=.0; gate=np.convolve(gate,np.ones(int(SR*.06))/int(SR*.06),'same')
M*=(np.maximum(gate,((tt>REJ0)&(tt<CENS))*1.0)*np.clip((END-tt)/1.5,0,1))[:,None]
# ---- звуки ----
def tap(): t=t_(.04); return (hp(rng.standard_normal(len(t)),2000)*.5+np.sin(2*np.pi*1800*t))*np.exp(-t*150)*.3
def tick(): t=t_(.02); return hp(rng.standard_normal(len(t)),3000)*np.exp(-t*300)*.22
def thud(): t=t_(.7); return np.tanh(np.sin(2*np.pi*np.cumsum(45+120*np.exp(-t*30))/SR)*np.exp(-t*6)*3)*.7+lp(rng.standard_normal(len(t)),1500)*np.exp(-t*20)*.3
def ping(): t=t_(.6); return np.sin(2*np.pi*1320*t)*np.exp(-t*8)*.12+np.sin(2*np.pi*990*t)*np.exp(-t*10)*.1
def glitchs(d=.35): t=t_(d); x=np.sign(np.sin(2*np.pi*np.cumsum(200+3000*rng.random(len(t))**8)/SR)); return bp(x,300,6000)*(rng.random(len(t))>.3)*.18
def siren(d=3.0): t=t_(d); f=750+250*np.sin(2*np.pi*.9*t); return bp(np.sin(2*np.pi*np.cumsum(f)/SR),400,2000)*np.minimum(1,np.minimum(t,d-t)/.8)*.09
def rain(d): t=t_(d); return hp(lp(rng.standard_normal(len(t)),6000),1500)*np.minimum(1,np.minimum(t,d-t)/.5)*.05
def engine(d): t=t_(d); f=55+35*np.clip(t/2,0,1); return lp(saw(1,np.cumsum(f)/SR)*(1+.3*np.sin(2*np.pi*f*.5*t)),400)*np.minimum(1,np.minimum(t,d-t)/.3)*.15
def hit(): t=t_(1.8); return np.tanh((np.sin(2*np.pi*np.cumsum(40+80*np.exp(-t*15))/SR)*np.exp(-t*2.5)+lp(rng.standard_normal(len(t)),3000)*np.exp(-t*6)*.5)*2)*.6
def chime(): t=t_(1.4); return sum(np.sin(2*np.pi*hz(n)*t)*np.exp(-t*3.5)*(t>=k*.09)*.12 for k,n in enumerate([69,72,76,81]))
def whoosh(d=.6):
    t=t_(d); n=rng.standard_normal(len(t)); o=np.zeros_like(n); seg=1200
    for i in range(0,len(n),seg):
        fc=300*(20**(i/len(n))); o[i:i+seg]=bp(n[max(0,i-1500):i+seg],fc*.7,min(fc*1.6,20000))[-len(n[i:i+seg]):]
    return o*np.sin(np.pi*t/d)**2*.5
put(FX,rain(GAME+.3),0,1)
for a in np.arange(.3,GAME,1.0): put(FX,tick(),a,1)
for a in np.arange(.8,GAME-.6,.11): put(FX,tap(),a+rng.random()*.03,.35)   # клавиатура
put(FX,whoosh(.5),GAME-.45,.8)
put(FX,engine(REJ0-GAME),GAME,1); put(FX,siren(REJ0-GAME-.8),GAME+.6,1); put(FX,rain(REJ0-GAME),GAME,1.2)
put(FX,glitchs(.5),g('title',7.6),1)
put(FX,hit(),REJ0,.7)
for a in REJ: put(FX,ping(),a-.05,1); put(FX,thud(),a+.35,1)
put(FX,glitchs(.4),CENS,1); put(FX,glitchs(.3),g('cens_on',15.2),.8)
for a in np.arange(CENS+.5,LOGO-.5,.13): put(FX,tap(),a+rng.random()*.03,.25)
put(FX,hit(),LOGO+.7,1)
for tp in TAPS: put(FX,tap(),tp[0]+.05,1.3)
put(FX,chime(),OK,1)
put(FX,whoosh(.6),WIN-.3,.7)
put(FX,hit(),FIN,.6)
V,_=sf.read('voice.wav'); V=V[:N]
if V.ndim>1: V=V.mean(1)
V=np.pad(V,(0,N-len(V)))
e=np.abs(V); k=int(SR*.05); env=np.convolve(e,np.ones(k)/k,'same'); env=np.clip(env/0.05,0,1)
env=np.convolve(env,np.ones(int(SR*.2))/int(SR*.2),'same'); duck=1-.65*env
mus=M*duck[:,None]*0.30
mix=mus+np.stack([V,V],1)*1.3+np.stack([FX,FX],1)*.5
peak=np.abs(mix).max(); mix=mix/peak*.95 if peak>.95 else mix
sf.write('mix.wav',mix,SR); print('peak',peak)
