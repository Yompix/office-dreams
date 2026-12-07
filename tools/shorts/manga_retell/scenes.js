// ===== Пересказ манги, серия 1: сцены. Рисунки свои: безликий странник в плаще, огонёк-эльф, тени. Героев манги не рисуем. =====
let END=55;const RED='#d8232a',BONE='#e9e1d2';
function loadAll(){return Promise.all([document.fonts.load('900 80px IDB'),document.fonts.load('700 40px IDBo'),document.fonts.load('600 40px ISB')]).then(()=>document.fonts.ready)}
const CH=id=>(D&&D.chunks.filter(c=>c.id===id))||[];
const SA=id=>{const c=CH(id);return c.length?c[0].a:0},SB=id=>{const c=CH(id);return c.length?c[c.length-1].b:0};
// ---------- подписи ----------
function caps(t,y){if(!D)return;const ch=D.chunks.find(c=>t>=c.a-.08&&t<=c.b+.3);if(!ch)return;
  const a=win(t,ch.a-.08,ch.b+.3,.1,.15);X.save();X.globalAlpha=a;X.font='900 62px IDB';X.textBaseline='middle';
  const ws=ch.w.map(w=>({...w,w:w.w.replace(/Йомп/g,'YOMP')})),sp=22,wid=ws.map(w=>X.measureText(w.w.toUpperCase()).width),max=920;
  let L=[[]],lw=[0];ws.forEach((w,i)=>{const k=L.length-1;if(lw[k]+wid[i]>max&&L[k].length){L.push([]);lw.push(0)}L[L.length-1].push(i);lw[L.length-1]+=wid[i]+sp});
  const key=/^(YOMP|БЕРСЕРК|ЧЁРНЫЙ|МЕЧНИК|ЧУДОВИЩА|БАРОНА|НЕНАВИСТИ|МАНГУ|ЖЕНЩИНОЙ|ЭЛЬФА|СОЛДАТА|ПАК)/;
  L.forEach((ln,li)=>{let x=W/2-(lw[li]-sp)/2;const yy=y+(li-(L.length-1)/2)*78;
    ln.forEach(i=>{const w=ws[i],on=t>=w.a-.04,s=w.w.toUpperCase(),k=key.test(s.replace(/[.,!?:—«»]/g,''));
      X.save();X.translate(x,yy);X.lineJoin='round';X.lineWidth=12;X.strokeStyle='rgba(0,0,0,.92)';X.strokeText(s,0,0);
      X.fillStyle=!on?'rgba(255,255,255,.33)':(k?RED:BONE);X.fillText(s,0,0);X.restore();x+=wid[i]+sp})});X.restore()}
function letterbox(a){if(a<=0)return;X.fillStyle="#000";X.fillRect(0,0,W,130*a);X.fillRect(0,H-130*a,W,130*a)}
// ---------- общее ----------
function rain(t,a,ang=.18,n=160){X.save();X.globalAlpha=a;X.strokeStyle='rgba(200,210,230,.35)';X.lineWidth=2;X.beginPath();
  for(let i=0;i<n;i++){const sp=1400+hash(i)*900,x=((hash(i*3)*W*1.4+t*sp*ang)%(W*1.4))-W*.2,y=((hash(i*7)*H+t*sp)%(H+200))-100;X.moveTo(x,y);X.lineTo(x-ang*60,y-60)}X.stroke();X.restore()}
function fog(t,y,a,col='200,200,210'){for(let i=0;i<6;i++){const x=((i*260+t*30*(1+i%3))%(W+600))-300;const g=X.createRadialGradient(x,y+Math.sin(i)*60,0,x,y,420);
  g.addColorStop(0,`rgba(${col},${a*.25})`);g.addColorStop(1,`rgba(${col},0)`);X.fillStyle=g;X.fillRect(x-420,y-420,840,840)}}
function sky(c1,c2){const g=X.createLinearGradient(0,0,0,H);g.addColorStop(0,c1);g.addColorStop(1,c2);X.fillStyle=g;X.fillRect(0,0,W,H)}
function inkSplat(x,y,r,seed,col=RED,a=1){X.save();X.globalAlpha=a;X.fillStyle=col;X.beginPath();for(let i=0;i<=24;i++){const an=i/24*Math.PI*2,rr2=r*(.6+hash(seed+i)*.7);X.lineTo(x+Math.cos(an)*rr2,y+Math.sin(an)*rr2)}X.fill();
  for(let i=0;i<9;i++){const an=hash(seed*3+i)*7,d=r*(1.2+hash(seed+i*5)*1.4);X.beginPath();X.arc(x+Math.cos(an)*d,y+Math.sin(an)*d,r*.08+hash(i+seed)*r*.12,0,7);X.fill()}X.restore()}
