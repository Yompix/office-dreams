// ===== сцены «Игра из тетрадки» =====
const END=60.0;
const BG={};
const SITE={};
const SITE_N=['c0','c1a','c1b','c2','c3a','c3b','c3c','c4','c5'];
function loadAll(){return Promise.all([document.fonts.load('700 90px HAND','Каракуля'),document.fonts.load('900 80px IDB','А'),document.fonts.load('800 40px IDBo','А'),document.fonts.load('600 30px ISB','А')]
  .concat(SITE_N.map(n=>new Promise(r=>{const i=new Image();i.onload=()=>{SITE[n]=i;r()};i.onerror=()=>r();i.src='site/'+n+'.jpg'}))))}

// ---------- заготовки фонов ----------
function buildPaper(w,h,seed){const c=mk(w,h),g=c.getContext('2d');
  g.fillStyle='#f7f3e8';g.fillRect(0,0,w,h);
  for(let i=0;i<9000;i++){g.fillStyle=`rgba(${120+hash(i+seed)*60|0},${110+hash(i*2+seed)*50|0},90,${hash(i*3+seed)*.05})`;g.fillRect(hash(i*5+seed)*w,hash(i*7+seed)*h,2,2)}
  g.strokeStyle='rgba(90,140,200,.32)';g.lineWidth=2;const st=46;for(let x=st/2;x<w;x+=st){g.beginPath();g.moveTo(x,0);g.lineTo(x,h);g.stroke()}for(let y=st/2;y<h;y+=st){g.beginPath();g.moveTo(0,y);g.lineTo(w,y);g.stroke()}
  g.strokeStyle='rgba(220,70,70,.55)';g.lineWidth=3;g.beginPath();g.moveTo(w-150,0);g.lineTo(w-150,h);g.stroke();
  const gr=g.createLinearGradient(0,0,90,0);gr.addColorStop(0,'rgba(0,0,0,.18)');gr.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=gr;g.fillRect(0,0,90,h);
  return c}
function buildWood(w,h){const c=mk(w,h),g=c.getContext('2d');const gr=g.createLinearGradient(0,0,0,h);gr.addColorStop(0,'#8a5a36');gr.addColorStop(1,'#6b4226');g.fillStyle=gr;g.fillRect(0,0,w,h);
  for(let i=0;i<140;i++){const y=hash(i)*h;g.strokeStyle=`rgba(${60+hash(i*3)*30|0},30,15,${.12+hash(i*5)*.18})`;g.lineWidth=1+hash(i*7)*3;g.beginPath();g.moveTo(0,y);for(let x=0;x<=w;x+=60)g.lineTo(x,y+Math.sin(x*.004+i)*14+noise1(x*.01,i)*8);g.stroke()}
  return c}
function buildRoom(){const c=mk(W,H),g=c.getContext('2d');
  let gr=g.createLinearGradient(0,0,0,H);gr.addColorStop(0,'#1b1d3a');gr.addColorStop(1,'#2a2440');g.fillStyle=gr;g.fillRect(0,0,W,H);
  // обои: вертикальные полосы
  g.fillStyle='rgba(255,255,255,.025)';for(let x=0;x<W;x+=72)g.fillRect(x,0,30,H);
  // плинтус
  g.fillStyle='#16152a';g.fillRect(0,1330,W,40);
  // постеры
  g.save();g.translate(820,330);g.rotate(.04);g.fillStyle='#ffd166';g.fillRect(-120,-160,240,320);g.fillStyle='#2b2f3a';g.font='900 54px IDB';g.textAlign='center';g.fillText('GAME',0,-60);g.fillText('JAM',0,0);g.font='700 40px HAND';g.fillText('2026',0,70);g.restore();
  g.save();g.translate(640,250);g.rotate(-.06);g.fillStyle='#8fd3ff';g.fillRect(-70,-90,140,180);g.fillStyle='#2b2f3a';for(let r=0;r<5;r++)for(let k=0;k<4;k++)if(hash(r*4+k)>.4)g.fillRect(-50+k*26,-70+r*30,20,20);g.restore();
  // полка
  g.fillStyle='#3a2c3a';g.fillRect(560,560,440,18);[['#e76f51',580,480,40,80],['#2a9d8f',626,500,30,60],['#e9c46a',662,470,46,90],['#8ab17d',716,495,36,65],['#f4a261',830,505,60,55]].forEach(a=>{g.fillStyle=a[0];g.fillRect(a[1],a[2],a[3],a[4])});
  return c}
function buildKitchen(){const c=mk(W,H),g=c.getContext('2d');
  let gr=g.createLinearGradient(0,0,0,H);gr.addColorStop(0,'#fff1d6');gr.addColorStop(1,'#f6d8ae');g.fillStyle=gr;g.fillRect(0,0,W,H);
  // плитка
  g.strokeStyle='rgba(180,140,100,.25)';g.lineWidth=3;for(let y=700;y<1300;y+=70){g.beginPath();g.moveTo(0,y);g.lineTo(W,y);g.stroke()}for(let y=700;y<1300;y+=70)for(let x=(y/70%2)*35;x<W;x+=70){g.beginPath();g.moveTo(x,y);g.lineTo(x,y+70);g.stroke()}
  // окно с солнцем
  g.fillStyle='#bfe6ff';g.fillRect(140,160,460,480);gr=g.createRadialGradient(470,260,10,470,260,240);gr.addColorStop(0,'#fffbe0');gr.addColorStop(.3,'#fff3b0');gr.addColorStop(1,'rgba(191,230,255,0)');g.fillStyle=gr;g.fillRect(140,160,460,480);
  g.fillStyle='#e4f4ff';[[220,520,90],[300,560,120],[480,540,80]].forEach(([x,y,r])=>{g.beginPath();g.arc(x,y,r*.6,0,7);g.arc(x+r*.5,y+10,r*.5,0,7);g.fill()});
  g.strokeStyle='#fff';g.lineWidth=16;g.strokeRect(140,160,460,480);g.beginPath();g.moveTo(370,160);g.lineTo(370,640);g.stroke();
  g.fillStyle='#e9a6a6';g.fillRect(110,130,40,540);g.fillRect(590,130,40,540);
  // полка с банками
  g.fillStyle='#b98a5e';g.fillRect(700,380,330,16);[['#ff8c42',730,300,60,80],['#9fe870',810,320,50,60],['#8fd3ff',880,290,70,90],['#ffd166',970,330,40,50]].forEach(a=>{g.fillStyle=a[0];rrG(g,a[1],a[2],a[3],a[4],12);g.fill()});
  // растение
  g.fillStyle='#5a9e5a';for(let i=0;i<7;i++){g.save();g.translate(860,640);g.rotate(-1.2+i*.4);g.beginPath();g.ellipse(0,-70,20,70,0,0,7);g.fill();g.restore()}g.fillStyle='#c46a3a';g.fillRect(820,620,80,90);
  return c}
function rrG(g,x,y,w,h,r){g.beginPath();g.moveTo(x+r,y);g.arcTo(x+w,y,x+w,y+h,r);g.arcTo(x+w,y+h,x,y+h,r);g.arcTo(x,y+h,x,y,r);g.arcTo(x,y,x+w,y,r);g.closePath()}
function buildBG(){BG.paper=buildPaper(1500,2600,1);BG.paper2=buildPaper(1300,2200,7);BG.wood=buildWood(1600,2600);BG.room=(()=>{const r=buildRoom(),c=mk(W,H),g=c.getContext('2d');g.filter='blur(2.5px)';g.drawImage(r,0,0);return c})();BG.kitchen=buildKitchen();}

// ---------- общие вещи ----------
function handText(txt,x,y,size,col,prog,t,o={}){X.save();X.font=`700 ${size}px HAND`;X.textAlign=o.align||'left';X.textBaseline='middle';X.fillStyle=col;
  const w=X.measureText(txt).width,x0=o.align==='center'?x-w/2:x;
  if(prog<1){X.beginPath();X.rect(x0-10,y-size,(w+20)*prog,size*2);X.clip()}
  X.translate(jit(1,t,.8,size),jit(2,t,.8,size));X.fillText(txt,x,y);X.restore();return x0+w*prog}
function pencilProp(x,y,ang,s,col='#ffd166'){X.save();X.translate(x,y);X.rotate(ang);X.scale(s,s);
  X.fillStyle='#2b2f3a';X.beginPath();X.moveTo(0,0);X.lineTo(14,-6);X.lineTo(14,6);X.fill();
  X.fillStyle='#f2c7a5';X.beginPath();X.moveTo(8,-4);X.lineTo(40,-14);X.lineTo(40,14);X.lineTo(8,4);X.fill();
  X.fillStyle=col;X.fillRect(40,-14,230,28);X.fillStyle='rgba(0,0,0,.12)';X.fillRect(40,4,230,10);X.fillStyle='#c0c0c0';X.fillRect(270,-14,24,28);X.fillStyle='#f28b9a';rr(294,-14,34,28,8);X.fill();X.restore()}
