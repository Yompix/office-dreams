# Музыка и звуки шортса YOMP «Игра из тетрадки». Всё синтезировано здесь, без сэмплов.
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
SR=48000; END=60.0; N=int(SR*END); rng=np.random.default_rng(7)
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
def clap():
    t=t_(.3); n=bp(rng.standard_normal(len(t)),900,5000); env=sum(np.exp(-(t-d).clip(0)*60)*(t>=d) for d in(0,.012,.024))
    return n*env*.6
def pluck(n,d=.5):   # пиццикато «тетрадки»
    t=t_(d); f=hz(n); return (np.sin(2*np.pi*f*t)+.3*np.sin(4*np.pi*f*t))*np.exp(-t*9)*.13
def ep(notes,dur):
    t=t_(dur); x=np.zeros(len(t))
    for n in notes:
        f=hz(n); x+=np.sin(2*np.pi*f*t+.9*np.sin(2*np.pi*f*t)*np.exp(-t*3))*np.exp(-t*1.1)
    env=np.minimum(1,t/.01)*np.clip((dur-t)/.3,0,1); return lp(x*env,2600)*.07
def pad(notes,dur):
    t=t_(dur); x=np.zeros(len(t))
    for n in notes:
        for d in(-.004,.004): ph=hz(n)*(1+d)*t; x+=2*(ph-np.floor(ph+.5))
    env=np.minimum(1,t/.6)*np.clip((dur-t)/.6,0,1); return lp(x*env,1400)*.035
def bell(n,d=1.4): t=t_(d); f=hz(n); return np.sin(2*np.pi*f*t+1.6*np.sin(2*np.pi*f*3.5*t)*np.exp(-t*5))*np.exp(-t*3)*.09
def box(n,d=1.2): t=t_(d); f=hz(n); return (np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*4.2*t)*np.exp(-t*8))*np.exp(-t*3.5)*.1   # музыкальная шкатулка
def bass(n,d): t=t_(d); return np.tanh(np.sin(2*np.pi*hz(n)*t)*1.5)*np.exp(-t*1.2)*np.clip((d-t)/.05,0,1)*.28
BPM=110; BEAT=60/BPM; BAR=4*BEAT
C=[[48,52,55,60],[45,48,52,57],[41,45,48,53],[43,47,50,55]]   # C Am F G
def groove(a,b,chords,lvl,bells=True):
    t=a; k=0
    while t<b-.05:
        ch=chords[k%4]; d=min(BAR,b-t)
        st(ep([c+12 for c in ch],d),t,.9,-.2); st(bass(ch[0]-12,d*.9),t,1)
        if lvl>1: st(pad([c+12 for c in ch[:3]],d),t,.8,.3)
        for i in range(4):
            bt=t+i*BEAT
            if bt>=b: break
            if i in(0,2): st(kick(),bt,.85 if lvl>1 else .55)
            if i in(1,3): st(snare(),bt,.5 if lvl>1 else .3,.1)
            for h in(0,.5):
                if bt+h*BEAT<b: st(hat(),bt+h*BEAT,1,.4)
        if bells and lvl>1:
            for j,n in enumerate([ch[3]+24,ch[2]+24,ch[1]+24,ch[2]+24]):
                if t+BEAT*j<b: st(bell(n,.8),t+BEAT*(j+.5),.8,-.4+j*.25)
        t+=BAR; k+=1