// странник: плащ с капюшоном, лица не видно, за спиной длинный свёрток в тряпках
function wanderer(x,y,s,o={}){const t=o.t||0,walk=o.walk||0,dir=o.dir||1,col=o.col||'#07070a',ph=t*5.2;
  X.save();X.translate(x,y);X.scale(s*dir,s);if(o.rim){X.shadowColor=o.rim;X.shadowBlur=18}
  // ноги
  X.fillStyle=col;[0,1].forEach(k=>{const sw=Math.sin(ph+k*Math.PI)*walk;X.save();X.translate(k?18:-18,-20);X.rotate(sw*.35);X.fillRect(-11,0,22,90);X.fillRect(-14,82,34,14);X.restore()});
  // свёрток за спиной
  X.save();X.translate(10,-250);X.rotate(-.42);X.fillStyle='#16110d';X.fillRect(-20,-150,40,400);X.strokeStyle='#3a2c20';X.lineWidth=5;for(let i=0;i<9;i++){X.beginPath();X.moveTo(-22,-130+i*42);X.lineTo(22,-110+i*42);X.stroke()}X.restore();
  // плащ (развевается)
  const fl=Math.sin(t*2.3)*14+(o.wind||0);X.fillStyle=col;X.beginPath();X.moveTo(-38,-300);X.quadraticCurveTo(-95,-150,-90-fl*.5,0);
  for(let i=0;i<=6;i++)X.lineTo(-90+i*30-fl*.5+(i%2?8:-6),(i%2?-14:6)+Math.sin(t*4+i)*5);X.quadraticCurveTo(95,-150,38,-300);X.fill();
  // капюшон
  X.beginPath();X.moveTo(-46,-290);X.quadraticCurveTo(-52,-380,0,-392);X.quadraticCurveTo(52,-380,46,-290);X.quadraticCurveTo(0,-272,-46,-290);X.fill();
  if(o.eye){X.fillStyle=`rgba(216,35,42,${o.eye})`;X.shadowColor=RED;X.shadowBlur=20;X.fillRect(-14,-338,12,4);X.fillRect(6,-338,12,4)}
  X.restore()}
function soldier(x,y,s,o={}){X.save();X.translate(x,y);X.scale(s,s);X.fillStyle=o.col||'#0c0b10';const b=o.bob||0;
  X.fillRect(-30,-200+b,60,120);X.fillRect(-26,-80,20,80);X.fillRect(6,-80,20,80);X.beginPath();X.arc(0,-225+b,26,0,7);X.fill();
  X.beginPath();X.moveTo(-32,-232+b);X.lineTo(0,-262+b);X.lineTo(32,-232+b);X.fill();// шлем
  X.save();X.translate(28,-150+b);X.rotate(o.spear||-.15);X.fillRect(-3,-180,6,300);X.beginPath();X.moveTo(-10,-180);X.lineTo(0,-215);X.lineTo(10,-180);X.fill();X.restore();X.restore()}
function orb(x,y,r,t,a=1){X.save();X.globalAlpha=a;const g=X.createRadialGradient(x,y,0,x,y,r*4);g.addColorStop(0,'rgba(255,250,210,1)');g.addColorStop(.25,'rgba(190,255,200,.6)');g.addColorStop(1,'rgba(120,255,170,0)');
  X.fillStyle=g;X.beginPath();X.arc(x,y,r*4,0,7);X.fill();for(let i=0;i<6;i++){const an=t*3+i,d=r*1.6+Math.sin(t*5+i)*r*.5;X.fillStyle='rgba(220,255,220,.8)';X.beginPath();X.arc(x+Math.cos(an)*d,y+Math.sin(an)*d*.6,3,0,7);X.fill()}X.restore()}