function kidHand(px,py){ // кулак держит карандаш у кончика, рука уходит вниз-вправо за кадр
  const a=-1.05,gx=px+Math.cos(a)*95,gy=py+Math.sin(a)*95;
  pencilProp(px,py,a,1);
  X.save();limb(gx+40,gy+30,gx+520,gy+760,44,70,'#5a7bd8');X.fillStyle='#4a69c4';X.beginPath();X.arc(gx+60,gy+60,50,0,7);X.fill();X.restore();
  X.save();X.translate(gx,gy);X.rotate(a+Math.PI*.5);X.fillStyle='#f2c7a5';X.strokeStyle='#d9a383';X.lineWidth=3;rr(-34,-30,76,70,30);X.fill();X.stroke();
  for(let k=0;k<3;k++){X.beginPath();X.ellipse(-26+k*22,-30,12,15,0,0,7);X.fill();X.stroke()}X.beginPath();X.ellipse(36,6,13,24,-.5,0,7);X.fill();X.stroke();X.restore()}
function inkBlot(x,y,r,t,seed=3){X.save();X.translate(x,y);X.fillStyle='#1d3fa8';X.beginPath();const n=22;for(let i=0;i<=n;i++){const a=i/n*Math.PI*2,rr2=r*(1+.18*Math.sin(a*3+seed)+.1*Math.sin(a*7+seed*2)+jit(i,t,.02,seed));i?X.lineTo(Math.cos(a)*rr2,Math.sin(a)*rr2*.82):X.moveTo(Math.cos(a)*rr2,Math.sin(a)*rr2*.82)}X.fill();
  X.fillStyle='rgba(255,255,255,.25)';X.beginPath();X.ellipse(-r*.35,-r*.3,r*.22,r*.1,-.4,0,7);X.fill();X.restore()}

// ===================== СЦЕНА A: тетрадь =====================
const PLAT=[[250,1200,140],[520,1060,130],[800,930,140],[560,1420,0]];
function jumpPath(t,a,b,t0,dur,h){const u=ramp(t,t0,t0+dur),x=lerp(a[0],b[0],u),y=lerp(a[1],b[1],u)-Math.sin(u*Math.PI)*h;return [x,y,u]}
function camKeys(t,K){let i=0;while(i<K.length-1&&t>K[i+1][0])i++;const a=K[i],b=K[Math.min(i+1,K.length-1)];const u=b===a?0:ease(ramp(t,a[0],b[0]));return {x:lerp(a[1],b[1],u),y:lerp(a[2],b[2],u),z:lerp(a[3],b[3],u),r:lerp(a[4],b[4],u)}}
function sceneA(t){
  // камера: медленный отъезд и доворот
  const cam=camKeys(t,[[0,380,330,1.3,-.04],[1.9,640,360,1.25,-.03],[2.5,430,1060,1.45,-.01],[4.3,330,1080,1.7,0],[5.9,380,1060,1.45,.01],[6.4,560,1030,1.2,.01],[8.1,600,1150,1.15,0],[9.0,610,1330,1.3,-.01],[10,640,1300,1.38,-.015]]);
  cam.x+=noise1(t*.4,2)*6;cam.y+=noise1(t*.4,3)*6;
  X.save();X.fillStyle='#5a3a22';X.fillRect(0,0,W,H);camApply(cam);
  X.drawImage(BG.wood,-260,-340);
  // тень и сама тетрадь
  X.save();X.shadowColor='rgba(0,0,0,.45)';X.shadowBlur=60;X.shadowOffsetY=20;X.fillStyle='#f7f3e8';X.fillRect(-60,-120,1220,2160);X.restore();
  X.drawImage(BG.paper,0,0,1500,2600,-60,-120,1220,2113);
  // скрепки/спираль слева
  for(let y=-80;y<2040;y+=80){X.fillStyle='#bdbdbd';X.beginPath();X.ellipse(-60,y,26,14,0,0,7);X.fill();X.fillStyle='#5a3a22';X.beginPath();X.arc(-30,y,9,0,7);X.fill()}
  const ink='#262a35';const tip=[0,0];let pen=null;
  // поля: «5 Б класс»
  handText('5 «Б» класс',870,40,58,'#3b4a7a',ramp(t,.15,1.0),t);
  // заголовок
  const titleEnd=handText('КАРАКУЛЯ',120,150,150,ink,eo(ramp(t,.5,2.0)),t);
  if(t>.5&&t<2.0)pen=[titleEnd,180];
  pencil([[120,240],[380,236],[640,244]],{t,col:'#e05050',w:8,prog:eo(ramp(t,5.2,5.8)),seed:9});
  // платформы-клеточки
  const pp=ramp(t,1.9,3.0);
  PLAT.slice(0,3).forEach((p,i)=>{const pr=cl(pp*3-i);if(pr<=0)return;const o={t,col:ink,w:6,prog:pr,seed:50+i,tip:i===Math.min(2,Math.floor(pp*3))?tip:null};
    pencil([[p[0]-p[2]/2,p[1]],[p[0]+p[2]/2,p[1]]],o);for(let k=0;k<p[2];k+=23)if(pr>k/p[2])pencil([[p[0]-p[2]/2+k,p[1]],[p[0]-p[2]/2+k+16,p[1]+20]],{t,col:ink,w:3,seed:k+i,alpha:.7})});
  if(t>1.9&&t<3.0)pen=[tip[0],tip[1]];
  // звёздочка-монетка на 3-й платформе
  const star=(x,y,s,a)=>{if(a<=0)return;X.save();X.globalAlpha=a;const pts=[];for(let k=0;k<=10;k++){const aa=-Math.PI/2+k*Math.PI/5,r=k%2?14:34;pts.push([x+Math.cos(aa)*r*s,y+Math.sin(aa)*r*s])}pencil(pts,{t,col:'#e0a020',w:5,seed:77});X.restore()};
  const got=t>7.45;star(800,860+Math.sin(t*4)*6,1,(t>2.9?1:0)*(got?1-ramp(t,7.45,7.7):1));
  if(got&&t<8.2){burst(800,850,t,7.45,14,['#e0a020','#f4c542'],380,.7,600)}
  // клякса (появляется, когда он падает)
  const blotR=eo(ramp(t,8.75,9.05))*95+ramp(t,9.05,10)*6;
  if(blotR>0)inkBlot(560,1470,blotR,t);
  // брызги
  if(t>8.8&&t<9.6){for(let i=0;i<9;i++){const u=t-8.8,a=-Math.PI*(.15+.7*hash(i)),v=260+hash(i*3)*240;X.fillStyle='#1d3fa8';X.beginPath();X.arc(560+Math.cos(a)*v*u,1450+Math.sin(a)*v*u+700*u*u,8+hash(i*5)*8,0,7);X.fill()}}
  // ---- Каракуля ----
  let dx=250,dy=1200,o={t,draw:eo(ramp(t,2.6,4.1)),alive:ease(ramp(t,4.15,4.45)),blink:0,lx:0,ly:0,mouth:'smile'};
  // моргание
  for(const b of[5.0,6.25,7.2,9.6]){const d=t-b;if(d>=0&&d<.15)o.blink=Math.sin(d/.15*Math.PI)}
  if(t>4.4&&t<5.1){o.lx=.6*ease(ramp(t,4.4,4.7));o.ly=-.3}
  if(t>5.1&&t<6.2){o.arms='wave';o.mouth='grin';o.blush=1}
  // прыжки
  const J=[[6.25,.5,PLAT[0],PLAT[1],170],[6.95,.5,PLAT[1],PLAT[2],170],[7.85,.9,PLAT[2],[640,1440],240]];
  let sq=0,inAir=false;
  J.forEach(([t0,du,a,b,h],i)=>{if(t>=t0){const [x,y,u]=jumpPath(t,a,b,t0,du,h);if(i<2||u<.95){dx=x;dy=y}inAir=inAir||(u>0&&u<1);
    if(u>0&&u<1){o.arms=i===2?'flail':'up';o.mouth=i===2?'o':'grin';o.air=1;sq=-.25;o.lx=b[0]>a[0]?.7:-.7}
    const land=t-(t0+du);if(i<2&&land>0&&land<.25){sq=.35*Math.sin(land/.25*Math.PI);}}
    else if(t>t0-.18&&t<t0){sq=.3}});
  if(t>=7.45&&t<7.85){o.arms='v';o.mouth='grin';o.blush=1}
  if(t>=7.85+.85){ // упал в кляксу: видны только глаза
    dx=560;dy=1470;
  }
  o.sq=sq;
  if(t<8.7)doodle(dx,dy,1.05,o);
  else{ // в кляксе — только глаза и пузыри
    const bl=t-8.75;X.save();X.translate(560,1452);const pop=back(ramp(t,9.1,9.4));
    if(bl>.3){for(const sd of[-1,1]){X.fillStyle='#fffdf6';X.beginPath();X.ellipse(sd*24,-6,17*pop,22*pop*(1-(t>9.6&&t<9.75?Math.sin((t-9.6)/.15*Math.PI):0)),0,0,7);X.fill();X.fillStyle=ink;X.beginPath();X.arc(sd*24+4,-4,8*pop,0,7);X.fill()}}
    for(let i=0;i<3;i++){const u=((t-9.2)*1.4+i*.33)%1;if(t>9.2){X.strokeStyle='rgba(29,63,168,.8)';X.lineWidth=3;X.beginPath();X.arc(-30+i*30,-30-u*80,6+u*6,0,7);X.stroke()}}
    X.restore()}
  // красная «2» от учителя
  const two=ramp(t,9.15,9.75);if(two>0){pencil(circlePts(900,1150,70,74,26,-1.6,1.05),{t,col:'#d33',w:7,prog:eo(ramp(t,9.4,9.85)),seed:91});handText('2',872,1150,130,'#d33',eo(two),t)}
  // рука с карандашом рисует
  const handIn=win(t,0,4.3,.35,.5);
  if(handIn>0){const px=pen?pen[0]:lerp(250,320,ramp(t,2.6,4.1))+Math.sin(t*20)*14*ramp(t,2.6,4.1),py=pen?pen[1]:lerp(1080,1180,ramp(t,2.6,4.1))+Math.cos(t*23)*18*ramp(t,2.6,4.1);
    const off=(1-eo(handIn))*700;X.save();X.translate(off,off*.8);
    kidHand(px,py);
    X.restore()}
  X.restore();
  vignette(.45,560);
  captions(t,1740);
}
// ===== переход: листаем тетрадь =====
function pageFlip(t,bufFrom,u,col){ // u: 0..1 — страница переворачивается вокруг левого края
  X.save();const a=ease(u)*Math.PI;const sx=Math.cos(a);
  X.translate(0,0);
  if(sx>0){X.save();X.transform(sx,-Math.sin(a)*.12,0,1,0,0);X.drawImage(bufFrom,0,0);X.fillStyle=`rgba(0,0,0,${(1-sx)*.5})`;X.fillRect(0,0,W,H);X.restore()}
  else{X.save();X.transform(sx,Math.sin(a)*.12,0,1,0,0);X.fillStyle=col||'#ece6d6';X.fillRect(0,0,W,H);X.restore()}
  X.restore()}
