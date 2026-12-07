// ===== YOMP 18+ «Не моя игра»: сцены и монтаж (60 с) =====
let END=60;
function warp(t){const Wp=D&&D.WARP;if(!Wp)return t;for(let i=1;i<Wp.length;i++)if(t<=Wp[i][0]){const[a,b]=Wp[i-1],[c,d]=Wp[i];return b+(d-b)*(t-a)/(c-a)}return 60}
const NEON={pink:'#ff2e88',cyan:'#21e6ff',red:'#ff3b3b',amber:'#ffb23f',violet:'#7b5cff'};
let SITE={},SITEPOS={};
const SITE_N=['d0','d1','d2a','d2b','d3','d4','d5','d6','d7'];
function loadAll(){
  const ps=SITE_N.map(n=>new Promise(r=>{const i=new Image();i.onload=()=>{SITE[n]=i;r()};i.onerror=()=>r();i.src='site/'+n+'.jpg'}));
  return Promise.all([...ps,document.fonts.load('900 80px IDB'),document.fonts.load('700 40px IDBo'),document.fonts.load('600 40px ISB')]).then(()=>document.fonts.ready);
}
// ---------- подписи «нуар»: белые, ключевое слово красным ----------
function captionsNoir(t,y){if(!D)return;
  const ch=D.chunks.find(c=>t>=c.a-.08&&t<=c.b+.3);if(!ch)return;
  const a=win(t,ch.a-.08,ch.b+.3,.1,.15);X.save();X.globalAlpha=a;
  X.font='900 64px IDB';X.textBaseline='middle';
  const fix=s=>s.replace(/Йомпикс/g,'Yompix').replace(/Йомп/g,'YOMP').replace(/восемнадцать плюс/gi,'18+');
  let ws=ch.w.map(w=>({...w,w:fix(w.w)}));
  // «восемнадцать» + «плюс» → одно «18+»
  for(let i=0;i<ws.length-1;i++)if(/^восемнадцать$/i.test(ws[i].w)&&/^плюс/i.test(ws[i+1].w)){ws[i]={...ws[i],w:'18+'+ws[i+1].w.slice(4),b:ws[i+1].b};ws.splice(i+1,1)}
  const sp=24,wid=ws.map(w=>X.measureText(w.w.toUpperCase()).width),max=900;
  let L=[[]],lw=[0];ws.forEach((w,i)=>{const k=L.length-1;if(lw[k]+wid[i]>max&&L[k].length){L.push([]);lw.push(0)}L[L.length-1].push(i);lw[L.length-1]+=wid[i]+sp});
  const col={N:'#ffffff',F:'#ff4d6d',M:'#ff4d6d'}[ch.who]||'#fff';
  const key=/^(18\+|YOMP|ОТКЛОНЕНО|ЖЕСТОКО|МАТ|БЕСПЛАТНО|ВЗРОСЛЫХ|МОЯ|ВЗРОСЛОМУ|АВТОПРОВЕРКА|ОТПРАВИТЬ|«ОТПРАВИТЬ»|«АВТОРАМ»|YOMPIX)/;
  L.forEach((ln,li)=>{let x=W/2-(lw[li]-sp)/2;const yy=y+(li-(L.length-1)/2)*80;
    ln.forEach(i=>{const w=ws[i],on=t>=w.a-.04,s=w.w.toUpperCase(),k=key.test(s.replace(/[.,!?:—]/g,''));
      X.save();X.translate(x,yy);X.lineJoin='round';X.lineWidth=12;X.strokeStyle='rgba(0,0,0,.9)';X.strokeText(s,0,0);
      X.fillStyle=!on?'rgba(255,255,255,.35)':(k?NEON.red:col);X.fillText(s,0,0);X.restore();x+=wid[i]+sp})});
  X.restore()}
function letterbox(a){if(a<=0)return;X.fillStyle='#000';X.fillRect(0,0,W,130*a);X.fillRect(0,H-130*a,W,130*a)}
function chroma(cv,amt){if(amt<=0)return;X.save();X.globalCompositeOperation='screen';X.globalAlpha=.55;
  X.filter='none';X.drawImage(cv,-amt,0);X.globalAlpha=.35;X.drawImage(cv,amt,0);X.restore()}
function scan(a){X.save();X.globalAlpha=a;X.fillStyle='#000';for(let y=0;y<H;y+=6)X.fillRect(0,y,W,2);X.restore()}
function glitch(cv,t,amt){if(amt<=0)return;for(let i=0;i<7;i++){const h=hash(i*3.1+Math.floor(t*20)*7.7);if(h>amt)continue;
  const y=hash(i*9.2+Math.floor(t*20))*H,hh=20+hash(i+Math.floor(t*20)*1.3)*90,dx=(hash(i*5+Math.floor(t*20))-.5)*120*amt;X.drawImage(cv,0,y,W,hh,dx,y,W,hh)}}