// ---------- сцены ----------
function sTitle(t,t0){X.fillStyle='#000';X.fillRect(0,0,W,H);const u=t-t0;
  const k=eo(ramp(u,0,.6));inkSplat(W/2,880,260*k,3,RED,.9);X.save();X.strokeStyle=BONE;X.lineWidth=10;X.globalAlpha=ramp(u,.5,.8);X.beginPath();X.moveTo(140,1040);X.lineTo(140+800*eo(ramp(u,.5,1.0)),760);X.stroke();X.restore();
  X.save();X.textAlign='center';X.globalAlpha=ramp(u,.9,1.4);X.fillStyle=BONE;X.font='900 66px IDB';X.fillText('ПЕРЕСКАЗ МАНГИ',W/2,560);X.font='900 150px IDB';X.fillStyle='#fff';X.shadowColor='#000';X.shadowBlur=30;X.fillText('ГЛАВА 1',W/2,1240);
  X.font='700 54px IDBo';X.fillStyle=RED;X.fillText('ЧЁРНЫЙ МЕЧНИК',W/2,1330);X.restore()}
function sGate(t,t0){const u=t-t0;sky('#2b1a1a','#0b0909');
  const g=X.createRadialGradient(W/2,760,0,W/2,760,700);g.addColorStop(0,'rgba(255,140,60,.55)');g.addColorStop(1,'rgba(255,90,40,0)');X.fillStyle=g;X.fillRect(0,0,W,H);
  // город и ворота
  X.fillStyle='#120c0c';for(let i=0;i<12;i++){const x=i*100-20,h=160+hash(i)*220;X.fillRect(x,900-h,90,h);X.beginPath();X.moveTo(x-6,900-h);X.lineTo(x+45,900-h-70);X.lineTo(x+96,900-h);X.fill()}
  X.fillRect(0,880,W,H);X.fillStyle='#050404';X.fillRect(W/2-150,600,300,320);X.fillStyle='rgba(255,150,70,.5)';X.beginPath();X.moveTo(W/2-90,920);X.lineTo(W/2-90,720);X.arc(W/2,720,90,Math.PI,0);X.lineTo(W/2+90,920);X.fill();
  // дорога
  X.fillStyle='#1a1312';X.beginPath();X.moveTo(W/2-90,920);X.lineTo(W/2+90,920);X.lineTo(W+200,H);X.lineTo(-200,H);X.fill();
  // вороны
  X.fillStyle='#000';for(let i=0;i<7;i++){const x=(hash(i)*W+u*80*(1+hash(i*2)))%W,y=300+hash(i*5)*300,f=Math.sin(u*8+i)*14;X.beginPath();X.moveTo(x-26,y-f);X.lineTo(x,y);X.lineTo(x+26,y-f);X.lineTo(x,y+6);X.fill()}
  const p=ramp(u,0,(SB('e2')-t0)+.4),s=lerp(1.9,.75,eo(p));wanderer(W/2+lerp(80,0,p),lerp(2150,1180,eo(p)),s,{t:u,walk:1,rim:'rgba(255,150,80,.9)'});
  fog(u,1500,.8,'120,90,80');rain(u,.25,.1,60)}