function page2(t,kind){ // промежуточные страницы: 6 и 8 класс
  X.drawImage(BG.paper2,0,0,1300,2200,0,0,W,H*1.02);
  if(kind===1){handText('6 класс — уровень 7',90,160,90,'#3b4a7a',1,t);
    for(let i=0;i<6;i++)pencil([[120+i*150,1300-i*90],[220+i*150,1300-i*90]],{t,col:'#2a7a4a',w:7,seed:i});
    X.fillStyle='rgba(60,160,90,.25)';X.fillRect(80,1500,920,200);doodle(300,1240,.9,{t,arms:'up',mouth:'grin',col:'#2a7a4a'});
    pencil(circlePts(820,700,90,90),{t,col:'#e0a020',w:6})}
  else{handText('8 класс — пиксели!',90,160,90,'#3b4a7a',1,t);
    X.strokeStyle='rgba(40,40,60,.25)';X.lineWidth=2;for(let x=180;x<=900;x+=45){X.beginPath();X.moveTo(x,520);X.lineTo(x,1240);X.stroke()}for(let y=520;y<=1240;y+=45){X.beginPath();X.moveTo(180,y);X.lineTo(900,y);X.stroke()}
    pixDoodle(540,1220,45,{})}}

// ===================== СЦЕНА B/C: комната ночью =====================
const NIGHTS=[13.3,16.5];let PHPOS=[842,1050];
function sceneRoom(t){
  const tl=ramp(t,NIGHTS[0],NIGHTS[1]); // таймлапс
  const fast=t>NIGHTS[0]&&t<NIGHTS[1];
  const sad=ease(ramp(t,20.6,23.4))*(1-ease(ramp(t,24.4,25.4)));
  const sonyaIn=t>24.2;
  // камера
  let cam={x:540,y:960,z:1,r:0};
  // в начале — из экрана ноутбука назад
  const pull=ease(ramp(t,11.55,12.6));
  cam.z=lerp(3.2,1.04,pull);cam.y=lerp(1330,980,pull);
  if(t>20.4){const pi=ease(ramp(t,20.5,23.8))*(1-ease(ramp(t,24.2,24.9)));cam.z=lerp(cam.z,1.32,pi);cam.y=lerp(cam.y,860,pi);cam.x=lerp(540,470,pi)}
  if(t>24.2){const pn=ease(ramp(t,24.3,25.2));cam.x=lerp(cam.x,600,pn);cam.z=lerp(cam.z,1.0,pn)}
  // наезд в телефон Сони
  const dive=ei(ramp(t,31.75,32.6));if(dive>0){cam.x=lerp(cam.x,PHPOS[0],dive);cam.y=lerp(cam.y,PHPOS[1],dive);cam.z=lerp(cam.z,7,dive)}
  if(t>16.85&&t<17.3){const s=shake(t,10*(1-ramp(t,16.85,17.3)),3);cam.x+=s.x;cam.y+=s.y}
  X.save();camApply(cam);
  X.drawImage(BG.room,0,0);
  // окно: ночь/таймлапс (день-ночь мелькают), дождь
  X.save();X.beginPath();X.rect(70,180,420,500);X.clip();
  const cyc=fast?(t*3.1)%1:0,day=fast?Math.max(0,Math.sin(cyc*Math.PI*2)):0;
  let gr=X.createLinearGradient(0,180,0,680);gr.addColorStop(0,`rgb(${lerp(14,120,day)|0},${lerp(18,180,day)|0},${lerp(48,240,day)|0})`);gr.addColorStop(1,`rgb(${lerp(40,250,day)|0},${lerp(34,200,day)|0},${lerp(70,160,day)|0})`);X.fillStyle=gr;X.fillRect(70,180,420,500);
  const mx=fast?70+cyc*420:lerp(150,380,ramp(t,10.9,24)),my=fast?620-Math.sin(cyc*Math.PI)*380:300;
  X.fillStyle=day>.3?'#fff6c0':'#f4f1de';X.shadowColor='#fff';X.shadowBlur=40;X.beginPath();X.arc(mx,my,day>.3?50:42,0,7);X.fill();X.shadowBlur=0;
  if(day<.3){X.fillStyle=`rgba(255,255,255,.8)`;for(let i=0;i<30;i++)X.fillRect(80+hash(i)*400,190+hash(i*3)*300,3,3)}
  // дома за окном
  for(let i=0;i<8;i++){const bx=70+i*55,bh=110+hash(i+3)*200;X.fillStyle='#0b0d1c';X.fillRect(bx,680-bh,52,bh);for(let yy=680-bh+12;yy<670;yy+=24)for(let xx=bx+6;xx<bx+46;xx+=14)if(hash(xx*3.1+yy+(fast?Math.floor(t*6):0))>.6){X.fillStyle='#ffcf7a';X.fillRect(xx,yy,7,10)}}
  // сезоны в таймлапсе: снег
  if(fast&&Math.floor(t*2)%3===1){X.fillStyle='#fff';for(let i=0;i<40;i++){X.beginPath();X.arc(80+hash(i*9)*400,190+((hash(i)*500+t*400)%500),3,0,7);X.fill()}}
  // дождь (грусть)
  const rain=ramp(t,20.4,21)*(1-ramp(t,25,26));if(rain>0){X.strokeStyle=`rgba(170,200,255,${.5*rain})`;X.lineWidth=2;for(let i=0;i<60;i++){const rx=70+hash(i*7)*440,ry=180+((hash(i*3)*520+t*1400)%520);X.beginPath();X.moveTo(rx,ry);X.lineTo(rx-6,ry+30);X.stroke()}}
  X.restore();
  X.strokeStyle='#3a2c3a';X.lineWidth=18;X.strokeRect(70,180,420,500);X.beginPath();X.moveTo(280,180);X.lineTo(280,680);X.stroke();
  // часы на стене
  X.save();X.translate(380,860);X.fillStyle='#f4f1de';X.beginPath();X.arc(0,0,62,0,7);X.fill();X.strokeStyle='#3a2c3a';X.lineWidth=8;X.stroke();
  const hr=fast?t*40:2.75+t*.002,mn=fast?t*480:t*.02;X.strokeStyle='#222';X.lineWidth=7;X.lineCap='round';X.beginPath();X.moveTo(0,0);X.lineTo(Math.sin(hr)*30,-Math.cos(hr)*30);X.stroke();X.lineWidth=4;X.beginPath();X.moveTo(0,0);X.lineTo(Math.sin(mn)*48,-Math.cos(mn)*48);X.stroke();X.restore();
  // календарь: листки улетают
  X.save();X.translate(170,880);X.fillStyle='#fff';X.fillRect(-60,-70,120,140);X.fillStyle='#e76f51';X.fillRect(-60,-70,120,34);X.fillStyle='#2b2f3a';X.font='900 58px IDB';X.textAlign='center';X.fillText(String(fast?1+Math.floor(tl*27)%28:7),0,40);X.restore();
  if(fast){for(let i=0;i<4;i++){const u=((t*2.4)+i*.25)%1;X.save();X.translate(170+u*300,880-u*260+u*u*200);X.rotate(u*6+i);X.globalAlpha=1-u;X.fillStyle='#fff';X.fillRect(-50,-60,100,120);X.restore()}}
  // дверь справа
  const door=Math.max(win(t,16.75,19.9,.12,.4)*.55,ease(ramp(t,24.15,24.8)));
  X.fillStyle='#2b2238';X.fillRect(880,560,200,800);
  if(door>0){X.save();gr=X.createLinearGradient(880,0,1080,0);gr.addColorStop(0,'rgba(255,214,150,.95)');gr.addColorStop(1,'rgba(255,190,120,.7)');X.fillStyle=gr;X.fillRect(880+200*(1-door),560,200*door,800);
    // свет на пол/стену
    X.globalCompositeOperation='screen';X.fillStyle=`rgba(255,200,130,${.25*door})`;X.beginPath();X.moveTo(880,1360);X.lineTo(1080,1360);X.lineTo(700,1920);X.lineTo(300,1920);X.fill();X.restore()}
  X.strokeStyle='#3a2c3a';X.lineWidth=14;X.strokeRect(880,560,220,800);
  // тень мамы на свету двери
  if(t>16.8&&t<19.8){X.save();X.globalAlpha=.55*win(t,16.8,19.8,.2,.3);X.fillStyle='#3a2030';X.beginPath();X.ellipse(1040,760,40,52,0,0,7);X.fill();X.fillRect(1000,800,80,560);X.restore()}
  // ---- Соня в двери ----
  if(sonyaIn)drawSonyaRoom(t);
  // ---- Миша ----
  drawMishaRoom(t,tl,fast,sad);
  X.restore();
  // свет экрана и цвет
  if(sad>0){X.save();X.globalCompositeOperation='saturation';X.fillStyle=`rgba(128,128,128,${sad*.75})`;X.fillRect(0,0,W,H);X.restore();X.fillStyle=`rgba(20,30,60,${sad*.25})`;X.fillRect(0,0,W,H)}
  vignette(.55,500);
  // счётчик ночей в таймлапсе
  if(t>13.1&&t<16.9){const a=win(t,13.1,16.9,.2,.3);X.save();X.globalAlpha=a;X.font='900 66px IDB';X.textAlign='center';X.fillStyle='rgba(10,10,20,.7)';rr(W/2-260,140,520,110,30);X.fill();X.fillStyle='#ffd166';X.fillText('НОЧЬ '+Math.max(1,Math.round(1095*ease(tl))),W/2,218);X.restore()}
  // чат: «некому играть»
  chatBubbles(t);
  // подписи
  offLabel(t,'МАМА',840,520,win(t,16.9,19.9,.15,.3));
  if(t<31.8)captions(t,t>24.2?1720:1700);
  // вспышка на переходе из экрана
  const fl=win(t,11.45,11.85,.08,.32);if(fl>0){X.fillStyle=`rgba(200,230,255,${fl*.85})`;X.fillRect(0,0,W,H)}
  // экран ноутбука крупно в начале
  if(t<11.6)laptopScreenFull(t);
}
function laptopScreenFull(t){const a=1-ramp(t,11.45,11.6);X.save();X.globalAlpha=a;X.fillStyle='#0d1424';X.fillRect(0,0,W,H);
  // пиксельная игра
  const px=18,off=(t*220)%(px*16);
  X.fillStyle='#1b2a4a';for(let i=0;i<14;i++){const x=(i*190-off*0.5)%(W+200)-100;X.fillRect(x,700-hash(i)*200,140,900)}
  X.fillStyle='#8fd3ff';for(let i=-1;i<8;i++){const x=i*px*10-off;X.fillRect(x,1250,px*8,px*2)}
  const jx=440,jy=1250-Math.abs(Math.sin(t*5))*160;pixDoodle(jx,jy,px,{frame:Math.floor(t*8)});
  X.fillStyle='#ffd166';X.font='900 60px IDB';X.textAlign='left';X.fillText('КАРАКУЛЯ  v0.'+(1+Math.floor((t-10)*7)),60,200);
  // сканлайны
  X.fillStyle='rgba(0,0,0,.18)';for(let y=0;y<H;y+=6)X.fillRect(0,y,W,2);
  X.restore()}