// ---------- «Ночной город»: игра героя (рисуется в прямоугольник) ----------
function gameCity(t,x,y,w,h,o={}){
  X.save();X.beginPath();X.rect(x,y,w,h);X.clip();X.translate(x,y);
  const cen=o.censor||0,hor=h*.43,vx=w/2+Math.sin(t*.6)*w*.06,spd=o.speed??1;
  // небо
  let g=X.createLinearGradient(0,0,0,hor);g.addColorStop(0,'#07051a');g.addColorStop(1,'#2a0d3a');X.fillStyle=g;X.fillRect(0,0,w,hor+2);
  // дальние дома
  for(let i=0;i<26;i++){const bw=w*(.04+hash(i)*.06),bx=((i*w*.07-t*8*spd)%(w*1.3)+w*1.3)%(w*1.3)-w*.15,bh=h*(.08+hash(i*3)*.2);
    X.fillStyle='#120a24';X.fillRect(bx,hor-bh,bw,bh);
    for(let k=0;k<10;k++){if(hash(i*17+k)>.45)continue;X.fillStyle=hash(i+k*5)>.5?'rgba(255,178,63,.7)':'rgba(33,230,255,.55)';X.fillRect(bx+bw*hash(k*2+i),hor-bh+bh*hash(k*7+i*2),Math.max(1.5,w*.004),Math.max(1.5,w*.004))}}
  // дорога
  g=X.createLinearGradient(0,hor,0,h);g.addColorStop(0,'#0c0b14');g.addColorStop(1,'#1d1b26');X.fillStyle=g;
  const rw=Math.max(w,h*.9);X.beginPath();X.moveTo(vx-w*.02,hor);X.lineTo(vx+w*.02,hor);X.lineTo(vx+rw*.75,h);X.lineTo(vx-rw*.75,h);X.fill();
  // отражения неона на мокром асфальте
  for(let i=0;i<6;i++){const xx=vx+(i-2.5)*w*.12*(1+i*.1);X.fillStyle=i%2?'rgba(255,46,136,.10)':'rgba(33,230,255,.08)';X.fillRect(xx,hor+5,w*.02,h-hor)}
  // разметка
  for(let k=0;k<14;k++){let z=((k-t*6*spd)%14+14)%14+.6,z2=z+.45;const p=(zz)=>hor+(h-hor)*(1.2/zz);const y1=p(z2),y2=p(z);if(y1>h)continue;
    const s1=(y1-hor)/(h-hor),s2=(y2-hor)/(h-hor);X.fillStyle='rgba(255,220,150,.75)';X.beginPath();X.moveTo(vx-w*.006*s1*8,y1);X.lineTo(vx+w*.006*s1*8,y1);X.lineTo(vx+w*.006*s2*8,y2);X.lineTo(vx-w*.006*s2*8,y2);X.fill()}
  // дома по бокам (в перспективе), неоновые вывески
  for(let k=0;k<12;k++){const z=((k-t*3.2*spd)%12+12)%12+.7,s=1.2/z,yb=hor+(h-hor)*s;if(yb>h*1.6)continue;
    for(const sd of[-1,1]){const xx=vx+sd*w*.5*s*1.6,bh=h*(.9+hash(k*7+sd)*1.4)*s,bw=w*.9*s;
      X.fillStyle=`rgba(${14+k},${10+k},${30+k*2},1)`;X.fillRect(sd<0?xx-bw:xx,yb-bh,bw,bh);
      if(hash(k*3+sd*11)>.35){const c=[NEON.pink,NEON.cyan,NEON.amber,NEON.violet][Math.floor(hash(k*5+sd)*4)];const sx=sd<0?xx-bw*.35:xx+bw*.1,sy=yb-bh*.7,sw=bw*.25,sh=bh*.12;
        X.save();X.shadowColor=c;X.shadowBlur=30*s+6;X.fillStyle=c;X.globalAlpha=.75+.25*Math.sin(t*9+k);X.fillRect(sx,sy,sw,sh);X.restore()}}}
  // полиция: всполохи красный/синий
  const pol=o.police??1;if(pol>0){const ph=Math.floor(t*6)%2;g=X.createRadialGradient(ph?0:w,h,0,ph?0:w,h,w*.9);g.addColorStop(0,ph?'rgba(255,40,60,.45)':'rgba(40,90,255,.45)');g.addColorStop(1,'rgba(0,0,0,0)');X.fillStyle=g;X.globalAlpha=pol;X.fillRect(0,0,w,h);X.globalAlpha=1}
  // машина игрока (вид сзади)
  const cs=Math.min(w,h*.75),cx=w/2+Math.sin(t*1.7)*w*.05,cy=h-(o.pad||0)-cs*.2,cw=cs*.42,chh=cs*.13,tilt=Math.sin(t*1.7+1)*.04;
  X.save();X.translate(cx,cy);X.rotate(tilt);
  X.fillStyle='rgba(0,0,0,.55)';X.beginPath();X.ellipse(0,chh*.55,cw*.62,chh*.18,0,0,7);X.fill();
  X.fillStyle='#16141c';X.beginPath();X.moveTo(-cw*.5,chh*.4);X.lineTo(-cw*.47,-chh*.15);X.lineTo(-cw*.3,-chh*.62);X.lineTo(cw*.3,-chh*.62);X.lineTo(cw*.47,-chh*.15);X.lineTo(cw*.5,chh*.4);X.closePath();X.fill();
  X.fillStyle='#0a0a10';X.fillRect(-cw*.26,-chh*.55,cw*.52,chh*.3);
  X.save();X.shadowColor=NEON.red;X.shadowBlur=26;X.fillStyle='#ff2a3a';X.fillRect(-cw*.46,-chh*.1,cw*.24,chh*.1);X.fillRect(cw*.22,-chh*.1,cw*.24,chh*.1);X.restore();
  X.fillStyle='#2a2833';X.fillRect(-cw*.48,chh*.35,cw*.18,chh*.22);X.fillRect(cw*.3,chh*.35,cw*.18,chh*.22);
  if(hash(Math.floor(t*30))>.5){X.fillStyle='rgba(255,150,60,.7)';X.beginPath();X.arc(-cw*.18,chh*.42,chh*.07,0,7);X.fill()}
  X.restore();
  // дождь
  X.strokeStyle='rgba(180,200,255,.25)';X.lineWidth=Math.max(1,w*.0015);X.beginPath();
  for(let i=0;i<70;i++){const rx=hash(i)*w,ry=((hash(i*3)*h+t*h*1.6)%h);X.moveTo(rx,ry);X.lineTo(rx-w*.006,ry+h*.04)}X.stroke();
  // интерфейс
  if(o.hud!==false){const u=Math.min(w,h)/1000,pd=(o.pad||0);
    X.font=`900 ${44*u}px IDB`;X.textAlign='right';X.textBaseline='top';
    for(let i=0;i<5;i++){X.fillStyle=i<3?(Math.floor(t*4)%2?'#fff':'#ffcf4a'):'rgba(255,255,255,.25)';X.fillText('★',w-30*u-(4-i)*46*u,30*u+pd)}
    X.font=`900 ${70*u}px IDB`;X.fillStyle='#fff';X.textAlign='right';X.textBaseline='bottom';X.fillText(Math.round(170+Math.sin(t*1.3)*14),w-40*u,h-30*u-pd);
    X.font=`700 ${26*u}px IDBo`;X.fillStyle='rgba(255,255,255,.7)';X.fillText('КМ/Ч',w-40*u,h-100*u-pd);
    X.save();X.translate(110*u,h-110*u-pd);X.beginPath();X.arc(0,0,80*u,0,7);X.fillStyle='rgba(0,0,0,.55)';X.fill();X.strokeStyle='rgba(255,255,255,.5)';X.lineWidth=3*u;X.stroke();X.clip();
    X.strokeStyle='rgba(33,230,255,.6)';X.lineWidth=8*u;X.beginPath();X.moveTo(-90*u,40*u);X.lineTo(0,0);X.lineTo(30*u,-90*u);X.stroke();X.fillStyle='#ff3b3b';X.beginPath();X.arc(0,0,8*u,0,7);X.fill();
    X.fillStyle=Math.floor(t*6)%2?'#ff2a3a':'#3a6bff';X.beginPath();X.arc(-30*u,30*u,7*u,0,7);X.fill();X.restore()}
  // цензура: мозаика и чёрные полосы
  if(cen>0){X.globalAlpha=cen;const px=Math.max(8,w*.05);for(let yy=0;yy<h;yy+=px)for(let xx=0;xx<w;xx+=px){const v=hash(xx*.37+yy*.11);X.fillStyle=`rgb(${30+v*40},${20+v*30},${50+v*40})`;X.fillRect(xx,yy,px+1,px+1)}
    X.globalAlpha=1}
  X.restore()}
