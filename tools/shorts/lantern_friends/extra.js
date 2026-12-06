// ===== предыстория: детство → вместе → переезд → 800 км =====
function chair(x,y,s,col){X.save();X.translate(x,y);X.scale(s,s);X.fillStyle='#1d1a24';rr(-200,-260,400,900,80);X.fill();X.fillStyle=col;rr(-150,-230,300,26,13);X.fill();X.restore()}
function grain(t,a){for(let i=0;i<220;i++){const h=hash(i*7.3+Math.floor(t*24)*13.1);X.fillStyle=`rgba(255,255,255,${a*hash(i+Math.floor(t*24))})`;X.fillRect(hash(i+h)*W,hash(i*3+h)*H,2,2)}}
function kidState(w,t,teen){
  const s=w==='T'?1:2;
  const st={breath:Math.sin(t*2*Math.PI/3+s),hx:noise1(t*.8,s)*8,hy:noise1(t*.7,s+4)*6,tilt:noise1(t*.5,s+8)*.04,lookX:noise1(t*.4,s+12)*.25,lookY:.45,eyeScale:teen?1:1.15,lid:0,lidSide:0,
    brow:.3,browL:0,browR:0,browAng:0,smile:.8,blush:.3,talking:0,mouth:0,noSet:!teen,blink:0};
  for(const b of[1.2,3.6,4.9,6.3,7.4].map(v=>v+(w==='L'?.4:0))){const d=t-b;if(d>=0&&d<.16)st.blink=Math.sin(d/.16*Math.PI)}
  // смеются (рот открыт ритмично), переглядываются
  const lg=Math.max(win(t,.9,1.9,.15,.2),win(t,3.9,4.7,.15,.2));
  st.mouth=lg*(.35+.25*Math.abs(Math.sin(t*16+s)));st.hy-=lg*Math.abs(Math.sin(t*16+s))*6;
  const look=Math.max(win(t,1.9,2.7,.2,.25),win(t,4.4,5.2,.2,.25));st.lookX=lerp(st.lookX,w==='T'?.95:-.95,look);st.lookY=lerp(st.lookY,0,look);
  st.tilt+=look*(w==='T'?.06:-.06);
  // азарт в игре
  const focus=win(t,3.1,3.9,.2,.2);st.brow-=focus*.6;st.browAng-=focus*.4;st.smile-=focus*.4;st.lookY+=focus*.3;
  return st;
}
function backstory(t){
  // комната Тёмы на весь экран
  const sat=1-ramp(t,5.9,7.6);
  X.drawImage(BG.T,-540,0,2160,1920);
  X.fillStyle='rgba(0,0,0,.25)';X.fillRect(0,0,W,H);
  const teen=eo(ramp(t,2.85,3.25)),lx=750+eo(ramp(t,6.0,7.2))*560,la=1-ramp(t,6.4,7.2);
  chair(330,1250,1,'#ff8a3d');chair(750,1250,1,'#4cc9f0');
  // дети, затем подростки (вспышка между ними)
  for(const [w,x,al] of [['T',330,1],['L',lx,la]]){
    X.save();X.globalAlpha=al;
    if(teen<1){X.globalAlpha=al*(1-teen);drawChar(w,x,1180+60,0.82,kidState(w,t,false))}
    if(teen>0){X.globalAlpha=al*teen;const st=kidState(w,t,true);
      if(w==='T'){const sd=win(t,6.6,10,.6,.1);st.lookX=lerp(st.lookX,.95,sd);st.lookY=lerp(st.lookY,.5,sd);st.smile=lerp(st.smile,-.5,sd);st.browAng+=sd*.9;st.brow-=sd*.2;st.mouth*=1-sd}
      drawChar(w,x,1150,0.95,st)}
    X.restore();
  }
  // свет экрана снизу
  let g=X.createLinearGradient(0,1500,0,H);g.addColorStop(0,'rgba(120,180,255,0)');g.addColorStop(1,'rgba(120,180,255,.25)');X.fillStyle=g;X.fillRect(0,1500,W,420);
  X.fillStyle='#0e0b10';X.fillRect(0,1780,W,140);
  // тёплый «плёночный» тон воспоминания, потом серость
  X.fillStyle=`rgba(255,170,90,${.14*sat})`;X.fillRect(0,0,W,H);
  if(sat<1){X.save();X.globalCompositeOperation='saturation';X.fillStyle=`rgba(128,128,128,${(1-sat)*.85})`;X.fillRect(0,0,W,H);X.restore()}
  const vg=X.createRadialGradient(W/2,H/2,500,W/2,H/2,1250);vg.addColorStop(0,'rgba(0,0,0,0)');vg.addColorStop(1,'rgba(0,0,0,.7)');X.fillStyle=vg;X.fillRect(0,0,W,H);
  grain(t,.35);
  const fl=win(t,2.8,3.3,.08,.35);if(fl>0){X.fillStyle=`rgba(255,240,210,${fl*.8})`;X.fillRect(0,0,W,H)}
  // подпись эпохи
  const lab=t<2.95?'ДЕТСТВО':t<5.8?'ШКОЛА':'';
  if(lab&&t<8.1){X.save();X.globalAlpha=win(t,0.15,5.9,.3,.3);X.font='900 54px IDB';X.textAlign='center';X.textBaseline='middle';const tw=X.measureText(lab).width+80;
    X.fillStyle='rgba(10,8,6,.7)';rr(W/2-tw/2,150,tw,96,48);X.fill();X.fillStyle='#ffd9a8';X.fillText(lab,W/2,200);X.restore()}
  // пустой стул — пауза
  // карта 800 км
  const mp=ramp(t,8.05,8.45);
  if(mp>0){X.save();X.globalAlpha=mp;X.fillStyle='#0b1020';X.fillRect(0,0,W,H);
    X.strokeStyle='rgba(120,150,210,.12)';X.lineWidth=2;for(let i=0;i<14;i++){X.beginPath();X.moveTo(0,i*150);X.lineTo(W,i*150+80);X.stroke();X.beginPath();X.moveTo(i*90,0);X.lineTo(i*90-60,H);X.stroke()}
    const A=[260,620],B=[820,1320],p=eo(ramp(t,8.4,9.4));
    X.setLineDash([22,18]);X.lineDashOffset=-t*60;X.strokeStyle='#ffffff';X.lineWidth=8;X.beginPath();X.moveTo(A[0],A[1]);X.quadraticCurveTo(900,700,lerp(A[0],B[0],p)+Math.sin(p*3.14)*120,lerp(A[1],B[1],p));X.stroke();X.setLineDash([]);
    const pin=(x,y,c,n)=>{X.fillStyle=c;X.shadowColor=c;X.shadowBlur=30;X.beginPath();X.arc(x,y,26,0,7);X.fill();X.shadowBlur=0;X.fillStyle='#fff';X.font='800 44px IDBo';X.textAlign='center';X.fillText(n,x,y-60)};
    pin(A[0],A[1],'#ff8a3d','Тёма');if(p>.98)pin(B[0],B[1],'#4cc9f0','Лёха');
    X.font='900 170px IDB';X.textAlign='center';X.textBaseline='middle';X.fillStyle='#fff';X.fillText(Math.round(800*p)+' КМ',W/2,1000);
    X.restore()}
  if(t<8.2)captions(t,1640);
  const out=ramp(t,9.75,10.05);if(out>0){X.fillStyle=`rgba(0,0,0,${out})`;X.fillRect(0,0,W,H)}
}

