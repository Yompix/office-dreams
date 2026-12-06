import soundfile as sf, numpy as np, json
VO=[("n1a",0.35,'N'),("n2a",5.7,'N'),("t1a",10.3,'T'),("l1a",13.4,'L'),("t2a",19.25,'T'),("l2a",20.8,'L'),("t3a",24.1,'T'),("l3a",25.65,'L'),("t4a",30.85,'T'),("l4a",33.3,'L'),("ts",34.75,'T'),("l5a",46.1,'L'),("t6a",50.8,'T'),("t7a",52.9,'E')]
END=58.0; SR=48000; N=int(END*SR)
W=json.load(open('words.json'))
tr={k:np.zeros(N) for k in 'TLNE'}; words=[]; vo={'T':[],'L':[]}
for k,at,who in VO:
    x,_=sf.read(f'vo/{k}.wav'); i=int(at*SR); tr[who][i:i+len(x)]+=x[:N-i]
    if who in vo: vo[who].append([at,round(at+len(x)/SR-.1,2)])
    for w,a,b in W[k]:
        if w=='—': continue
        words.append([w,round(at+a,3),round(at+b,3),'T' if who in 'NE' else who, 1 if who=='E' else 0])
env={}
for who in 'TL':
    x=tr[who]; hop=SR//30; e=np.array([np.sqrt((x[f*hop:(f+1)*hop+hop//2]**2).mean()) for f in range(int(END*30))])
    e=np.clip(e/np.percentile(e[e>0.005],90),0,1.2); env[who]=[round(float(v),3) for v in e]
sf.write('voice.wav',sum(tr.values()),SR)
json.dump({'words':words,'env':env,'END':END,'vo':vo},open('data.json','w'),ensure_ascii=False)
print('ok',len(words))