// ---------- силуэт разработчика со спины, контровой свет от монитора ----------
function devBack(x,y,s,t,o={}){X.save();X.translate(x,y);X.scale(s,s);
  const br=Math.sin(t*2*Math.PI/3.6)*4,rim=o.rim||NEON.cyan,nod=o.nod||0;
  // плечи и худи
  X.fillStyle='#0b0b12';X.beginPath();X.moveTo(-330,420);X.bezierCurveTo(-320,120,-220,40+br,-120,20+br);X.lineTo(120,20+br);X.bezierCurveTo(220,40+br,320,120,330,420);X.closePath();X.fill();
  X.save();X.globalCompositeOperation='lighter';X.strokeStyle=rim;X.globalAlpha=.55;X.lineWidth=6;X.beginPath();X.moveTo(-322,300);X.bezierCurveTo(-310,120,-220,48+br,-120,28+br);X.moveTo(322,300);X.bezierCurveTo(310,120,220,48+br,120,28+br);X.stroke();X.restore();
  // капюшон, сложенный на плечах
  X.fillStyle='#14141d';X.beginPath();X.ellipse(0,40+br,170,60,0,0,7);X.fill();
  // голова
  X.save();X.translate(0,-120+br+nod*30);X.rotate(o.tilt||0);
  X.fillStyle='#0d0c12';X.beginPath();X.ellipse(0,0,108,128,0,0,7);X.fill();
  X.fillStyle='#08080c';X.beginPath();X.ellipse(-112,10,18,32,0,0,7);X.ellipse(112,10,18,32,0,0,7);X.fill();
  // волосы: неровный край
  X.fillStyle='#050507';X.beginPath();for(let i=0;i<=24;i++){const a=Math.PI*(1+i/24),r=118+(i%2?14:0);X.lineTo(Math.cos(a)*r*1.02,Math.sin(a)*r*1.05-14)}X.lineTo(110,30);X.lineTo(-110,30);X.fill();
  X.save();X.globalCompositeOperation='lighter';X.strokeStyle=rim;X.globalAlpha=.5;X.lineWidth=5;X.beginPath();X.ellipse(0,0,110,130,0,Math.PI*1.05,Math.PI*1.95);X.stroke();X.restore();
  X.restore();
  // наушники на шее
  X.strokeStyle='#1d1d28';X.lineWidth=18;X.beginPath();X.arc(0,30+br,120,Math.PI*.15,Math.PI*.85);X.stroke();
  X.restore()}