// ===== телефон Лёхи: сайт Yompix → LANTERN → скачать =====
const SITE={};
function loadSite(){const names=['home'].concat([...Array(9)].map((_,i)=>'s0'+i));
  return Promise.all(names.map(n=>new Promise(r=>{const im=new Image();im.onload=()=>{SITE[n]=im;r()};im.src='site/'+n+'.jpg'})))}
function sitePhone(t){
  const a=win(t,34.8,40.3,.35,.35);if(a<=0)return;
  const PW=470,PHh=Math.round(PW*844/390),cx=770,cy=1000+(1-eo(a))*1200;
  X.save();X.translate(cx-PW/2,cy-PHh/2);
  X.shadowColor='rgba(0,0,0,.6)';X.shadowBlur=60;X.fillStyle='#0c0c0e';rr(-18,-18,PW+36,PHh+36,64);X.fill();X.shadowBlur=0;
  X.save();rr(0,0,PW,PHh,48);X.clip();
  const k3=PW/1170; // пикселей экрана на пиксель снимка
  const slide=eo(ramp(t,35.9,36.35));
  if(slide<1)X.drawImage(SITE.home,-slide*PW,0,PW,PHh);
  if(slide>0){
    const y=960*ease(ramp(t,36.45,37.85)),k=Math.min(8,Math.floor(y/120)),dy=(y-120*k)*3*k3;
    X.save();X.translate((1-slide)*PW,0);
    if(k<8)X.drawImage(SITE['s0'+(k+1)],0,360*k3-dy,PW,PHh);
    X.drawImage(SITE['s0'+k],0,-dy,PW,PHh);
    // кнопка Android
    const hl=win(t,37.85,40.3,.25,.2);
    if(hl>0){const s=PW/390,bx=18*s,by=(1241.8-960)*s,bw=354*s,bh=48*s;
      X.strokeStyle=`rgba(255,182,72,${hl*(.7+.3*Math.sin(t*12))})`;X.lineWidth=6;rr(bx-6,by-6,bw+12,bh+12,10);X.stroke();
      const tp=ramp(t,38.25,38.7);if(tp>0&&tp<1){X.fillStyle=`rgba(255,255,255,${.5*(1-tp)})`;X.beginPath();X.arc(bx+bw*.55,by+bh/2,20+tp*90,0,7);X.fill()}
      if(t>38.25&&t<38.7){X.fillStyle='rgba(255,255,255,.25)';X.fillRect(bx,by,bw,bh)}}
    X.restore();
    // загрузка
    const dl=win(t,38.6,40.3,.2,.2);
    if(dl>0){const pr=eo(ramp(t,38.7,39.7));X.save();X.globalAlpha=dl;X.translate(0,PHh-200+(1-eo(dl))*120);
      X.fillStyle='rgba(22,22,26,.96)';rr(16,0,PW-32,170,26);X.fill();X.fillStyle='#fff';X.font='700 26px IDBo';X.textAlign='left';X.textBaseline='middle';
      X.fillText(pr<1?'LANTERN-2.0.3.apk':'✓ LANTERN скачан',42,48);X.fillStyle='#9a9aa5';X.font='600 22px ISB';X.fillText(pr<1?Math.round(pr*54)+' из 54 МБ':'Открыть и установить',42,88);
      X.fillStyle='#33333b';rr(42,120,PW-84,14,7);X.fill();X.fillStyle=pr<1?'#ffb648':'#46e07a';rr(42,120,(PW-84)*pr,14,7);X.fill();X.restore()}
  }
  X.restore();
  // адрес сайта над телефоном
  X.font='800 30px IDBo';X.textAlign='center';X.textBaseline='middle';const u='yompix.github.io/studio',uw=X.measureText(u).width+70;
  X.fillStyle='rgba(255,255,255,.95)';rr(PW/2-uw/2,-92,uw,58,29);X.fill();X.fillStyle='#111';X.fillText('🔒 '+u,PW/2,-62);
  X.restore();
}