# 0–10: тетрадка — пиццикато + колокольчики
mel=[72,76,79,76,74,77,81,77,72,76,79,84,83,79,74,79]
for i in range(int(8.6/(BEAT/2))):
    n=mel[i%16]; st(pluck(n),0.2+i*BEAT/2,1,((i%2)-.5)*.6)
    if i%4==0: st(pluck(C[(i//8)%4][0]),0.2+i*BEAT/2,1.2)
# клякса: грустный «уа-уа»
def wah(n0,d=.45):
    t=t_(d); f=hz(n0)*(1-.06*t/d); ph=np.cumsum(f)/SR; x=2*(ph-np.floor(ph+.5)); h=len(x)//2; y=np.concatenate([lp(x[:h],900),lp(x[h:],600)]); return y*np.sin(np.pi*t/d)*.12
for i,n in enumerate([62,61,60,59]): st(wah(n,.5 if i<3 else 1.0),8.9+i*.32,1)
# 10.9–16.6 ночи: тихий грув
groove(10.9,16.7,C,1,False)
# 16.75 мама: всё стоп. 17–20 — только тиканье
# 20.6–23.4 грусть: пэд в миноре
for i,ch in enumerate([[45,48,52],[41,45,48],[43,47,50]]): st(pad(ch,1.5),20.4+i*1.0,1.4)
for i,n in enumerate([60,59,58,57]): st(wah(n-12+24,.45 if i<3 else 1.1),22.9+i*.3,.9)
# 24.2–31.7 Соня: музыкальная шкатулка
sm=[79,84,88,86,84,79,81,84,79,76,77,81,79,76,74,72]
for i in range(int(7.2/(BEAT))):
    st(box(sm[i%16]),24.4+i*BEAT,1,((i%3)-1)*.5)
    if i%4==0: st(pad([c+12 for c in C[(i//4)%4][:3]],BAR),24.4+i*BEAT,.6)
# 32.6–43 сайт: полный грув
groove(32.6,43.0,C,2)
rn=t_(1.0); st(bp(rng.standard_normal(len(rn)),800,7000)*(rn/1.0)**2*.25,31.6,1)
# 43–51.2 кухня: светлый грув без барабанов в начале
groove(43.0,51.2,[C[2],C[0],C[3],C[0]],2)
# 51.2–60 финал
groove(51.2,END,C,2)
M=np.stack([L,R],1)
tt=np.arange(N)/SR
gate=np.ones(N); gate[(tt>16.75)&(tt<20.5)]=0.0                 # мама — тишина в музыке
gate=np.convolve(gate,np.ones(int(SR*.08))/int(SR*.08),'same')
M*=(gate*np.clip((END-tt)/1.2,0,1))[:,None]
# ---- звуки ----
def pop(f=900): t=t_(.12); return np.sin(2*np.pi*np.cumsum(f+600*np.exp(-t*40))/SR)*np.exp(-t*35)*.35
def boing(): t=t_(.35); f=220+500*np.exp(-t*9)*(1+.3*np.sin(2*np.pi*18*t)); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*7)*.35
def splash(): t=t_(.8); return lp(rng.standard_normal(len(t)),1800)*np.exp(-t*5)*.6+np.sin(2*np.pi*np.cumsum(180-100*t)/SR)*np.exp(-t*8)*.3
def scratch(d=.25): t=t_(d); return bp(rng.standard_normal(len(t)),2000,7000)*(.6+.4*np.sin(2*np.pi*23*t))*np.sin(np.pi*t/d)*.25
def flip(): t=t_(.3); return bp(rng.standard_normal(len(t)),600,5000)*np.sin(np.pi*t/.3)**2*.45
def tick(): t=t_(.02); return hp(rng.standard_normal(len(t)),3000)*np.exp(-t*300)*.25
def recscratch(): t=t_(.5); f=900*(1-1.6*t).clip(.1); return bp(np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))+rng.standard_normal(len(t))*.5,300,4000)*np.exp(-t*2)*.35
def creak(d=.9): t=t_(d); f=140+60*np.sin(2*np.pi*1.3*t); return bp(np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))*(1+.5*rng.standard_normal(len(t))),400,2500)*np.sin(np.pi*t/d)*.12
def ding(n=88): t=t_(1.0); f=hz(n); return (np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*1.5*t))*np.exp(-t*4)*.2
def whoosh(d=.6,up=True):
    t=t_(d); n=rng.standard_normal(len(t)); o=np.zeros_like(n); seg=1200
    for i in range(0,len(n),seg):
        r=i/len(n); r=r if up else 1-r; fc=300*(20**r)
        o[i:i+seg]=bp(n[max(0,i-1500):i+seg],fc*.7,min(fc*1.6,20000))[-len(n[i:i+seg]):]
    return o*np.sin(np.pi*t/d)**2*.5
def tap(): t=t_(.04); return (hp(rng.standard_normal(len(t)),2000)*.5+np.sin(2*np.pi*1800*t))*np.exp(-t*150)*.3
def chime(): t=t_(1.4); return sum(np.sin(2*np.pi*hz(n)*t)*np.exp(-t*3.5)*(t>=k*.09)*.12 for k,n in enumerate([76,79,84,88]))
def thud(): t=t_(.5); return np.tanh(np.sin(2*np.pi*np.cumsum(60+90*np.exp(-t*25))/SR)*np.exp(-t*9)*2)*.6
def rain(d): t=t_(d); return hp(lp(rng.standard_normal(len(t)),6000),1500)*np.minimum(1,np.minimum(t,d-t)/.5)*.06
for a in np.arange(0.4,2.0,.28): put(FX,scratch(),a,.8)            # пишет «КАРАКУЛЯ»
for a in(3.2,3.6): put(FX,scratch(.4),a,.7)
put(FX,pop(1200),4.15,1.0)
for a in(6.25,6.95,7.85): put(FX,boing(),a)
put(FX,ding(91),7.4,.6); put(FX,splash(),8.75,1.1)
for a in(10.0,10.3,10.6): put(FX,flip(),a)
put(FX,whoosh(.6),11.5,.6)
for i,a in enumerate(np.arange(13.3,16.5,.18)): put(FX,tick(),a,.8)
put(FX,recscratch(),16.8,1.0); put(FX,creak(1.0),16.9,.9)
put(FX,rain(3.0),20.5,1.0)
put(FX,creak(1.1),24.2,.8)
put(FX,whoosh(.9),31.7,.9)
for a in(33.25,34.85,35.75,38.0,40.1): put(FX,tap(),a,1.2)
for i in range(8): put(FX,tap(),34.3+i*.09,.5)                     # печатает «Миша»
for i in range(10): put(FX,tap(),36.05+i*.08,.45)                   # печатает «Каракуля»
for i in range(6): put(FX,ding(84+i*2),38.45+i*.2,.6)
put(FX,chime(),39.3,1.0)
put(FX,boing(),40.7); put(FX,pop(1000),41.4)
put(FX,whoosh(.4),43.0,.8)
put(FX,pop(1300),47.7,1.0); put(FX,thud(),48.55,1.0); put(FX,clap(),49.95,1.4)
put(FX,whoosh(.5),51.2,.5); put(FX,pop(),53.0,.6)
V,_=sf.read('voice.wav'); V=V[:N]
if V.ndim>1: V=V.mean(1)
V=np.pad(V,(0,N-len(V)))
e=np.abs(V); k=int(SR*.05); env=np.convolve(e,np.ones(k)/k,'same'); env=np.clip(env/0.05,0,1)
env=np.convolve(env,np.ones(int(SR*.2))/int(SR*.2),'same'); duck=1-.7*env
mus=M*duck[:,None]*0.28
mix=mus+np.stack([V,V],1)*1.25+np.stack([FX,FX],1)*.55
peak=np.abs(mix).max(); mix=mix/peak*.95 if peak>.95 else mix
sf.write('mix.wav',mix,SR); print('peak',peak)