// ---------- телефон с настоящим сайтом ----------
const PH={x:540,y:960,w:640,h:640*844/390};
function phone(scr,t,o={}){const {x,y,w,h}=PH;X.save();X.translate(x+(o.dx||0),y+(o.dy||0));X.rotate(o.rot||0);X.scale(o.s||1,o.s||1);
  X.save();X.shadowColor='rgba(255,46,136,.35)';X.shadowBlur=90;X.fillStyle='#050507';rr(-w/2-22,-h/2-22,w+44,h+44,70);X.fill();X.restore();
  X.strokeStyle='#2a2a33';X.lineWidth=4;rr(-w/2-22,-h/2-22,w+44,h+44,70);X.stroke();
  X.save();rr(-w/2,-h/2,w,h,50);X.clip();X.fillStyle='#000';X.fillRect(-w/2,-h/2,w,h);
  if(scr&&SITE[scr])X.drawImage(SITE[scr],-w/2,-h/2+(o.scroll||0)*h,w,w*SITE[scr].height/SITE[scr].width);
  if(o.next&&SITE[o.next]&&o.mix>0){X.globalAlpha=o.mix;X.drawImage(SITE[o.next],-w/2,-h/2,w,w*SITE[o.next].height/SITE[o.next].width);X.globalAlpha=1}
  X.restore();
  X.fillStyle='#050507';rr(-70,-h/2+14,140,34,17);X.fill();
  X.restore()}
function tapAt(t,t0,fx,fy){const u=t-t0;if(u<-.45||u>.5)return;const {x,y,w,h}=PH,px=x-w/2+fx*w,py=y-h/2+fy*h;
  const press=u<0?1-ramp(u,-.45,0)*.0:1;const k=u<0?eo(ramp(u,-.45,-.05)):1-ramp(u,.15,.5);
  // палец (силуэт в контровом свете экрана)
  X.save();X.globalAlpha=k;X.translate(px+40,py+60+(u<0?(1-k)*160:0));X.rotate(-.35);
  const g=X.createLinearGradient(0,0,0,420);g.addColorStop(0,'#6b5560');g.addColorStop(1,'#1a1418');X.fillStyle=g;rr(-34,-10,68,430,34);X.fill();
  X.fillStyle='rgba(255,220,230,.18)';rr(-22,0,44,40,18);X.fill();X.restore();
  if(u>=0&&u<.45){const r=20+u*220;X.strokeStyle=`rgba(255,255,255,${.8*(1-u/.45)})`;X.lineWidth=6;X.beginPath();X.arc(px,py,r,0,7);X.stroke()}}