function drawMishaRoom(t,tl,fast,sad){
  const st={t,breath:Math.sin(t*2*Math.PI/3.4),glow:'rgba(120,180,255,.22)',light:1,smile:.3,mouth:0,messy:0};
  // голос
  const tk=talk('M',t);st.mouth=tk;
  // моргание
  for(let b=.7;b<60;b+=2.9+hash(b)*1.6){const d=t-b;if(d>=0&&d<.15)st.blink=Math.sin(d/.15*Math.PI)}
  st.lx=noise1(t*.6,3)*.3;st.ly=.35;st.hx=noise1(t*.5,1)*6;st.tilt=noise1(t*.4,2)*.03;
  // печатает: руки за крышкой
  const typ=t<20.4?1:0;const tp=fast?28:11;
  st.hands={L:{x:-150+Math.sin(t*tp)*10*typ,y:470+Math.abs(Math.sin(t*tp*.7))*14*typ,shape:'type',hide:1},R:{x:150+Math.cos(t*tp*1.1)*10*typ,y:470+Math.abs(Math.cos(t*tp*.8))*14*typ,shape:'type',hide:1}};
  if(fast){st.hx+=Math.sin(t*37)*8;st.tilt+=Math.sin(t*23)*.04;st.messy=tl;st.lid=tl*.4;st.smile=.5}
  if(t>=16.5){st.messy=1;st.lid=.35}
  // испуг от мамы
  const jump=win(t,16.85,19.6,.08,.5);if(jump>0){st.eyes=1+.45*jump;st.lid=0;st.brow=.9*jump;st.hy=-34*jump*(t<17.2?1:.4);st.shrug=jump;st.lx=.9*ease(ramp(t,17.0,17.3));st.ly=0;st.hx+=24*jump;st.smile=-.2;if(tk<.06)st.mouth=.25*jump}
  // грусть
  if(sad>0){st.brow=-.2*sad;st.browAng=-.9*sad;st.smile=lerp(st.smile,-.7,sad);st.lid=lerp(st.lid||0,.45,sad);st.ly=lerp(st.ly,.8,sad);st.lx=lerp(st.lx,0,sad);st.shrug=-.6*sad;st.tilt-=.06*sad;st.hy=(st.hy||0)+22*sad}
  // Соня пришла: поворот к двери
  if(t>24.3){const k=ease(ramp(t,24.4,24.9));st.lx=lerp(st.lx,1,k);st.ly=lerp(st.ly,.1,k);st.hx+=30*k;st.tilt+=.08*k;
    if(t>27.9&&t<29.2){st.brow=1;st.browAng=.3;st.tilt+=.08}
    if(t>29.3){st.brow=.6;st.smile=.5}
    if(t>31.2){st.eyes=1.2;st.lx=1;st.ly=.3}}
  person(MISHA,500,1010,1.22,st);
  // ноутбук (крышка сзади) и стол
  X.fillStyle='#3d2b20';X.fillRect(-100,1500,W+200,520);X.fillStyle='#4e3727';X.fillRect(-100,1500,W+200,26);
  // кружки (растут в таймлапсе)
  const mugs=t<NIGHTS[0]?1:Math.min(7,1+Math.floor(ramp(t,NIGHTS[0],NIGHTS[1])*7));
  for(let i=0;i<mugs;i++){const mx=80+i*62+(i>3?560:0),pop=i===mugs-1&&fast?back(((t*7)%1)):1;X.save();X.translate(mx,1500);X.scale(pop,pop);X.fillStyle=['#e76f51','#8ab17d','#e9c46a','#8fd3ff'][i%4];rr(-26,-70,52,70,10);X.fill();X.strokeStyle=X.fillStyle;X.lineWidth=8;X.beginPath();X.arc(28,-36,16,-1.4,1.4);X.stroke();X.restore()}
  // кот спит на столе
  if(t>14.3&&t<20.4){const a=ramp(t,14.3,14.6);X.save();X.globalAlpha=a;X.translate(870,1500);X.fillStyle='#e8a35a';X.beginPath();X.ellipse(0,-34,92,40,0,0,7);X.fill();X.beginPath();X.arc(-78,-56,34,0,7);X.fill();
    X.beginPath();X.moveTo(-104,-80);X.lineTo(-96,-112);X.lineTo(-80,-86);X.moveTo(-70,-88);X.lineTo(-56,-112);X.lineTo(-50,-80);X.fill();X.strokeStyle='#5a3a22';X.lineWidth=3;X.beginPath();X.moveTo(-92,-58);X.quadraticCurveTo(-86,-52,-80,-58);X.moveTo(-72,-58);X.quadraticCurveTo(-66,-52,-60,-58);X.stroke();
    X.font='700 44px HAND';X.fillStyle='#fff';X.fillText('z',-40+Math.sin(t*3)*6,-120-((t*40)%40));X.restore()}
  // крышка ноутбука
  X.save();X.translate(540,1500);X.fillStyle='#9aa3b5';X.beginPath();X.moveTo(-260,0);X.lineTo(-240,-330);X.lineTo(240,-330);X.lineTo(260,0);X.closePath();X.fill();
  X.fillStyle='#b8c0d0';X.beginPath();X.moveTo(-236,-322);X.lineTo(236,-322);X.lineTo(232,-300);X.lineTo(-232,-300);X.fill();
  // наклейка Каракули
  X.fillStyle='#fffdf6';X.beginPath();X.arc(0,-165,74,0,7);X.fill();doodle(0,-98,.5,{t,mouth:'grin',arms:'up'});
  X.restore();
  // свет экрана
  X.save();X.globalCompositeOperation='screen';const g=X.createRadialGradient(540,1180,20,540,1180,520);g.addColorStop(0,`rgba(110,170,255,${sad?.18:.3})`);g.addColorStop(1,'rgba(110,170,255,0)');X.fillStyle=g;X.fillRect(0,600,W,1000);X.restore();
}
function drawSonyaRoom(t){
  const st={t,breath:Math.sin(t*2*Math.PI/2.6),smile:.4,light:-1,glow:'rgba(255,200,130,.25)'};
  const tk=talk('S',t);st.mouth=tk;
  for(let b=24.9;b<33;b+=2.2+hash(b)*1.3){const d=t-b;if(d>=0&&d<.14)st.blink=Math.sin(d/.14*Math.PI)}
  // сонная: трёт глаз
  const sleepy=1-ease(ramp(t,28.8,29.4));st.lid=.45*sleepy;st.lx=-.8;st.ly=.1;
  const rub=win(t,24.5,25.3,.15,.2);
  st.hands={L:{x:-40,y:280,shape:'hold'},R:{x:lerp(110,30,rub),y:lerp(300,-120,rub),shape:'fist'}};
  // восторг: подпрыгивает, показывает телефон
  let ex=0,hop=0;
  if(t>29.2){const k=ease(ramp(t,29.2,29.6));st.eyes=1+.15*k;st.smile=.9;st.brow=.6*k;hop=Math.abs(Math.sin((t-29.2)*9))*30*(1-ramp(t,30.6,31))*k;
    st.hands.R={x:lerp(110,120,k),y:lerp(300,-20,k),shape:'hold',rot:-.4};ex=-120*ease(ramp(t,29.4,30.4))}
  const x=890+ex+(1-ease(ramp(t,24.15,24.7)))*260,y=1170-hop;
  // заяц
  X.save();X.translate(x-90,y+300);X.rotate(-.2);X.fillStyle='#ece6f5';X.beginPath();X.ellipse(0,0,46,60,0,0,7);X.fill();X.beginPath();X.arc(0,-70,38,0,7);X.fill();X.beginPath();X.ellipse(-16,-130,12,40,-.2,0,7);X.ellipse(16,-130,12,40,.2,0,7);X.fill();X.fillStyle='#2b2f3a';X.beginPath();X.arc(-12,-74,5,0,7);X.arc(12,-74,5,0,7);X.fill();X.restore();
  person(SONYA,x,y,.78,st);
  // телефон в руке (экран к нам после 29.4)
  if(t>29.3){const k=ease(ramp(t,29.3,29.8)),ps=.78;const hx=x+120*ps*0+(-st.hands.R.x*0),phx=x+105*ps,phy=y-30*ps;
    PHPOS=[phx,phy-60*k];X.save();X.translate(phx,phy-60*k);X.rotate(-.12);const pw=96,ph=208;X.fillStyle='#111';rr(-pw/2-8,-ph/2-8,pw+16,ph+16,22);X.fill();
    if(SITE.c0)X.drawImage(SITE.c0,-pw/2,-ph/2,pw,ph);X.fillStyle=`rgba(255,255,255,${.15*Math.sin(t*3)+.1})`;X.fillRect(-pw/2,-ph/2,pw,ph);X.restore()}
}
function chatBubbles(t){if(t<20.5||t>24.6)return;const A=win(t,20.5,24.6,.2,.35);X.save();X.globalAlpha=A;
  const items=[[20.6,'Я сделал игру! 🎮 играйте 👇','me'],[21.3,'ок','them'],[21.9,'потом гляну','them'],[22.5,'😴','them']];
  items.forEach(([t0,txt,who],i)=>{const k=back(ramp(t,t0,t0+.3));if(k<=0)return;X.save();const bx=who==='me'?620:110,by=330+i*120;X.translate(bx,by);X.scale(k,k);
    X.font='700 42px IDBo';const w=X.measureText(txt).width+56;X.fillStyle=who==='me'?'#3d8bfd':'rgba(240,240,248,.95)';rr(who==='me'?-w+340:0,-40,w,80,30);X.fill();X.fillStyle=who==='me'?'#fff':'#222';X.textBaseline='middle';X.fillText(txt,(who==='me'?-w+340:0)+28,2);X.restore()});
  const z=back(ramp(t,23.0,23.3));if(z>0){X.save();X.translate(W/2,860);X.rotate(-.08);X.scale(z,z);X.fillStyle='#e63946';rr(-250,-70,500,140,24);X.fill();X.fillStyle='#fff';X.font='900 76px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('ИГРОКОВ: 0',0,4);X.restore()}
  X.restore()}

// ===================== СЦЕНА D: телефон и сайт =====================
const PH={x:540,y:1010,w:600};PH.h=Math.round(PH.w*844/390);
// экраны: [начало, имя, прокрутка 0..1 (сдвиг вниз)], тапы
const SCR=[[32.4,'c0'],[33.45,'c1a'],[34.2,'c1b'],[35.05,'c2'],[35.95,'c3a'],[36.7,'c3b'],[37.4,'c3c'],[38.25,'c3c'],[39.3,'c4'],[40.3,'c5']];
const TAPS=[[33.25,.9,.965],[34.85,.5,.832],[35.75,.3,.336],[38.0,.5,.437],[40.1,.06,.965]];
function sceneD(t){
  // фон: размытая комната
  X.save();X.filter='blur(14px) brightness(.55)';X.drawImage(BG.roomBlur||BG.room,-40,-40,W+80,H+80);X.filter='none';X.restore();
  const g=X.createRadialGradient(540,1000,200,540,1000,1100);g.addColorStop(0,'rgba(80,120,255,.18)');g.addColorStop(1,'rgba(0,0,0,.5)');X.fillStyle=g;X.fillRect(0,0,W,H);
  // Соня выглядывает справа
  const sy=win(t,32.6,43.2,.6,.4);if(sy>0){const st={t,smile:.9,mouth:talk('S',t),lx:-.7,ly:.5,eyes:1.1,brow:.5};if(t>39.3)st.mouth=Math.max(st.mouth,.5*win(t,39.3,41,.1,.3));X.save();X.globalAlpha=.9;person(SONYA,1000+(1-eo(sy))*300,900,.9,st);X.restore()}
  // камера: лёгкий наклон/покачивание, ближе к кнопке при нажатии
  const in1=eo(ramp(t,32.45,33.1));
  X.save();X.translate(PH.x,PH.y);const sc=lerp(1.35,1,in1)*(1+.04*win(t,37.9,38.4,.1,.3));X.scale(sc,sc);X.rotate(lerp(.06,-.015,in1)+noise1(t*.4,5)*.008);X.translate(-PH.x,PH.y*0-PH.y);
  const x0=PH.x-PH.w/2,y0=PH.y-PH.h/2;
  // руки сзади (ладони) — рисуем до телефона
  X.save();X.shadowColor='rgba(0,0,0,.6)';X.shadowBlur=70;X.fillStyle='#0b0b0e';rr(x0-22,y0-22,PH.w+44,PH.h+44,80);X.fill();X.restore();
  X.save();rr(x0,y0,PH.w,PH.h,62);X.clip();X.fillStyle='#000';X.fillRect(x0,y0,PH.w,PH.h);
  // текущий экран + плавный переход
  let ci=0;for(let i=0;i<SCR.length;i++)if(t>=SCR[i][0])ci=i;
  const cur=SITE[SCR[ci][1]],prev=ci>0?SITE[SCR[ci-1][1]]:null,u=ramp(t,SCR[ci][0],SCR[ci][0]+.28);
  const slide=(SCR[ci][1]==='c1a'||SCR[ci][1]==='c5');
  if(prev&&u<1){if(slide){X.drawImage(prev,x0-PH.w*ease(u)*.3,y0,PH.w,PH.h);X.globalAlpha=1;X.drawImage(cur,x0+PH.w*(1-ease(u)),y0,PH.w,PH.h)}else{X.drawImage(prev,x0,y0,PH.w,PH.h);X.globalAlpha=ease(u);X.drawImage(cur,x0,y0+(1-ease(u))*40,PH.w,PH.h);X.globalAlpha=1}}
  else if(cur)X.drawImage(cur,x0,y0,PH.w,PH.h);
  // подсветка карточки Каракули в магазине
  if(t>40.5){const a=win(t,40.5,43.4,.2,.3)*(.6+.4*Math.sin(t*8));X.strokeStyle=`rgba(255,209,102,${a})`;X.lineWidth=8;rr(x0+CARD.x*PH.w-6,y0+CARD.y*PH.h-6,CARD.w*PH.w+12,CARD.h*PH.h+12,22);X.stroke()}
  X.restore();
  // челка-вырез
  X.fillStyle='#0b0b0e';rr(PH.x-70,y0+14,140,34,17);X.fill();
  // тапы: палец + круги
  TAPS.forEach(([tt,fx,fy])=>{const px=x0+fx*PH.w,py=y0+fy*PH.h;const a=win(t,tt-.45,tt+.35,.2,.2);if(a<=0)return;
    const down=win(t,tt-.06,tt+.12,.04,.08);const r=ramp(t,tt,tt+.45);
    if(r>0&&r<1){X.strokeStyle=`rgba(255,255,255,${.8*(1-r)})`;X.lineWidth=6;X.beginPath();X.arc(px,py,20+r*70,0,7);X.stroke()}
    X.save();X.globalAlpha=a;X.translate(px+30-down*6,py+40-down*10);X.rotate(-.5);X.fillStyle='#f2c7a5';rr(-26,0,52,260,26);X.fill();X.fillStyle='#e8b896';rr(-20,8,40,40,16);X.fill();X.fillStyle='rgba(255,255,255,.55)';rr(-16,10,30,32,12);X.fill();X.restore()});
  // руки по бокам держат телефон
  for(const sd of[-1,1]){X.save();X.translate(PH.x+sd*(PH.w/2+6),y0+PH.h*.74);X.scale(sd,1);limb(60,420,10,40,70,58,'#2f6f5e');X.fillStyle='#f2c7a5';rr(-34,-60,74,150,34);X.fill();X.fillStyle='#e0b090';for(let k=0;k<3;k++){rr(-44,-40+k*38,40,30,14);X.fill()}X.restore()}
  // Каракуля: выглядывает сверху, потом прыгает на карточку
  const kk=ramp(t,32.9,33.6);
  if(t<40.7){const peek=eo(kk);X.save();X.beginPath();X.rect(0,0,W,y0+8);X.clip();doodle(x0+PH.w*.78,y0+8+(1-peek)*200+80,.8,{t,arms:'down',lx:-.4+Math.sin(t*1.3)*.5,ly:.8,mouth:t>38.3?'o':'smile',blink:(t%3.3<.15?1:0)});X.restore()}
  else{const [jx,jy,ju]=jumpPath(t,[x0+PH.w*.78,y0+88],[x0+(CARD.x+CARD.w*.5)*PH.w,y0+CARD.y*PH.h+20],40.7,.7,260);
    doodle(jx,jy,.8,{t,air:ju<1?1:0,arms:ju<1?'up':'v',mouth:'grin',blush:1,sq:ju>=1&&t<41.6?.3*Math.sin((t-41.4)*20)*(1-ramp(t,41.4,41.7)):0})}
  X.restore();
  // автопроверка: значки вокруг телефона
  const chk=['без мата','без 18+','без казино','без читов','ссылки живые','не спам'];
  if(t>38.2&&t<40.6){const A=win(t,38.2,40.6,.15,.3);X.save();X.globalAlpha=A;X.font='900 50px IDB';X.textAlign='center';X.fillStyle='rgba(10,10,20,.8)';rr(W/2-300,92,600,96,48);X.fill();X.fillStyle='#9fe870';X.fillText('АВТОПРОВЕРКА…',W/2,158);
    chk.forEach((c,i)=>{const t0=38.45+i*.2,k=back(ramp(t,t0,t0+.25));if(k<=0)return;const sd=i%2?1:-1,yy=520+Math.floor(i/2)*330;X.save();X.translate(W/2+sd*360,yy);X.scale(k,k);X.rotate(sd*.05);
      X.font='800 38px IDBo';const w=X.measureText(c).width+110;X.fillStyle='#fff';rr(-w/2,-42,w,84,42);X.fill();X.fillStyle='#22b35e';X.beginPath();X.arc(-w/2+42,0,26,0,7);X.fill();X.strokeStyle='#fff';X.lineWidth=7;X.lineCap='round';X.beginPath();X.moveTo(-w/2+30,0);X.lineTo(-w/2+40,10);X.lineTo(-w/2+56,-10);X.stroke();X.fillStyle='#111';X.textAlign='left';X.textBaseline='middle';X.fillText(c,-w/2+80,2);X.restore()});
    X.restore()}
  if(t>39.25&&t<40.6){const z=back(ramp(t,39.25,39.6)),A=1-ramp(t,40.3,40.6);X.save();X.globalAlpha=A;X.translate(W/2,250);X.scale(z,z);X.fillStyle='#22b35e';rr(-330,-64,660,128,64);X.fill();X.fillStyle='#fff';X.font='900 58px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('✓ ИГРА В МАГАЗИНЕ',0,4);X.restore()}
  burst(W/2,700,t,39.3,40,undefined,900,1.4,1100);burst(W/2,1200,t,41.4,24,undefined,600,1.1,900);
  // адрес над телефоном
  const ua=win(t,32.5,38.1,.3,.2);if(ua>0){X.save();X.globalAlpha=ua;X.font='800 34px IDBo';X.textAlign='center';X.textBaseline='middle';const u2='🔒 yompix.github.io/studio',uw=X.measureText(u2).width+70;X.fillStyle='rgba(255,255,255,.95)';rr(W/2-uw/2,1810-60,uw,70,35);X.fill();X.fillStyle='#111';X.fillText(u2,W/2,1810-25);X.restore()}
  captions(t,t>38.1&&t<40.6?1700:200);
  vignette(.4,560);
}
let CARD={x:.05,y:.32,w:.44,h:.3}; // положение карточки Каракули на снимке c5 (доли экрана) — уточняется из sitecap

// ===================== СЦЕНА E: утро, кухня =====================
function sceneE(t){
  const cam={x:540+noise1(t*.3,8)*10,y:1000,z:1.04,r:0};
  const jumpT=47.7;
  if(t>jumpT&&t<48.9){const k=win(t,jumpT,48.9,.25,.4);cam.z+=.08*k}
  if(t>48.55&&t<48.85){const s=shake(t,12*(1-ramp(t,48.55,48.85)),7);cam.x+=s.x;cam.y+=s.y}
  X.save();camApply(cam);X.drawImage(BG.kitchen,0,0);
  // лучи солнца
  X.save();X.globalCompositeOperation='screen';for(let i=0;i<5;i++){const a=.06+.03*Math.sin(t*.8+i);X.fillStyle=`rgba(255,240,190,${a})`;X.beginPath();X.moveTo(380+i*30,240);X.lineTo(200+i*160,1900);X.lineTo(320+i*160,1900);X.fill()}X.restore();
  // Миша слева с кружкой
  const mst={t,breath:Math.sin(t*2*Math.PI/3.2),light:-1,smile:.35,lx:.7,ly:.4,mouth:talk('M',t),messy:.6};
  for(let b=43.6;b<52;b+=2.6){const d=t-b;if(d>=0&&d<.15)mst.blink=Math.sin(d/.15*Math.PI)}
  mst.hands={L:{x:-110,y:330,shape:'hold'},R:{x:60,y:300,shape:'hold'}};
  const laugh=win(t,46.0,47.5,.15,.3);if(laugh>0){mst.mouth=Math.max(mst.mouth,(.4+.3*Math.abs(Math.sin(t*14)))*laugh);mst.smile=.9;mst.tilt=-.08*laugh;mst.lid=.4*laugh;mst.hy=-Math.abs(Math.sin(t*14))*8*laugh}
  const wow=win(t,47.9,49.5,.15,.3);if(wow>0){mst.eyes=1+.4*wow;mst.mouth=Math.max(mst.mouth,.6*wow);mst.smile=0;mst.lx=lerp(mst.lx,.2,wow);mst.ly=lerp(mst.ly,.9,wow);mst.brow=wow}
  const five=win(t,49.2,50.8,.3,.3);if(five>0){mst.hands.R={x:lerp(60,235,five),y:lerp(300,190,five),shape:'five',rot:-.6};mst.smile=.9;mst.eyes=1.1;mst.ly=.9;mst.lx=.5}
  const happy=ramp(t,50.0,50.3);if(happy>0){mst.mouth=Math.max(mst.mouth,.55*win(t,50,51.2,.1,.3));mst.smile=1}
  person(MISHA,260,1080,1,mst);
  // кружка в левой руке
  // Соня справа
  const sst={t,breath:Math.sin(t*2*Math.PI/2.5),light:-1,smile:.7,lx:-.1,ly:.9,mouth:talk('S',t),eyes:1};
  for(let b=44.1;b<52;b+=2.1){const d=t-b;if(d>=0&&d<.14)sst.blink=Math.sin(d/.14*Math.PI)}
  const gig=win(t,44.9,47.6,.1,.3);if(gig>0){sst.smile=1;sst.lid=.3*gig;sst.mouth=Math.max(sst.mouth,(.3+.3*Math.abs(Math.sin(t*16)))*gig*.6);sst.hy=-Math.abs(Math.sin(t*16))*10*gig;sst.lx=lerp(-.1,-.9,ramp(t,45.3,45.6))}
  if(wow>0){sst.eyes=1+.35*wow;sst.mouth=Math.max(sst.mouth,.7*wow);sst.smile=.2;sst.lx=-.6;sst.ly=.9;sst.brow=wow}
  if(happy>0){sst.smile=1;sst.mouth=Math.max(sst.mouth,.5*win(t,50,51.2,.1,.3));sst.hy=-Math.abs(Math.sin(t*9))*8*win(t,50,51.5,.1,.4)}
  sst.hands={L:{x:-30,y:230,shape:'hold'},R:{x:150,y:220,shape:'hold'}};
  person(SONYA,780,1130,.82,sst);
  // стол
  X.fillStyle='#f3f0ea';X.fillRect(-60,1470,W+120,520);X.fillStyle='#ded8cc';X.fillRect(-60,1470,W+120,22);
  // клетчатая скатерть
  X.fillStyle='rgba(230,90,90,.22)';for(let x=-60;x<W+60;x+=90)X.fillRect(x,1492,45,500);for(let y=1492;y<1990;y+=90)X.fillRect(-60,y,W+120,45);
  // миска с хлопьями
  X.save();X.translate(880,1500);X.fillStyle='#8fd3ff';X.beginPath();X.ellipse(0,0,110,34,0,0,Math.PI);X.lineTo(-110,0);X.fill();X.fillStyle='#fff';X.beginPath();X.ellipse(0,-6,104,26,0,0,7);X.fill();X.fillStyle='#e9b44c';for(let i=0;i<14;i++){X.beginPath();X.arc(-80+hash(i)*160,-10+hash(i*3)*12,10,0,7);X.fill()}X.restore();
  // кружка Миши на столе
  X.save();X.translate(150,1500);X.fillStyle='#e76f51';rr(-40,-100,80,100,14);X.fill();X.strokeStyle='#e76f51';X.lineWidth=12;X.beginPath();X.arc(44,-52,22,-1.4,1.4);X.stroke();for(let i=0;i<3;i++){X.strokeStyle='rgba(255,255,255,.6)';X.lineWidth=5;X.beginPath();const y=-120-((t*60+i*30)%90);X.moveTo(-16+i*16,y);X.quadraticCurveTo(-6+i*16,y-20,-16+i*16,y-40);X.stroke()}X.restore();
  // телефон Сони (экраном к нам, горизонтально) — в её руках
  const phx=780,phy=1330,pw=380,phh=200;
  X.save();X.translate(phx,phy);X.rotate(-.06+Math.sin(t*2)*.01);X.fillStyle='#111';rr(-pw/2-14,-phh/2-14,pw+28,phh+28,30);X.fill();
  X.save();rr(-pw/2,-phh/2,pw,phh,18);X.clip();miniGame(t,-pw/2,-phh/2,pw,phh,jumpT);X.restore();
  if(t>jumpT-.3&&t<jumpT+.4){const f=win(t,jumpT-.3,jumpT+.4,.25,.2);X.fillStyle=`rgba(255,255,255,${f*.8})`;rr(-pw/2,-phh/2,pw,phh,18);X.fill()}
  X.restore();
  // руки Сони поверх телефона
  {for(const sd of[-1,1]){X.save();X.translate(phx+sd*(pw/2+8),phy+20);X.scale(sd,1);X.fillStyle='#f6cfb3';rr(-24,-40,52,100,24);X.fill();X.restore()}}
  // Каракуля выпрыгивает
  if(t>=jumpT){const u=ramp(t,jumpT,jumpT+.85);const x=lerp(phx-60,520,u),y=lerp(phy-40,1560,u)-Math.sin(u*Math.PI)*520,s=lerp(.35,1.25,eo(u));
    const land=t-(jumpT+.85);let sq=u<1?-.3:(land<.3?.45*Math.sin(land/.3*Math.PI):0);
    const o={t,air:u<1?1:0,arms:u<1?'up':'down',mouth:u<1?'grin':'smile',rot:u<1?u*Math.PI*2:0,sq,lx:0,ly:0,blink:0};
    if(land>0){o.lx=Math.sin(land*3)*.9;o.ly=-.2}
    if(t>49.2){o.arms='five';o.lx=-.8;o.ly=-.6;o.mouth='grin'}
    if(t>50.0){o.arms='v';o.blush=1}
    // след
    if(u<1){for(let k=1;k<6;k++){const uu=Math.max(0,u-k*.05);X.save();X.globalAlpha=.12;doodle(lerp(phx-60,520,uu),lerp(phy-40,1560,uu)-Math.sin(uu*Math.PI)*520,lerp(.35,1.25,eo(uu)),{t,air:1,arms:'up',rot:uu*Math.PI*2});X.restore()}}
    doodle(x,y,s,o);
    if(land>0&&land<.5){X.fillStyle=`rgba(200,190,170,${.6*(1-land/.5)})`;for(let k=0;k<6;k++){X.beginPath();X.arc(520+(k-2.5)*40*(1+land*2),1550-land*40,14+land*30,0,7);X.fill()}}
  }
  // «дай пять»
  burst(520,1250,t,49.95,30,['#ffd166','#fff','#8fd3ff'],520,.9,300);
  const sp=win(t,49.9,50.35,.05,.3);if(sp>0){X.save();X.translate(520,1250);X.globalAlpha=sp;X.font='900 96px IDB';X.textAlign='center';X.lineJoin='round';X.strokeStyle='#262a35';X.lineWidth=16;X.strokeText('ХЛОП!',0,-170-sp*20);X.fillStyle='#ffd166';X.fillText('ХЛОП!',0,-170-sp*20);X.restore()}
  X.restore();
  vignette(.3,620);
  captions(t,250);
}
function miniGame(t,x,y,w,h,jumpT){X.fillStyle='#0d1424';X.fillRect(x,y,w,h);
  X.fillStyle='#1b2a4a';for(let i=0;i<8;i++){const xx=x+((i*90-t*40)%(w+90)+w+90)%(w+90)-45;X.fillRect(xx,y+60-hash(i)*30,60,h)}
  X.fillStyle='#8fd3ff';X.fillRect(x,y+h-30,w*.45,30);X.fillRect(x+w*.7,y+h-30,w*.3,30);
  X.fillStyle='#1d3fa8';X.beginPath();X.ellipse(x+w*.58,y+h-14,40,16,0,0,7);X.fill();
  // Каракуля бежит и падает в кляксу (44.2→44.9), потом снова
  const loop=(t-43.4)%3.2,px=6;let dx,dy;
  if(loop<1.4){dx=x+30+loop*110;dy=y+h-30}else if(loop<1.9){const u=(loop-1.4)/.5;dx=x+30+154+u*40;dy=y+h-30-Math.sin(u*Math.PI)*30+u*40}else{dx=-999}
  if(t<jumpT-.2&&dx>-999)pixDoodle(dx,dy,px,{frame:Math.floor(t*10)});
  if(loop>1.9&&t<jumpT-.2){X.fillStyle='#fff';X.fillRect(x+w*.58-12,y+h-30,8,10);X.fillRect(x+w*.58+4,y+h-30,8,10)}
  X.fillStyle='#ffd166';X.font='900 22px IDB';X.textAlign='left';X.fillText('КАРАКУЛЯ',x+12,y+30)}

// ===================== СЦЕНА F: финал =====================
function sceneF(t){
  const lt=t-51.2;
  const cam={x:540+Math.sin(lt*.5)*10,y:960+Math.cos(lt*.4)*8,z:1+lt*.004,r:Math.sin(lt*.3)*.006};
  X.save();camApply(cam);X.drawImage(BG.paper,0,0,1500,2600,-150,-200,1380,2392);
  const ink='#262a35';
  // YOMP
  const y1=back(ramp(t,51.35,51.8));X.save();X.translate(540,330);X.scale(y1,y1);X.fillStyle=ink;X.font='900 230px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('YOMP',0,0);X.restore();
  pencil([[250,450],[560,440],[840,455]],{t,col:'#e05050',w:9,prog:eo(ramp(t,51.7,52.2)),seed:3});
  handText('магазин игр от Yompix',540,540,84,'#3b4a7a',eo(ramp(t,51.9,52.6)),t,{align:'center'});
  handText('Сделал игру? Выложи её сюда:',540,720,76,ink,eo(ramp(t,52.6,53.6)),t,{align:'center'});
  // кнопка-адрес
  const b=back(ramp(t,53.3,53.7));X.save();X.translate(540,900);X.scale(b,b);X.rotate(-.015);X.fillStyle='#111';rr(-430,-100,860,200,40);X.fill();X.fillStyle='#fff';X.font='800 52px IDBo';X.textAlign='center';X.textBaseline='middle';X.fillText('yompix.github.io/studio',0,-28);X.fillStyle='#ffd166';X.font='900 58px IDB';X.fillText('→ «АВТОРАМ»',0,44);X.restore();
  // плюсы
  [['Бесплатно',53.9],['Автопроверка за секунды',54.15],['Своя страница игры',54.4]].forEach(([s,t0],i)=>{const k=back(ramp(t,t0,t0+.3));if(k<=0)return;X.save();X.translate(540,1110+i*104);X.scale(k,k);X.font='800 46px IDBo';const w=X.measureText(s).width+110;X.fillStyle='#fff';X.shadowColor='rgba(0,0,0,.15)';X.shadowBlur=12;rr(-w/2,-42,w,84,42);X.fill();X.shadowBlur=0;
    X.fillStyle='#22b35e';X.beginPath();X.arc(-w/2+42,0,24,0,7);X.fill();X.strokeStyle='#fff';X.lineWidth=7;X.lineCap='round';X.beginPath();X.moveTo(-w/2+31,0);X.lineTo(-w/2+40,9);X.lineTo(-w/2+54,-9);X.stroke();X.fillStyle='#111';X.textAlign='left';X.textBaseline='middle';X.fillText(s,-w/2+80,2);X.restore()});
  // Telegram
  const tg=back(ramp(t,55.0,55.4));X.save();X.translate(540,1490);X.scale(tg,tg);X.fillStyle='#2aabee';rr(-400,-72,800,144,72);X.fill();X.fillStyle='#fff';X.beginPath();X.arc(-330,0,46,0,7);X.fill();X.fillStyle='#2aabee';X.beginPath();X.moveTo(-356,-4);X.lineTo(-300,-26);X.lineTo(-314,24);X.lineTo(-326,8);X.closePath();X.fill();
  X.fillStyle='#fff';X.font='900 50px IDB';X.textAlign='left';X.textBaseline='middle';X.fillText('@yompixgames',-260,-16);X.font='600 32px ISB';X.fillText('как выложить — пост в канале',-260,30);X.restore();
  handText('👇 ссылка в описании',540,1660,70,'#e05050',eo(ramp(t,55.6,56.3)),t,{align:'center'});
  // Каракуля идёт по линии и садится у кнопки
  const wk=ramp(t,52.0,53.4);const dx=lerp(-120,880,ease(wk)),dy=1000+Math.abs(Math.sin(wk*18))*-14;
  pencil([[60,1010],[1020,1010]],{t,col:ink,w:5,prog:ramp(t,51.6,52.2),seed:61,alpha:.5});
  const o={t,run:wk<1?t*14:undefined,arms:wk<1?'down':(t>56.5?'wave':'v'),mouth:'grin',blush:1,lx:wk<1?.8:-.3,ly:wk<1?0:.2};
  for(const bb of[54.2,56.0,58.3]){const d=t-bb;if(d>=0&&d<.15)o.blink=Math.sin(d/.15*Math.PI)}
  doodle(dx,dy-110,.62,o);
  X.font='600 28px ISB';X.fillStyle='rgba(40,40,50,.55)';X.textAlign='center';X.fillText('Каракуля и все герои ролика — выдуманы',540,1790);
  X.restore();
  vignette(.25,640);
  // затемнение в самом конце
  const out=ramp(t,59.4,60);if(out>0){X.fillStyle=`rgba(0,0,0,${out})`;X.fillRect(0,0,W,H)}
}

// ===================== монтаж =====================
function render(t){
  X.setTransform(1,0,0,1,0,0);X.globalAlpha=1;X.filter='none';X.globalCompositeOperation='source-over';
  if(t<10.0){sceneA(t);}
  else if(t<10.9){ // листаем: A → 6 класс → 8 класс → экран
    const u=(t-10.0)/.9;
    const a=inBuf('A',()=>sceneA(10.0)),p1=inBuf('P1',()=>page2(t,1)),p2=inBuf('P2',()=>page2(t,2));
    if(u<.33){X.drawImage(p1,0,0);pageFlip(t,a,u/.33)}else if(u<.66){X.drawImage(p2,0,0);pageFlip(t,p1,(u-.33)/.33)}else{laptopScreenFull(t);pageFlip(t,p2,(u-.66)/.34)}
    X.fillStyle=`rgba(0,0,0,${.15*Math.sin(u*Math.PI*3)**2})`;X.fillRect(0,0,W,H);
  }
  else if(t<32.6){sceneRoom(t)}
  else if(t<43.0){sceneD(t);const f=1-ramp(t,32.6,32.85);if(f>0){X.fillStyle=`rgba(255,255,255,${f*.6})`;X.fillRect(0,0,W,H)}}
  else if(t<51.2){ // вжух-переход
    if(t<43.35){const u=ramp(t,43.0,43.35);const a=inBuf('D',()=>sceneD(43.0)),b=inBuf('E',()=>sceneE(t));
      for(let k=0;k<6;k++){X.globalAlpha=1/(k+1);X.drawImage(a,-u*W*1.2-k*40,0);X.drawImage(b,W-u*W-k*40+ (1-u)*W*.2,0)}X.globalAlpha=1}
    else sceneE(t);
  }
  else{if(t<51.6){const u=ramp(t,51.2,51.6);const a=inBuf('E2',()=>sceneE(51.2));sceneF(t);X.save();X.globalAlpha=1-u;X.drawImage(a,0,0);X.restore()}else sceneF(t)}
  grain(t,.22);
}