function sNight(t,t0){const u=t-t0,ch=SA('e3')+1.9;X.fillStyle='#0c0807';X.fillRect(0,0,W,H);
  const fl=.85+.15*noise1(u*6,2),out=ramp(t,SB('e3')-.1,SB('e3')+.15);const c=(1-out);
  const g=X.createRadialGradient(820,1100,0,820,1100,900);g.addColorStop(0,`rgba(255,170,80,${.6*fl*c})`);g.addColorStop(1,'rgba(255,120,40,0)');X.fillStyle=g;X.fillRect(0,0,W,H);
  // стена, окно, кровать
  X.fillStyle='#1d1310';X.fillRect(0,1350,W,600);X.fillStyle=`rgba(40,26,20,${c})`;X.fillRect(80,1250,640,140);X.fillStyle='#120b09';X.fillRect(80,1380,40,200);X.fillRect(680,1380,40,200);
  X.fillStyle=`rgba(255,220,150,${c})`;X.fillRect(810,1180,20,60);X.beginPath();X.ellipse(820,1170,8+fl*3,18+fl*5,0,0,7);X.fill();
  // тень на стене: силуэт → щупальца
  const m=ramp(t,ch,ch+1.0);X.save();X.globalAlpha=.9*c;X.fillStyle='#000';X.translate(360,1250);
  X.beginPath();X.ellipse(0,-180,60,70,0,0,7);X.fill();X.beginPath();X.moveTo(-90,0);X.quadraticCurveTo(-110,-120,-40,-110);X.lineTo(40,-110);X.quadraticCurveTo(110,-120,90,0);X.fill();
  for(let i=0;i<7;i++){const an=-Math.PI/2+(i-3)*.42,L=m*(320+hash(i)*260);X.lineWidth=26*(1-.3*i/7);X.strokeStyle='#000';X.lineCap='round';X.beginPath();X.moveTo(0,-180);
    for(let k=1;k<=10;k++){const q=k/10;X.lineTo(Math.cos(an)*L*q+Math.sin(u*3+i+q*6)*40*q,-180+Math.sin(an)*L*q)}X.stroke()}
  if(m>0){X.fillStyle=RED;X.shadowColor=RED;X.shadowBlur=30;X.globalAlpha=m*c;X.fillRect(-34,-196,22,8);X.fillRect(12,-196,22,8)}X.restore();
  // странник сидит у края, без движения
  wanderer(860,1560,.95,{t:u*.3,dir:-1,col:'#050404',rim:'rgba(255,160,80,.6)',eye:ramp(t,ch+.6,ch+1)*.9*c});
  // удар: белая полоса
  const sl=ramp(t,SB('e3')-.35,SB('e3')-.15);if(sl>0&&sl<1||out>0&&out<1){X.save();X.strokeStyle='#fff';X.lineWidth=16*(1-out);X.beginPath();X.moveTo(0,700);X.lineTo(W*sl,1500);X.stroke();X.restore()}
  if(out>0)inkSplat(420,1080,200*eo(out),9,RED,.8*out)}
function sTavern(t,t0){const u=t-t0;sky('#2a1a10','#120a06');
  X.fillStyle='#1a1008';for(let i=0;i<6;i++)X.fillRect(i*200-20,0,26,H);X.fillStyle='#24170c';X.fillRect(0,1350,W,600);
  for(let i=0;i<3;i++){const g=X.createRadialGradient(180+i*360,260,0,180+i*360,260,320);g.addColorStop(0,'rgba(255,170,70,.45)');g.addColorStop(1,'rgba(255,170,70,0)');X.fillStyle=g;X.fillRect(0,0,W,H)}
  // столы
  X.fillStyle='#0e0804';X.fillRect(60,1250,420,40);X.fillRect(620,1300,400,40);
  // клетка-банка с огоньком на столе
  const cx=540,cy=1120;orb(cx,cy,18,u,.95);X.strokeStyle='#5a4630';X.lineWidth=5;for(let i=0;i<7;i++){X.beginPath();X.moveTo(cx-70+i*23,cy-90);X.lineTo(cx-70+i*23,cy+80);X.stroke()}X.fillStyle='#2a1e12';X.fillRect(cx-80,cy+80,160,20);X.fillRect(cx-80,cy-100,160,14);
  // солдаты вокруг, тычут копьями
  [[200,1600,1.25,-.35],[880,1620,1.3,.25],[380,1700,1.45,-.1],[720,1720,1.5,.05]].forEach(([x,y,s,sp],i)=>soldier(x,y,s,{bob:Math.abs(Math.sin(u*6+i))*-8,spear:sp+Math.sin(u*4+i)*.08}));
  // дверь открывается в конце реплики
  const d=ramp(t,SB('e4')-.3,SB('e4')+.2);if(d>0){X.fillStyle=`rgba(230,230,255,${d*.3})`;X.fillRect(0,0,W,H)}}
function sFight(t,t0){const u=t-t0,dur=SB('e5')-t0;sky('#1a0f0a','#0a0604');X.fillStyle='#24170c';X.fillRect(0,1350,W,600);
  // дверной проём с силуэтом
  const k=ramp(u,0,.8);X.fillStyle='rgba(210,215,235,.85)';X.fillRect(W/2-170,380,340,980);wanderer(W/2,1360,1.6*lerp(.9,1,k),{t:u,col:'#000',rim:'rgba(220,225,255,.8)'});
  // серия ударов: белые росчерки + брызги-кляксы, солдаты падают
  const hits=[.25,.42,.58,.74].map(f=>t0+.6+(dur-.9)*f);
  hits.forEach((h,i)=>{const v=t-h;if(v<0)return;const a=1-ramp(v,.05,.35);if(a>0){X.save();X.strokeStyle='#fff';X.lineWidth=22*a;X.beginPath();const y0=500+i*260;X.moveTo(-50,y0+200*(i%2));X.lineTo(W+50,y0+200*((i+1)%2));X.stroke();X.restore()}
    inkSplat(140+i*260,1380+hash(i)*120,34+hash(i*2)*22,i*13+2,RED,Math.min(1,v*4)*.75);
    soldier(140+i*260,1650+Math.min(v,.4)*300,1.2,{spear:1.4,col:`rgba(12,11,16,${1-ramp(v,.2,.6)})`})});
  hits.forEach((h,i)=>{if(t<h)soldier(140+i*260,1650,1.2,{bob:Math.sin(u*9+i)*4})});
  if(hits.some(h=>t>h&&t<h+.06)){X.fillStyle='rgba(255,255,255,.5)';X.fillRect(0,0,W,H)}}