// ---------- сцены ----------
// S1 0–3.9: ночь, разработчик со спины, на мониторе «Ночной город»
function sceneDev(t,o={}){
  const push=ease(ramp(t,0,3.9));X.fillStyle='#030306';X.fillRect(0,0,W,H);
  X.save();const z=lerp(1.0,1.18,push)+(o.zoomTo?ei(ramp(t,o.zoomTo[0],o.zoomTo[1]))*3.2:0);X.translate(W/2,H*.42);X.scale(z,z);X.translate(-W/2,-H*.42);
  // окно с дождём слева
  X.fillStyle='#0a0d1c';X.fillRect(-40,180,300,620);for(let i=0;i<40;i++){X.fillStyle=`rgba(${hash(i)>.5?'255,46,136':'33,230,255'},${.15+hash(i*3)*.2})`;X.beginPath();X.arc(-40+hash(i*7)*300,180+hash(i*11)*620,4+hash(i*2)*16,0,7);X.fill()}
  X.strokeStyle='#15151e';X.lineWidth=14;X.strokeRect(-40,180,300,620);X.beginPath();X.moveTo(110,180);X.lineTo(110,800);X.stroke();
  for(let i=0;i<30;i++){const yy=180+((hash(i)*620+t*300*(.5+hash(i*2)))%620);X.fillStyle='rgba(200,220,255,.35)';X.fillRect(-40+hash(i*5)*300,yy,2,26)}
  // монитор
  const mx=560,my=640,mw=720,mh=420;
  X.save();X.shadowColor='rgba(33,230,255,.45)';X.shadowBlur=120;X.fillStyle='#000';X.fillRect(mx-mw/2-14,my-mh/2-14,mw+28,mh+28);X.restore();
  gameCity(t+2,mx-mw/2,my-mh/2,mw,mh,{censor:o.censor||0,police:o.police??1});
  if(o.monitorOverlay)o.monitorOverlay(mx-mw/2,my-mh/2,mw,mh);
  X.fillStyle='#0c0c12';X.fillRect(mx-30,my+mh/2+14,60,90);X.fillRect(mx-140,my+mh/2+96,280,16);
  // стол, клавиатура, банки
  X.fillStyle='#09090e';X.fillRect(-100,940,W+200,1200);
  X.fillStyle='#14141c';rr(300,980,480,70,10);X.fill();for(let i=0;i<24;i++){X.fillStyle=hash(i+Math.floor(t*12))>.85?'rgba(33,230,255,.5)':'rgba(255,255,255,.06)';X.fillRect(312+(i%12)*38,990+Math.floor(i/12)*28,30,20)}
  for(let i=0;i<4;i++){X.fillStyle=['#1a1a24','#222230','#1a1a24','#2a1020'][i];rr(860+i*44,870+(i%2)*30,36,90,8);X.fill()}
  // часы
  X.font='700 40px IDBo';X.fillStyle='rgba(255,59,59,.85)';X.textAlign='left';X.fillText(o.clock||'03:47',800,300);
  // свет монитора на столе
  const g=X.createRadialGradient(mx,my+300,40,mx,my+300,700);g.addColorStop(0,'rgba(33,230,255,.12)');g.addColorStop(1,'rgba(0,0,0,0)');X.fillStyle=g;X.fillRect(0,0,W,H);
  devBack(540,1560,1.45,t,{nod:o.nod||0,rim:o.rim});
  X.restore()}
