# Музыка и звуки серии 1 (тёмное фэнтези). Всё синтезировано здесь.
import numpy as np, soundfile as sf, json
from scipy.signal import butter, sosfilt
SR=48000; D=json.load(open('data.json')); END=D['END']; N=int(SR*END); rng=np.random.default_rng(5)
A={};B={}
for c in D['chunks']: A.setdefault(c['id'],c['a']); B[c['id']]=c['b']
L=np.zeros(N); R=np.zeros(N); FX=np.zeros(N)
t_=lambda d: np.arange(int(SR*d))/SR
def put(buf,x,at,g=1.):
    i=int(at*SR)
    if i>=N or i<0: return
    x=x[:N-i]; buf[i:i+len(x)]+=x*g
def st(x,at,g=1.,pan=0.): put(L,x,at,g*np.cos((pan+1)*np.pi/4)*1.414); put(R,x,at,g*np.sin((pan+1)*np.pi/4)*1.414)
lp=lambda x,f: sosfilt(butter(2,f,'low',fs=SR,output='sos'),x)
hp=lambda x,f: sosfilt(butter(2,f,'high',fs=SR,output='sos'),x)
bp=lambda x,a,b: sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
hz=lambda n: 440*2**((n-69)/12)
saw=lambda f,t: 2*(f*t-np.floor(f*t+.5))
def choir(notes,d):   # «хор»: пилы с вибрато через полосовые форманты «а»
    t=t_(d); x=np.zeros(len(t))
    for n in notes:
        for dt in(-.004,0,.004): x+=saw(hz(n)*(1+dt)*(1+.003*np.sin(2*np.pi*5*t)),t)
    y=bp(x,650,1100)+.6*bp(x,1100,1400)+.3*lp(x,400); return y*np.minimum(1,t/1.2)*np.clip((d-t)/1.2,0,1)*.03
def drone(d,n=26): t=t_(d); x=saw(hz(n),t)+saw(hz(n)*1.007,t)+np.sin(2*np.pi*hz(n-12)*t); return lp(x,240)*np.minimum(1,t/2)*np.clip((d-t)/1.5,0,1)*.13
def taiko(): t=t_(.9); return np.tanh(np.sin(2*np.pi*np.cumsum(55+70*np.exp(-t*18))/SR)*np.exp(-t*5)*3)*.8+lp(rng.standard_normal(len(t)),900)*np.exp(-t*25)*.3
def thunder(d=3.): t=t_(d); return lp(rng.standard_normal(len(t)),300)*np.exp(-t*1.2)*(1+np.sin(2*np.pi*.8*t))*.9
def slash(): t=t_(.25); return bp(rng.standard_normal(len(t)),2500,9000)*np.sin(np.pi*t/.25)**2*.6
def clang(): t=t_(1.2); return sum(np.sin(2*np.pi*f*t)*np.exp(-t*(4+i)) for i,f in enumerate([1250,1870,2610,3400]))*.12
def crow(): t=t_(.35); return bp(saw(np.cumsum(500-300*t)/SR*SR/SR,t)*1+rng.standard_normal(len(t))*.6,700,2500)*np.sin(np.pi*t/.35)*.2
def fire(d): t=t_(d); n=rng.standard_normal(len(t)); return (lp(n,600)*.15+hp(n,3000)*(rng.random(len(t))>.997)*2)*np.minimum(1,np.minimum(t,d-t)/.5)*.5
def rainn(d): t=t_(d); return hp(lp(rng.standard_normal(len(t)),6000),1500)*np.minimum(1,np.minimum(t,d-t)/.6)*.06
def heart(): t=t_(.5); return np.sin(2*np.pi*48*t)*np.exp(-t*14)*.7
def tavern(d): t=t_(d); return bp(rng.standard_normal(len(t)),200,1500)*(1+.5*np.sin(2*np.pi*3*t))*np.minimum(1,np.minimum(t,d-t)/.4)*.12
# ---- музыка ----
st(drone(END),0,1)
prog=[[50,53,57],[46,50,53],[48,52,55],[45,49,52]]  # Dm Bb C A
t=A['e1']; k=0
while t<END-2: st(choir([n+12 for n in prog[k%4]],4.6),t,1.0,(k%2-.5)*.4); t+=4; k+=1
st(taiko(),A['e1']+.05,1.2); st(clang(),A['e1']+.6,1)
for x in np.arange(A['e5']+.4,B['e5'],60/140): st(taiko(),x,.9)          # бой
for x in np.arange(A['e7'],B['e7'],60/70): st(taiko(),x,.6)               # к замку
st(taiko(),A['e9'],1.1)
M=np.stack([L,R],1); tt=np.arange(N)/SR; M*=np.clip((END-tt)/1.5,0,1)[:,None]
# ---- звуки ----
for i in range(4): put(FX,crow(),A['e2']+.5+i*1.3,.8)
put(FX,rainn(B['e2']-A['e2']+.5),A['e2'],1)
for i in range(6): put(FX,heart(),A['e3']+1.6+i*.55,1)
put(FX,slash(),B['e3']-.35,1.2); put(FX,clang(),B['e3']-.25,.8)
put(FX,tavern(B['e4']-A['e4']+.3),A['e4']-.3,1)
d5=B['e5']-A['e5']
for f in(.25,.42,.58,.74): h=A['e5']-.35+.6+(d5-.9+.35)*f; put(FX,slash(),h-.05,1.3); put(FX,taiko(),h,.5)
put(FX,fire(B['e6']-A['e6']+.6),A['e6']-.3,1)
for v in(.9,2.6,4.1): put(FX,thunder(),A['e7']-.35+v,1)
put(FX,rainn(B['e8']-A['e7']+1),A['e7']-.3,1.4)
V,_=sf.read('voice.wav'); V=V[:N]; V=np.pad(V,(0,N-len(V)))
e=np.abs(V); k=int(SR*.05); env=np.convolve(e,np.ones(k)/k,'same'); env=np.clip(env/0.05,0,1); env=np.convolve(env,np.ones(int(SR*.2))/int(SR*.2),'same')
mix=M*(1-.6*env)[:,None]*.32+np.stack([V,V],1)*1.3+np.stack([FX,FX],1)*.5
p=np.abs(mix).max(); mix=mix/p*.95 if p>.95 else mix; sf.write('mix.wav',mix,SR); print('peak',p)