function sCamp(t,t0){const u=t-t0;X.fillStyle='#04050a';X.fillRect(0,0,W,H);
  // лес
  X.fillStyle='#000';for(let i=0;i<14;i++){const x=i*85-30,h=600+hash(i)*500;X.beginPath();X.moveTo(x,1350);X.lineTo(x+45,1350-h);X.lineTo(x+90,1350);X.fill()}
  // глаза в лесу
  for(let i=0;i<6;i++){const on=win(t,t0+1+i*.6,SB('e6')+.5,.3,.3)*(.5+.5*Math.sin(u*2+i));X.fillStyle=`rgba(216,35,42,${on})`;const x=80+hash(i*3)*920,y=900+hash(i*7)*300;X.fillRect(x,y,14,5);X.fillRect(x+26,y,14,5)}
  X.fillStyle='#0b0806';X.fillRect(0,1350,W,600);
  const fl=.8+.2*noise1(u*7,1),g=X.createRadialGradient(540,1450,0,540,1450,700);g.addColorStop(0,`rgba(255,140,50,${.7*fl})`);g.addColorStop(1,'rgba(255,100,30,0)');X.fillStyle=g;X.fillRect(0,0,W,H);
  for(let i=0;i<5;i++){X.fillStyle=`rgba(255,${150+i*20},60,.85)`;X.beginPath();X.moveTo(500+i*20,1480);X.quadraticCurveTo(520+i*10,1380-fl*60-i*15,540,1300-fl*80+i*20);X.quadraticCurveTo(560-i*10,1380,580-i*20,1480);X.fill()}
  for(let i=0;i<14;i++){const p=(u*.6+hash(i))%1;X.fillStyle=`rgba(255,200,90,${1-p})`;X.fillRect(530+Math.sin(i+u*3)*40*p,1400-p*600,4,4)}
  wanderer(300,1560,1.05,{t:u*.2,col:'#030303'});orb(780+Math.sin(u*1.7)*40,1180+Math.sin(u*2.3)*30,14,u)}
function sCastle(t,t0){const u=t-t0;sky('#141722','#06070b');
  const lt=[.9,2.6,4.1].some(v=>u>v&&u<v+.12);if(lt){X.fillStyle='rgba(220,230,255,.35)';X.fillRect(0,0,W,H)}
  X.fillStyle='#030305';X.beginPath();X.moveTo(0,1300);X.quadraticCurveTo(540,700,W,1300);X.lineTo(W,H);X.lineTo(0,H);X.fill();
  const zx=lerp(1,1.6,eo(ramp(u,0,SB('e7')-t0)));X.save();X.translate(W/2,820);X.scale(zx,zx);
  X.fillStyle='#030305';X.fillRect(-160,-300,320,300);[-200,-60,80].forEach((x,i)=>{X.fillRect(x,-460+i*40,110,460);X.beginPath();X.moveTo(x-10,-460+i*40);X.lineTo(x+55,-560+i*40);X.lineTo(x+120,-460+i*40);X.fill()});
  // окно: лицо, которое трескается
  const cr=ramp(t,SA('e7')+2.4,SA('e7')+3.4);X.fillStyle=`rgba(216,35,42,${.6+.3*Math.sin(u*3)})`;X.fillRect(-40,-250,80,110);X.fillStyle='#000';X.beginPath();X.ellipse(0,-195,26,34,0,0,7);X.fill();
  if(cr>0){X.strokeStyle=RED;X.lineWidth=3;X.beginPath();X.moveTo(0,-229);X.lineTo(-8*cr,-200);X.lineTo(6*cr,-185);X.lineTo(-4*cr,-162);X.stroke();X.fillStyle=`rgba(255,230,120,${cr})`;X.fillRect(-14,-204,8,4);X.fillRect(6,-204,8,4)}
  X.restore();wanderer(220,1600,1.15,{t:u,wind:20,col:'#000',rim:'rgba(150,170,220,.9)'});rain(u,.5,.22,180)}