// S3: отказы
const REJ=[[9.3,'Слишком жестоко.','Ваша игра не прошла модерацию'],[10.9,'Уберите мат.','Требуются изменения'],[12.4,'ОТКЛОНЕНО','Публикация невозможна']];
function sceneReject(t){X.fillStyle='#050507';X.fillRect(0,0,W,H);
  // застывший кадр игры, тусклый
  X.save();X.globalAlpha=.35;gameCity(9.0,0,0,W,H,{speed:0,police:.6});X.restore();X.fillStyle='rgba(0,0,0,.55)';X.fillRect(0,0,W,H);
  REJ.forEach(([t0,head,sub],i)=>{const u=t-t0;if(u<0)return;const k=back(ramp(u,0,.25)),yy=470+i*380;
    X.save();X.translate(W/2+(i-1)*30,yy);X.rotate((i-1)*.04);X.scale(k,k);
    X.fillStyle='rgba(18,18,24,.95)';rr(-430,-150,860,300,24);X.fill();X.strokeStyle='rgba(255,255,255,.12)';X.lineWidth=3;rr(-430,-150,860,300,24);X.stroke();
    X.fillStyle='rgba(255,255,255,.45)';X.font='600 30px ISB';X.textAlign='left';X.fillText('✉  Re: «Ночной город»',-390,-95);
    X.fillStyle='#fff';X.font='900 64px IDB';X.fillText(head,-390,-10);X.fillStyle='rgba(255,255,255,.55)';X.font='600 32px ISB';X.fillText(sub,-390,60);
    X.restore();
    // штамп
    const s=ramp(u,.18,.32);if(s>0){X.save();X.translate(W/2+190+(i-1)*30,yy+40);X.rotate(-.18);X.scale(lerp(2.2,1,eo(s)),lerp(2.2,1,eo(s)));X.globalAlpha=Math.min(1,s*1.5);
      X.strokeStyle=NEON.red;X.lineWidth=10;rr(-230,-60,460,120,10);X.stroke();X.fillStyle=NEON.red;X.font='900 70px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('ОТКЛОНЕНО',0,4);X.restore()}});
}
// S5: окна дома — люди играют
function sceneWindows(t){const t0=41.4;X.fillStyle='#04040a';X.fillRect(0,0,W,H);
  const z=lerp(1.25,1,ease(ramp(t,t0,t0+9)));X.save();X.translate(W/2,H/2);X.scale(z,z);X.translate(-W/2,-H/2);
  // небо и дождь
  let g=X.createLinearGradient(0,0,0,H);g.addColorStop(0,'#0b0820');g.addColorStop(1,'#020205');X.fillStyle=g;X.fillRect(-200,-200,W+400,H+400);
  X.fillStyle='#0b0b12';X.fillRect(60,220,960,1900);
  const cols=5,rows=8,ww=150,wh=170;let n=0;
  for(let r=0;r<rows;r++)for(let c=0;c<cols;c++){const id=r*cols+c,on=t0+.4+hash(id*7.3)*6.5,k=ramp(t,on,on+.3);const x=110+c*184,y=280+r*215;
    X.fillStyle='#07070c';X.fillRect(x,y,ww,wh);
    if(k>0){const col=[NEON.pink,NEON.cyan,NEON.violet,NEON.amber][id%4];
      X.save();X.globalAlpha=k*(.75+.25*Math.sin(t*7+id));gameCity(t+id,x,y,ww,wh,{hud:false,police:.6});X.restore();
      X.fillStyle=`rgba(0,0,0,${.35*k})`;X.fillRect(x,y,ww,wh);
      // силуэт игрока
      X.save();X.globalAlpha=k;X.fillStyle='#030305';X.beginPath();X.ellipse(x+ww*.5+Math.sin(t+id)*6,y+wh*.62,30,36,0,0,7);X.fill();X.beginPath();X.moveTo(x+ww*.18,y+wh);X.quadraticCurveTo(x+ww*.5,y+wh*.68,x+ww*.82,y+wh);X.fill();X.restore();
      X.save();X.globalCompositeOperation='lighter';X.shadowColor=col;X.shadowBlur=40*k;X.strokeStyle=col;X.globalAlpha=.25*k;X.lineWidth=4;X.strokeRect(x,y,ww,wh);X.restore();n++}
    X.strokeStyle='#15151f';X.lineWidth=8;X.strokeRect(x,y,ww,wh)}
  X.restore();
  for(let i=0;i<80;i++){const yy=((hash(i)*H+t*H*1.3)%H);X.fillStyle='rgba(190,200,255,.18)';X.fillRect(hash(i*5)*W,yy,2,40)}
}
// финал
function sceneEnd(t){const t0=51.4;X.fillStyle='#050507';X.fillRect(0,0,W,H);
  X.save();X.globalAlpha=.22;gameCity(t,0,0,W,H,{hud:false,police:.4});X.restore();X.fillStyle='rgba(5,5,7,.72)';X.fillRect(0,0,W,H);
  const a=k=>eo(ramp(t,t0+k,t0+k+.4));
  X.save();X.globalAlpha=a(0);X.textAlign='center';X.shadowColor=NEON.pink;X.shadowBlur=60;X.fillStyle='#fff';X.font='900 230px IDB';X.fillText('YOMP',W/2,470);X.restore();
  X.save();X.globalAlpha=a(.2);X.textAlign='center';X.fillStyle='rgba(255,255,255,.75)';X.font='600 42px ISB';X.fillText('магазин игр от Yompix',W/2,560);X.restore();
  X.save();X.globalAlpha=a(.5);X.translate(W/2,760);const s=1+.05*Math.sin(t*3);X.scale(s,s);X.strokeStyle=NEON.red;X.lineWidth=12;rr(-170,-110,340,220,24);X.stroke();X.fillStyle=NEON.red;X.font='900 150px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('18+',0,8);X.restore();
  const chips=['можно — с проверкой возраста','Бесплатно','Автопроверка за секунды'];
  chips.forEach((c,i)=>{const k=a(.8+i*.25);if(k<=0)return;X.save();X.globalAlpha=k;X.translate(W/2,960+i*100);X.font='700 44px IDBo';const w=X.measureText(c).width+110;
    X.fillStyle='rgba(255,255,255,.07)';rr(-w/2,-38,w,76,38);X.fill();X.strokeStyle='rgba(255,255,255,.18)';X.lineWidth=2;rr(-w/2,-38,w,76,38);X.stroke();
    X.fillStyle=NEON.red;X.font='900 44px IDB';X.textAlign='left';X.textBaseline='middle';X.fillText('✓',-w/2+28,2);X.fillStyle='#fff';X.font='700 44px IDBo';X.fillText(c,-w/2+80,2);X.restore()});
  { const k=a(1.8);X.save();X.globalAlpha=k;X.translate(W/2,1330);X.fillStyle='#fff';rr(-440,-80,880,160,26);X.fill();X.fillStyle='#000';X.textAlign='center';X.textBaseline='middle';
    X.font='900 52px IDB';X.fillText('yompix.github.io/studio',0,-24);X.font='800 40px IDBo';X.fillStyle='#c8102e';X.fillText('→ раздел «АВТОРАМ»',0,34);X.restore()}
  { const k=a(2.4);X.save();X.globalAlpha=k;X.translate(W/2,1520);X.fillStyle='#229ED9';rr(-330,-50,660,100,50);X.fill();X.fillStyle='#fff';X.textAlign='center';X.textBaseline='middle';X.font='800 44px IDBo';X.fillText('Telegram: @yompixgames',0,2);X.restore()}
  X.save();X.globalAlpha=a(3)*.6;X.textAlign='center';X.fillStyle='#fff';X.font='600 28px ISB';X.fillText('Игра и герои ролика выдуманы',W/2,1860);X.restore();
}
// S4: сайт в телефоне (24.2–41.4)
const SCR=[[23.6,'d0'],[25.2,'d1'],[26.9,'d2a'],[29.95,'d2b'],[31.1,'d3'],[32.3,'d4'],[34.6,'d5'],[36.5,'d6'],[37.6,'d7']];
let TAPS=[[24.95,.3,.34],[29.75,.8,.5],[31.0,.5,.6],[36.3,.5,.6],[37.45,.5,.55]];
function scenePhone(t){X.fillStyle='#030306';X.fillRect(0,0,W,H);
  // фон: тёмная комната, неон дождя
  for(let i=0;i<26;i++){X.fillStyle=`rgba(${hash(i)>.5?'255,46,136':'33,230,255'},${.05+hash(i*3)*.08})`;X.beginPath();X.arc(hash(i*7)*W,hash(i*11)*H,40+hash(i*2)*140,0,7);X.fill()}
  let cur=SCR[0][1],ci=0;for(let i=0;i<SCR.length;i++)if(t>=SCR[i][0]){cur=SCR[i][1];ci=i}
  const nx=SCR[ci+1],mix=nx?ramp(t,nx[0]-.18,nx[0]):0;
  const intro=eo(ramp(t,23.4,24.3));const s=lerp(1.6,1,intro)*(1+.02*Math.sin(t*.9));
  phone(cur,t,{s,rot:lerp(.12,-.02,intro)+noise1(t*.4,3)*.01,dy:lerp(300,0,intro)+noise1(t*.5,4)*8,next:nx&&nx[1],mix});
  // метка 18+ вспышкой на касании
  TAPS.forEach(([t0,fx,fy])=>tapAt(t,t0,fx,fy));
  const f=win(t,29.75,30.6,.05,.4);if(f>0){X.save();X.globalAlpha=f;X.translate(W/2+250,520);X.rotate(.12);X.scale(1+.3*(1-f),1+.3*(1-f));X.strokeStyle=NEON.red;X.lineWidth=10;rr(-120,-70,240,140,18);X.stroke();X.fillStyle=NEON.red;X.font='900 96px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('18+',0,6);X.restore()}
  const ok=win(t,32.3,34.4,.15,.3);if(ok>0){X.save();X.globalAlpha=ok;X.translate(W/2,330);X.fillStyle='#1fd17a';rr(-380,-56,760,112,56);X.fill();X.fillStyle='#04140b';X.font='900 50px IDB';X.textAlign='center';X.textBaseline='middle';X.fillText('✓ ИГРА В МАГАЗИНЕ',0,4);X.restore()}
  X.save();X.globalAlpha=win(t,24,41.4,.4,.4)*.8;X.translate(W/2,H-205);X.fillStyle='rgba(255,255,255,.1)';rr(-300,-36,600,72,36);X.fill();X.fillStyle='rgba(255,255,255,.85)';X.font='700 36px IDBo';X.textAlign='center';X.textBaseline='middle';X.fillText('🔒 yompix.github.io/studio',0,2);X.restore();
}
// ---------- монтаж ----------
function render(tr){const t=warp(tr);X.setTransform(1,0,0,1,0,0);X.globalAlpha=1;X.globalCompositeOperation='source-over';X.filter='none';
  let capY=1640,lb=1;
  if(t<3.9){sceneDev(t,{zoomTo:[3.0,3.9]})}
  else if(t<9.1){const k=1-ramp(t,3.9,4.4);inBuf('G',()=>gameCity(t,0,0,W,H,{pad:150}));X.drawImage(BUF.G,0,0);X.save();X.globalAlpha=k;X.fillStyle='#fff';X.fillRect(0,0,W,H);X.restore();
    const tt=win(t,7.6,9.1,.08,.3);if(tt>0){X.save();X.globalAlpha=tt;X.textAlign='center';X.shadowColor=NEON.pink;X.shadowBlur=40;X.fillStyle='#fff';X.font='900 120px IDB';X.fillText('НОЧНОЙ',W/2,820);X.fillText('ГОРОД',W/2,950);X.restore();glitch(BUF.G,t,.5*tt)}
    capY=1500}
  else if(t<14.0){sceneReject(t);capY=1700;if(t<9.25){X.fillStyle='#fff';X.globalAlpha=1-ramp(t,9.1,9.25);X.fillRect(0,0,W,H);X.globalAlpha=1}}
  else if(t<22.6){
    // «убери кровь, убери мат» — экран под цензурой, потом игра возвращается
    const cen=Math.min(win(t,15.2,20.2,.5,.5),1);
    sceneDev(t-14+4,{censor:cen*.92,police:1-cen,clock:'04:12',nod:win(t,15,20.5,.6,.6)*.6,rim:cen>.5?'#888':NEON.cyan,monitorOverlay:(x,y,w,h)=>{if(cen<=0)return;X.save();X.globalAlpha=cen;X.fillStyle='#000';X.fillRect(x+w*.1,y+h*.4,w*.8,h*.2);X.fillStyle='#fff';X.font=`900 ${h*.11}px IDB`;X.textAlign='center';X.textBaseline='middle';X.fillText('ЦЕНЗУРА',x+w/2,y+h/2);X.restore()}});
    capY=1700;
    if(t>20.6){const f=win(t,20.6,21.2,.05,.4);X.fillStyle=`rgba(255,46,136,${f*.25})`;X.fillRect(0,0,W,H)}
    // «А потом я нашёл YOMP»: экран телефона светится в темноте
    const ph=ramp(t,21.9,22.6);if(ph>0){X.fillStyle=`rgba(0,0,0,${ph*.85})`;X.fillRect(0,0,W,H)}
  }
  else if(t<23.6){X.fillStyle='#000';X.fillRect(0,0,W,H);const k=eo(ramp(t,22.6,23.3));X.save();X.globalAlpha=k;X.textAlign='center';X.shadowColor=NEON.pink;X.shadowBlur=80*k;X.fillStyle='#fff';X.font='900 210px IDB';X.fillText('YOMP',W/2,1000);X.restore();capY=1500}
  else if(t<41.4){scenePhone(t);capY=t<32?1700:1720;lb=0}
  else if(t<51.4){sceneWindows(t);capY=1660}
  else{sceneEnd(t);capY=1750;lb=0}
  if(t>=51.4&&t<51.8){X.fillStyle=`rgba(0,0,0,${1-ramp(t,51.4,51.8)})`;X.fillRect(0,0,W,H)}
  if(t>=41.4&&t<41.8){X.fillStyle=`rgba(0,0,0,${1-ramp(t,41.4,41.8)})`;X.fillRect(0,0,W,H)}
  letterbox(lb*(t<51.4?1:0));
  vignette(.55,500);grain(t,.06);
  captionsNoir(tr,capY);
  if(t>59.3){X.fillStyle=`rgba(0,0,0,${ramp(t,59.3,60)})`;X.fillRect(0,0,W,H)}
}