function sRoad(t,t0){const u=t-t0;sky('#0e0f14','#020203');
  // листы-главы улетают вдаль
  for(let i=0;i<16;i++){const p=(u*.25+hash(i))%1,z=1-p,x=W/2+(hash(i*3)-.5)*900*z,y=700+(hash(i*5)-.5)*500*z;X.save();X.translate(x,y);X.rotate(hash(i)*2+u);X.globalAlpha=z*.8;X.fillStyle=BONE;X.fillRect(-60*z,-80*z,120*z,160*z);X.restore()}
  X.fillStyle='#000';X.fillRect(0,1300,W,700);const p=ramp(u,0,SB('e8')-t0+.5);wanderer(W/2,lerp(1500,1340,p),lerp(1.1,.45,eo(p)),{t:u,walk:1,col:'#000',rim:'rgba(200,200,210,.8)'});rain(u,.6,.12,200);fog(u,1350,.7)}
function sEnd(t,t0){const u=t-t0;X.fillStyle='#050404';X.fillRect(0,0,W,H);inkSplat(W/2,560,200,21,RED,.9*ramp(u,0,.4));
  X.save();X.textAlign='center';X.globalAlpha=ramp(u,.2,.7);X.fillStyle='#fff';X.font='900 120px IDB';X.fillText('ГЛАВА 1',W/2,600);X.font='700 50px IDBo';X.fillStyle=BONE;X.fillText('дальше — глава 2',W/2,700);
  const b=ramp(u,.8,1.2);X.globalAlpha=b;X.fillStyle=RED;rr(W/2-300,860,600,120,60);X.fill();X.fillStyle='#fff';X.font='900 56px IDB';X.fillText('ПОДПИСАТЬСЯ',W/2,940);
  X.globalAlpha=ramp(u,1.0,1.4);X.fillStyle='rgba(255,255,255,.06)';rr(W/2-420,1060,840,190,30);X.fill();X.strokeStyle='rgba(255,46,136,.7)';X.lineWidth=3;rr(W/2-420,1060,840,190,30);X.stroke();
  X.fillStyle=BONE;X.font='600 34px ISB';X.fillText('Спонсор выпуска — YOMP, магазин игр',W/2,1120);X.fillStyle='#fff';X.font='900 52px IDB';X.fillText('yompix.github.io/studio',W/2,1200);
  X.globalAlpha=ramp(u,1.4,1.9)*.75;X.font='600 30px ISB';X.fillStyle=BONE;X.fillText('Пересказ своими словами, рисунки свои.',W/2,1330);X.fillText('Оригинал — манга Кэнтаро Миуры «Берсерк».',W/2,1372);X.fillText('Читайте мангу в официальном издании.',W/2,1414);X.restore()}
// ---------- монтаж ----------
const SC=[['e1',sTitle],['e2',sGate],['e3',sNight],['e4',sTavern],['e5',sFight],['e6',sCamp],['e7',sCastle],['e8',sRoad],['e9',sEnd]];
function render(t){X.setTransform(1,0,0,1,0,0);X.globalAlpha=1;X.globalCompositeOperation='source-over';X.filter='none';
  let i=0;for(let k=0;k<SC.length;k++)if(t>=(k?SA(SC[k][0])-.35:0))i=k;
  const t0=i?SA(SC[i][0])-.35:0;SC[i][1](t,t0);
  const f=1-ramp(t,t0,t0+.25);if(i&&f>0){X.fillStyle=`rgba(0,0,0,${f})`;X.fillRect(0,0,W,H)}
  vignette(.6,520);grain(t,.08);if(i>0&&i<8)letterbox(1);
  if(i>0&&i<8){X.save();X.globalAlpha=.55;X.font='700 30px ISB';X.textAlign='right';X.fillStyle='#fff';X.fillText('при поддержке YOMP · yompix.github.io',W-40,175);X.restore()}
  caps(t,i===8?1560:1700);
  if(t>END-.7){X.fillStyle=`rgba(0,0,0,${ramp(t,END-.7,END)})`;X.fillRect(0,0,W,H)}}
