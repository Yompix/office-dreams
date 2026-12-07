// ===== ядро: утилиты, камера, буферы, карандаш, Каракуля, люди =====
const W=1080,H=1920;
const cl=(v,a=0,b=1)=>Math.max(a,Math.min(b,v));
const lerp=(a,b,t)=>a+(b-a)*t;
const ramp=(t,a,b)=>cl((t-a)/(b-a));
const win=(t,a,b,fi=.25,fo=.25)=>Math.min(ramp(t,a,a+fi),1-ramp(t,b-fo,b));
const ease=t=>{t=cl(t);return t<.5?4*t*t*t:1-Math.pow(-2*t+2,3)/2};
const eo=t=>{t=cl(t);return 1-Math.pow(1-t,3)};
const ei=t=>{t=cl(t);return t*t*t};
const back=t=>{t=cl(t);const c1=1.9,c3=c1+1;return 1+c3*Math.pow(t-1,3)+c1*Math.pow(t-1,2)};
const elastic=t=>{t=cl(t);if(t===0||t===1)return t;return Math.pow(2,-10*t)*Math.sin((t*10-.75)*2.0944)+1};
function hash(n){const s=Math.sin(n*127.1+311.7)*43758.5453;return s-Math.floor(s)}
function noise1(t,seed=0){const i=Math.floor(t),f=t-i,u=f*f*(3-2*f);return lerp(hash(i+seed*31.7),hash(i+1+seed*31.7),u)*2-1}
let X; // текущий контекст рисования
function rr(x,y,w,h,r){r=Math.min(r,w/2,h/2);X.beginPath();X.moveTo(x+r,y);X.arcTo(x+w,y,x+w,y+h,r);X.arcTo(x+w,y+h,x,y+h,r);X.arcTo(x,y+h,x,y,r);X.arcTo(x,y,x+w,y,r);X.closePath()}
function mk(w,h){const c=document.createElement('canvas');c.width=w;c.height=h;return c}
const BUF={};
function buf(name){return BUF[name]||(BUF[name]=mk(W,H))}
// нарисовать fn в буфер name (полный кадр); вернуть canvas
function inBuf(name,fn){const c=buf(name),old=X;X=c.getContext('2d');X.setTransform(1,0,0,1,0,0);X.globalAlpha=1;X.globalCompositeOperation='source-over';X.filter='none';X.clearRect(0,0,W,H);fn();X=old;return c}
function img(src){const i=new Image();i.src=src;return i}
// камера: центр кадра смотрит на (cx,cy), zoom, поворот
function camApply(c){X.translate(W/2,H/2);X.rotate(c.r||0);X.scale(c.z||1,c.z||1);X.translate(-(c.x??W/2),-(c.y??H/2))}
function shake(t,amp,seed=1){return {x:noise1(t*14,seed)*amp,y:noise1(t*14,seed+5)*amp}}

// ---------- карандаш: «кипящие» линии ----------
const BOIL=8; // смен рисунка в секунду
function bf(t){return Math.floor(t*BOIL)}
function jit(i,t,amp,seed=0){return (hash(i*13.7+bf(t)*7.31+seed)*2-1)*amp}
// карандашная линия по точкам; prog — доля прорисовки (0..1); passes — штрихов
function pencil(pts,o={}){
  const t=o.t||0,amp=o.amp??2.2,col=o.col||'#2b2f3a',w=o.w||5,prog=o.prog??1,passes=o.passes||2,seed=o.seed||0;
  if(prog<=0||pts.length<2)return;
  // длина
  let L=0;const d=[0];for(let i=1;i<pts.length;i++){L+=Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]);d.push(L)}
  const lim=L*prog;
  X.save();X.lineCap='round';X.lineJoin='round';X.strokeStyle=col;
  for(let p=0;p<passes;p++){
    X.globalAlpha=(o.alpha??1)*(p?0.55:0.95);X.lineWidth=w*(p?0.6:1);
    X.beginPath();
    for(let i=0;i<pts.length;i++){
      if(d[i]>lim){const a=pts[i-1],b=pts[i],u=(lim-d[i-1])/Math.max(1e-6,d[i]-d[i-1]);X.lineTo(lerp(a[0],b[0],u)+jit(i,t,amp,seed+p*9),lerp(a[1],b[1],u)+jit(i+50,t,amp,seed+p*9));break}
      const x=pts[i][0]+jit(i,t,amp,seed+p*9),y=pts[i][1]+jit(i+50,t,amp,seed+p*9);
      i?X.lineTo(x,y):X.moveTo(x,y);
    }
    X.stroke();
  }
  X.restore();
  if(prog<1&&o.tip){const i=d.findIndex(v=>v>=lim);const a=pts[Math.max(0,i-1)],b=pts[Math.max(0,i)];const u=(lim-(d[i-1]||0))/Math.max(1e-6,(d[i]||1)-(d[i-1]||0));o.tip[0]=lerp(a[0],b[0],u||0);o.tip[1]=lerp(a[1],b[1],u||0)}
}
function circlePts(cx,cy,rx,ry,n=28,a0=0,turns=1){const p=[];for(let i=0;i<=n;i++){const a=a0+i/n*Math.PI*2*turns;p.push([cx+Math.cos(a)*rx,cy+Math.sin(a)*ry])}return p}
// штриховка внутри круга
function hatch(cx,cy,r,t,col,a=.35,step=13,ang=-.8){X.save();X.beginPath();X.arc(cx,cy,r,0,7);X.clip();X.strokeStyle=col;X.globalAlpha=a;X.lineWidth=3;X.lineCap='round';
  const c=Math.cos(ang),s=Math.sin(ang);for(let k=-r*1.5;k<r*1.5;k+=step){const j=jit(k,t,2.5,77);X.beginPath();X.moveTo(cx+c*-r*1.6-s*(k+j),cy+s*-r*1.6+c*(k+j));X.lineTo(cx+c*r*1.6-s*(k-j),cy+s*r*1.6+c*(k-j));X.stroke()}X.restore()}

// ---------- Каракуля ----------
// o: t, sq (сплющивание: + шире/ниже, - выше), run (фаза ног), air (в прыжке), arms ('down'|'up'|'wave'|'five'|'v'), lx,ly (взгляд), blink, mouth ('smile'|'o'|'grin'|'flat'), col, alive (0..1 — глаза открыты), draw (0..1 прорисовка), ink (синий цвет чернил)
function doodle(x,y,s,o={}){
  const t=o.t||0,col=o.col||'#262a35',sq=o.sq||0,dr=o.draw??1,alive=o.alive??1;
  X.save();X.translate(x,y);X.rotate(o.rot||0);X.scale(s*(1+sq*.22),s*(1-sq*.2));
  const R=62,by=-R-62; // тело над «ногами»
  // ноги
  const ph=o.run||0,air=o.air||0;
  const legs=[[-22,1],[22,-1]];
  legs.forEach(([lx,sd],i)=>{const sw=Math.sin(ph+i*Math.PI)*24*(o.run!==undefined?1:0);
    const kneeY=air?-30:0;const fx=lx+sw*(air?.3:1)+(air?sd*-10:0),fy=air?-14:0;
    pencil([[lx*.6,by+R*.8],[lx+sw*.4,-36+kneeY*.3],[fx,fy]],{t,col,w:6,prog:cl(dr*3-1.6),seed:20+i});
    if(dr>.75){X.fillStyle=col;X.beginPath();X.ellipse(fx+sd*-8,fy,15,8,0,0,7);X.fill()}});
  // тело: двойной кривой круг + штриховка
  if(dr>0){X.fillStyle=`rgba(251,247,238,${cl(dr*2-1)})`;X.beginPath();X.arc(0,by,R,0,7);X.fill();hatch(0,by,R-4,t,col,.22*cl(dr*2-.8));
    pencil(circlePts(0,by,R,R*1.02,30,-1.9,1.08),{t,col,w:6.5,prog:cl(dr*1.6),seed:1,amp:2.6});
    pencil(circlePts(2,by-1,R-3,R-1,26,-1.2,.95),{t,col,w:3.5,prog:cl(dr*1.6-.3),seed:2,amp:3,alpha:.6});}
  // хохолок-завиток
  pencil([[0,by-R],[ -4,by-R-24],[10,by-R-40],[22,by-R-30],[12,by-R-20],[4,by-R-30]],{t,col,w:5,prog:cl(dr*3-1.8),seed:4});
  // руки
  const arm=(sd,mode)=>{const sx=sd*R*.92,sy=by+8;let ex,ey,hx,hy;
    const wave=Math.sin(t*14)*.5;
    if(mode==='up'||mode==='v'){ex=sx+sd*30;ey=sy-50;hx=sx+sd*(mode==='v'?50:30);hy=sy-100}
    else if(mode==='wave'&&sd>0){ex=sx+38;ey=sy-30;hx=sx+50+wave*30;hy=sy-85}
    else if(mode==='five'&&sd>0){ex=sx+50;ey=sy-36;hx=sx+96;hy=sy-74}
    else if(mode==='flail'){const f=Math.sin(t*22+sd)*30;ex=sx+sd*36;ey=sy-20+f*.4;hx=sx+sd*60;hy=sy-60+f}
    else {ex=sx+sd*26;ey=sy+30;hx=sx+sd*34;hy=sy+66}
    pencil([[sx,sy],[ex,ey],[hx,hy]],{t,col,w:5.5,prog:cl(dr*3-1.7),seed:30+sd});
    if(dr>.8){if(mode==='five'&&sd>0){for(let k=-2;k<=2;k++)pencil([[hx,hy],[hx+Math.cos(-.9+k*.32)*26,hy+Math.sin(-.9+k*.32)*26]],{t,col,w:4,seed:40+k})}
      else{X.fillStyle=col;X.beginPath();X.arc(hx,hy,8,0,7);X.fill()}}};
  arm(-1,o.armsL||o.arms||'down');arm(1,o.arms||'down');
  // лицо
  if(alive>0){
    const ex=24,ey=by-8,lx=(o.lx||0)*8,ly=(o.ly||0)*7;
    const bk=o.blink||0,open=alive*(1-bk);
    for(const sd of[-1,1]){X.fillStyle='#fffdf6';X.beginPath();X.ellipse(sd*ex,ey,19,24*Math.max(.08,open),0,0,7);X.fill();
      X.strokeStyle=col;X.lineWidth=4;X.stroke();
      if(open>.25){X.fillStyle=col;X.beginPath();X.arc(sd*ex+lx,ey+ly+3,9,0,7);X.fill();X.fillStyle='#fff';X.beginPath();X.arc(sd*ex+lx+3,ey+ly-1,3,0,7);X.fill()}}
    const m=o.mouth||'smile',my=by+30;X.strokeStyle=col;X.lineWidth=5;X.lineCap='round';X.fillStyle=col;
    if(m==='o'){X.beginPath();X.ellipse(0,my+4,10,13,0,0,7);X.fill()}
    else if(m==='grin'){X.beginPath();X.moveTo(-24,my-4);X.quadraticCurveTo(0,my+30,24,my-4);X.closePath();X.fill();X.fillStyle='#e86a6a';X.beginPath();X.ellipse(0,my+11,9,6,0,0,7);X.fill()}
    else if(m==='flat'){X.beginPath();X.moveTo(-14,my+4);X.lineTo(14,my+2);X.stroke()}
    else {X.beginPath();X.moveTo(-18,my);X.quadraticCurveTo(0,my+16,18,my);X.stroke()}
    if(o.blush){X.fillStyle='rgba(240,90,90,.35)';X.beginPath();X.ellipse(-40,my-4,12,7,0,0,7);X.ellipse(40,my-4,12,7,0,0,7);X.fill()}
  }
  X.restore();
}
// пиксельный Каракуля 16×16 (игра на ноутбуке/телефоне)
const PIX=[
'......aa........',
'.....a..a.......',
'.......a........',
'....oooooooo....',
'...oo######oo...',
'..o##ww##ww##o..',
'..o##wk##wk##o..',
'..o##ww##ww##o..',
'..o##########o..',
'..o###m##m###o..',
'...oo##mm##oo...',
'....oooooooo....',
'.....l....l.....',
'.....l....l.....',
'....ll....ll....',
'................'];
function pixDoodle(x,y,px,o={}){const fr=o.frame||0;X.save();X.translate(x,y);
  for(let r=0;r<16;r++)for(let c=0;c<16;c++){let ch=PIX[r][c];if(r>=12&&fr%2&&ch==='l'){ch=(c<8?PIX[r][c+1]:PIX[r][c-1])}
    const colr={'a':'#2b2f3a','o':'#2b2f3a','#':'#8fd3ff','w':'#ffffff','k':'#111','m':'#2b2f3a','l':'#2b2f3a'}[ch];if(colr){X.fillStyle=colr;X.fillRect((c-8)*px,(r-16)*px,px+.5,px+.5)}}
  X.restore()}

// ---------- люди (риг с руками) ----------
// 2-костная IK: плечо S → кисть T, длины a,b; bend = +1/-1 (куда выгибается локоть)
function ik(sx,sy,tx,ty,a,b,bend){let dx=tx-sx,dy=ty-sy,d=Math.hypot(dx,dy);d=Math.min(d,a+b-1);const ang=Math.atan2(dy,dx);
  const ca=cl((a*a+d*d-b*b)/(2*a*d),-1,1),A=Math.acos(ca)*bend;return [sx+Math.cos(ang-A)*a,sy+Math.sin(ang-A)*a,sx+Math.cos(ang)*d,sy+Math.sin(ang)*d]}
function limb(x1,y1,x2,y2,w1,w2,col){const a=Math.atan2(y2-y1,x2-x1),nx=-Math.sin(a),ny=Math.cos(a);X.fillStyle=col;X.beginPath();
  X.moveTo(x1+nx*w1,y1+ny*w1);X.lineTo(x2+nx*w2,y2+ny*w2);X.arc(x2,y2,w2,a+Math.PI/2,a-Math.PI/2,true);X.lineTo(x1-nx*w1,y1-ny*w1);X.arc(x1,y1,w1,a-Math.PI/2,a+Math.PI/2,true);X.fill()}
// кисть: в точке (x,y), направление a (вдоль пальцев), shape
function hand(x,y,a,s,shape,P,flip){X.save();X.translate(x,y);X.rotate(a);X.scale(s,s*(flip?-1:1));
  const sk=P.skin,sh=P.skinS;X.fillStyle=sk;X.strokeStyle=sh;X.lineWidth=3;
  if(shape==='fist'||shape==='hold'){rr(-6,-30,62,60,26);X.fill();X.stroke();X.strokeStyle=sh;X.lineWidth=3;for(let k=0;k<3;k++){X.beginPath();X.moveTo(44,-16+k*15);X.lineTo(56,-14+k*15);X.stroke()}
    X.fillStyle=sk;X.beginPath();X.ellipse(30,-30,22,11,-.4,0,7);X.fill();X.stroke()}
  else{X.beginPath();X.ellipse(20,0,34,30,0,0,7);X.fill();X.stroke();
    const f=shape==='point'?[[1,0,62],[0,0,0],[0,0,0],[0,0,0]]:shape==='five'?[[1,-.42,56],[1,-.12,62],[1,.16,58],[1,.42,48]]:shape==='type'?[[1,.25,38],[1,.3,42],[1,.35,40],[1,.4,34]]:[[1,-.25,52],[1,-.07,58],[1,.1,55],[1,.27,46]];
    f.forEach(([on,da,L],i)=>{if(!on)return;const fy=(i-1.5)*13;X.save();X.translate(44,fy);X.rotate(da);X.fillStyle=sk;rr(-6,-8,L,16,8);X.fill();X.stroke();X.restore()});
    if(shape==='point'){X.fillStyle=sh;X.beginPath();X.ellipse(48,10,14,12,0,0,7);X.fill()}
    // большой палец
    X.save();X.translate(16,-24);X.rotate(shape==='five'?-1.1:-.7);X.fillStyle=sk;rr(-6,-8,40,17,8);X.fill();X.stroke();X.restore()}
  X.restore()}
// P — облик, st — состояние: hx,hy (голова), tilt, look(x,y), blink, mouth(0..1 открыт), smile(-1..1), brow(-1..1), browAng, eyes (1 норм, >1 удивл), lid, hands:{L:{x,y,shape},R:{...}} в локальных коордах (0,0 = основание шеи), breath, shrug
function person(P,x,y,s,st){X.save();X.translate(x,y);X.scale(s*(st.flip?-1:1),s);
  const br=(st.breath||0)*5,sh=(st.shrug||0)*-26;
  const SL=[-P.sw,70+br+sh],SR=[P.sw,70+br+sh];
  // руки за телом? (back=true рисуем до тела)
  const drawArm=(sd,behind)=>{const hnd=st.hands&&st.hands[sd<0?'L':'R'];if(!hnd||(!!hnd.back)!==behind)return;const S=sd<0?SL:SR;
    const [ex,ey,hx,hy]=ik(S[0],S[1],hnd.x,hnd.y,P.ua,P.fa,hnd.bend??(sd<0?-1:1));
    limb(S[0],S[1],ex,ey,P.armW,P.armW*.86,P.sleeve);limb(ex,ey,hx,hy,P.armW*.86,P.armW*.62,P.sleeve);
    X.fillStyle=P.sleeveS;X.beginPath();X.arc(hx,hy,P.armW*.66,0,7);X.fill();
    if(!hnd.hide)hand(hx,hy,Math.atan2(hy-ey,hx-ex)+(hnd.rot||0),P.hs,hnd.shape||'open',P,sd<0)};
  drawArm(-1,true);drawArm(1,true);
  // туловище
  X.save();X.translate(0,br);
  X.fillStyle=P.body;X.beginPath();X.moveTo(-P.sw-40,700);X.bezierCurveTo(-P.sw-46,260,-P.sw-10,80+sh,-80,40+sh*.5);X.lineTo(80,40+sh*.5);X.bezierCurveTo(P.sw+10,80+sh,P.sw+46,260,P.sw+40,700);X.closePath();X.fill();
  X.fillStyle=P.bodyS;X.beginPath();X.moveTo(-P.sw-40,700);X.bezierCurveTo(-P.sw-46,330,-P.sw-20,150,-P.sw+20,110);X.bezierCurveTo(-P.sw+10,300,-P.sw+20,520,-P.sw+10,700);X.fill();
  if(P.deco)P.deco(st);
  X.restore();
  // шея
  X.fillStyle=P.skinS;X.fillRect(-P.neck,-30,P.neck*2,90+br);
  // голова
  X.save();X.translate(st.hx||0,-150+(st.hy||0)+br*.6);X.rotate(st.tilt||0);X.scale(P.head,P.head);
  if(P.hairBack)P.hairBack(st);
  X.fillStyle=P.skinS;X.beginPath();X.ellipse(-134,14,24,34,0,0,7);X.ellipse(134,14,24,34,0,0,7);X.fill();
  X.fillStyle=P.skin;X.beginPath();X.moveTo(-136,-40);X.bezierCurveTo(-138,82,-86,160,0,166);X.bezierCurveTo(86,160,138,82,136,-40);X.bezierCurveTo(136,-150,78,-182,0,-182);X.bezierCurveTo(-78,-182,-136,-150,-136,-40);X.fill();
  // объём лица: тень сбоку от света
  const lx=st.light??-1;let g=X.createLinearGradient(-140*lx,0,140*lx,0);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(.55,'rgba(0,0,0,0)');g.addColorStop(1,P.shade);X.fillStyle=g;X.fill();
  if(st.glow){g=X.createLinearGradient(0,-60,0,170);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(1,st.glow);X.save();X.globalCompositeOperation='screen';X.fillStyle=g;X.fill();X.restore()}
  X.fillStyle=`rgba(240,110,110,${.18+(st.blush||0)*.35})`;X.beginPath();X.ellipse(-80,62,28,16,0,0,7);X.ellipse(80,62,28,16,0,0,7);X.fill();
  if(P.freck){X.fillStyle='rgba(160,80,50,.35)';for(let i=0;i<8;i++){X.beginPath();X.arc((i<4?-1:1)*(70+(i%4)*11),44+(i%2)*9,3,0,7);X.fill()}}
  // глаза
  const es=(P.eye||1)*(st.eyes||1),bk=st.blink||0;
  for(const sd of[-1,1]){X.save();X.translate(sd*54,-4);
    const ry=30*es*(1-bk*.93);X.fillStyle='#fff';X.beginPath();X.ellipse(0,0,25*es,ry,0,0,7);X.fill();
    if(bk<.85){X.save();X.beginPath();X.ellipse(0,0,25*es,ry,0,0,7);X.clip();const ix=(st.lx||0)*11,iy=(st.ly||0)*9;
      X.fillStyle=P.iris;X.beginPath();X.arc(ix,iy+3,16*P.eye,0,7);X.fill();X.fillStyle='#120c0a';X.beginPath();X.arc(ix,iy+3,8.5*P.eye,0,7);X.fill();
      X.fillStyle='#fff';X.beginPath();X.arc(ix+6,iy-4,5.5,0,7);X.fill();X.beginPath();X.arc(ix-5,iy+9,2.4,0,7);X.fill();
      if(st.lid>0){X.fillStyle=P.skin;X.fillRect(-34,-40,68,lerp(0,38,st.lid))}
      X.restore()}
    X.strokeStyle='#2a1a14';X.lineWidth=5;X.beginPath();X.ellipse(0,0,25*es,ry,0,Math.PI*1.08,Math.PI*1.92);X.stroke();
    if(P.lash){X.lineWidth=4;X.beginPath();X.moveTo(sd*20*es,-ry*.7);X.lineTo(sd*32*es,-ry*.95);X.stroke()}
    X.restore()}
  // брови
  X.strokeStyle=P.brow;X.lineWidth=10;X.lineCap='round';
  for(const sd of[-1,1]){const up=(st.brow||0),ang=st.browAng||0,y0=-56-up*16;X.beginPath();X.moveTo(sd*28,y0+ang*14);X.quadraticCurveTo(sd*55,y0-8-ang*2,sd*82,y0+4-ang*8);X.stroke()}
  // нос
  X.strokeStyle=P.skinS;X.lineWidth=6;X.beginPath();X.moveTo(-4,22);X.quadraticCurveTo(-13,50,2,54);X.stroke();
  // рот
  const mo=st.mouth||0,sm=st.smile??.4;X.save();X.translate(st.mx||0,96);
  if(mo>.06){const w=40+mo*12+sm*10,h=8+mo*42;X.fillStyle='#5a1f24';X.beginPath();X.moveTo(-w,-sm*6);X.bezierCurveTo(-w*.8,h*.9+sm*8,w*.8,h*.9+sm*8,w,-sm*6);X.bezierCurveTo(w*.5,-6-sm*4,-w*.5,-6-sm*4,-w,-sm*6);X.fill();
    X.save();X.clip();X.fillStyle='#fff';X.fillRect(-w,-14,2*w,12+mo*3);X.fillStyle='#e0727a';X.beginPath();X.ellipse(0,h*.85,w*.55,h*.4,0,0,7);X.fill();X.restore()}
  else{X.strokeStyle='#7a3a32';X.lineWidth=7;X.beginPath();X.moveTo(-32-sm*6,-sm*8);X.quadraticCurveTo(0,sm*22,32+sm*6,-sm*8);X.stroke()}
  X.restore();
  P.hair(st);
  X.restore();
  drawArm(-1,false);drawArm(1,false);
  X.restore()}
// облики
const MISHA={sw:150,ua:200,fa:185,armW:44,hs:1,neck:44,head:1,eye:1,iris:'#5b3a22',skin:'#f2c7a5',skinS:'#d9a383',shade:'rgba(110,50,40,.22)',brow:'#3a2418',
  body:'#2f6f5e',bodyS:'#245849',sleeve:'#2f6f5e',sleeveS:'#1f4c40',
  deco(st){X.fillStyle='#245849';X.beginPath();X.ellipse(0,52,120,34,0,0,7);X.fill();X.strokeStyle='#e9e4d8';X.lineWidth=7;X.lineCap='round';X.beginPath();X.moveTo(-36,62);X.quadraticCurveTo(-42,130,-34,170);X.moveTo(36,62);X.quadraticCurveTo(42,130,34,170);X.stroke();
    // карандаш-нашивка
    X.save();X.translate(-90,250);X.rotate(-.5);X.fillStyle='#ffd166';X.fillRect(-36,-9,60,18);X.fillStyle='#f2c7a5';X.beginPath();X.moveTo(24,-9);X.lineTo(42,0);X.lineTo(24,9);X.fill();X.fillStyle='#e76f51';X.fillRect(-46,-9,10,18);X.restore()},
  hair(st){const m=st.messy||0;X.fillStyle='#4a2c1e';X.beginPath();X.moveTo(-146,-20);X.bezierCurveTo(-162,-150,-96,-216,0,-212);X.bezierCurveTo(100,-216,166,-150,146,-20);
    X.lineTo(132,-62);X.lineTo(118,-96+m*-30);X.lineTo(92,-74);X.lineTo(74,-118);X.lineTo(40,-86);X.lineTo(8,-120-m*20);X.lineTo(-24,-88);X.lineTo(-58,-122);X.lineTo(-88,-86);X.lineTo(-118,-104-m*24);X.lineTo(-134,-64);X.closePath();X.fill();
    if(m>0){X.beginPath();for(let i=0;i<6;i++){const a=-2.6+i*.42;X.moveTo(Math.cos(a)*150,-40+Math.sin(a)*150);X.lineTo(Math.cos(a)*(185+m*28),-40+Math.sin(a)*(185+m*28));}X.strokeStyle='#4a2c1e';X.lineWidth=14;X.stroke()}
    X.fillStyle='rgba(255,255,255,.09)';X.beginPath();X.ellipse(-40,-168,60,16,-.3,0,7);X.fill()}};
const SONYA={sw:112,ua:150,fa:140,armW:34,hs:.78,neck:34,head:1.06,eye:1.18,lash:1,freck:1,iris:'#3d6fb0',skin:'#f6cfb3',skinS:'#e0ab8d',shade:'rgba(120,60,50,.18)',brow:'#8a5a3a',
  body:'#f4a3c0',bodyS:'#e488aa',sleeve:'#f4a3c0',sleeveS:'#d97a9c',
  deco(st){X.fillStyle='#fff8c8';for(let i=0;i<9;i++){const sx=-80+(i%3)*80+(i>5?20:0),sy=140+Math.floor(i/3)*120;X.save();X.translate(sx,sy);X.rotate(i);X.beginPath();for(let k=0;k<10;k++){const a=k*Math.PI/5,r=k%2?7:16;X.lineTo(Math.cos(a)*r,Math.sin(a)*r)}X.fill();X.restore()}
    X.fillStyle='#e488aa';X.beginPath();X.ellipse(0,48,82,24,0,0,7);X.fill()},
  hairBack(st){X.fillStyle='#b5703f';const sw=Math.sin((st.t||0)*3)*6;for(const sd of[-1,1]){X.save();X.translate(sd*150,-20);X.rotate(sd*.5+sw*.01*sd);X.beginPath();X.ellipse(sd*30,40,46,78,sd*.3,0,7);X.fill();X.restore();
      X.fillStyle='#ff5d8f';X.beginPath();X.arc(sd*138,-40,16,0,7);X.fill();X.fillStyle='#b5703f'}},
  hair(st){X.fillStyle='#b5703f';X.beginPath();X.moveTo(-142,-10);X.bezierCurveTo(-158,-160,-90,-214,0,-210);X.bezierCurveTo(90,-214,158,-160,142,-10);X.bezierCurveTo(120,-90,70,-120,10,-110);X.bezierCurveTo(-40,-130,-110,-100,-142,-10);X.fill();
    X.fillStyle='rgba(255,255,255,.12)';X.beginPath();X.ellipse(-30,-170,56,14,-.3,0,7);X.fill()}};

// ---------- субтитры ----------
let D=null; // данные голоса: words [{w,a,b,who}], env {M,S,A}, vo
function envAt(w,t){if(!D)return 0;const e=D.env[w];if(!e)return 0;const f=t*30,i=Math.floor(f),u=f-i;return lerp(e[i]||0,e[i+1]||0,u)}
function talk(w,t){return cl(envAt(w,t)*2.4)}
function captions(t,y,opt={}){if(!D)return;
  // текущая фраза: ищем chunk, который идёт
  const ch=D.chunks.find(c=>t>=c.a-.08&&t<=c.b+.35);if(!ch)return;
  const a=win(t,ch.a-.08,ch.b+.35,.12,.18);X.save();X.globalAlpha=a;
  X.font='900 74px IDB';X.textAlign='left';X.textBaseline='middle';
  const words=ch.w.map(w=>Object.assign({},w,{w:w.w.replace(/ЙОМП/g,'YOMP').replace(/Йомпикс/g,'Yompix')})),sp=34;let widths=words.map(w=>X.measureText(w.w.toUpperCase()).width);
  // в две строки, если длинно
  const max=920;let lines=[[]],lw=[0];words.forEach((w,i)=>{const L=lines.length-1;if(lw[L]+widths[i]>max&&lines[L].length){lines.push([]);lw.push(0)}lines[lines.length-1].push(i);lw[lines.length-1]+=widths[i]+sp});
  const col={M:'#ffd166',S:'#ff8fc7',A:'#ff6b5a'}[ch.who]||'#fff';
  lines.forEach((ln,li)=>{let x=W/2-(lw[li]-sp)/2;const yy=y+(li-(lines.length-1)/2)*92;
    ln.forEach(i=>{const w=words[i],on=t>=w.a-.04,pop=on?1+.14*(1-eo(ramp(t,w.a-.04,w.a+.12))):1;
      X.save();X.translate(x+widths[i]/2,yy);X.scale(pop,pop);X.lineJoin='round';X.lineWidth=16;X.strokeStyle='rgba(10,8,14,.92)';X.strokeText(w.w.toUpperCase(),-widths[i]/2,0);
      X.fillStyle=on?(t<=w.b+.05?col:'#ffffff'):'rgba(255,255,255,.55)';X.fillText(w.w.toUpperCase(),-widths[i]/2,0);X.restore();x+=widths[i]+sp})});
  X.restore()}
// подпись «кто говорит за кадром»
function offLabel(t,txt,x,y,a){if(a<=0)return;X.save();X.globalAlpha=a;X.font='800 40px IDBo';X.textAlign='center';X.textBaseline='middle';const w=X.measureText(txt).width+60;X.fillStyle='rgba(15,12,20,.85)';rr(x-w/2,y-36,w,72,36);X.fill();X.fillStyle='#fff';X.fillText(txt,x,y);X.restore()}
function grain(t,a){X.save();for(let i=0;i<260;i++){const h=hash(i*7.3+Math.floor(t*24)*13.1);X.fillStyle=`rgba(255,255,255,${a*hash(i+Math.floor(t*24))})`;X.fillRect(hash(i+h)*W,hash(i*3+h)*H,2,2)}X.restore()}
function vignette(a=.6,r0=520){const g=X.createRadialGradient(W/2,H/2,r0,W/2,H/2,1250);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(1,`rgba(0,0,0,${a})`);X.fillStyle=g;X.fillRect(0,0,W,H)}
// искры / конфетти
function burst(x,y,t,t0,n=26,col=['#ffd166','#ff8fc7','#8fd3ff','#9fe870'],spd=520,life=1.1,grav=900){const u=t-t0;if(u<0||u>life)return;
  for(let i=0;i<n;i++){const a=hash(i*3.3+t0)*Math.PI*2,v=spd*(.4+.6*hash(i*5.1+t0));const px=x+Math.cos(a)*v*u,py=y+Math.sin(a)*v*u+grav*u*u*.5;
    X.save();X.globalAlpha=1-u/life;X.translate(px,py);X.rotate(u*8+i);X.fillStyle=col[i%col.length];
    if(i%3===0){X.beginPath();for(let k=0;k<10;k++){const aa=k*Math.PI/5,r=k%2?6:15;X.lineTo(Math.cos(aa)*r,Math.sin(aa)*r)}X.fill()}else X.fillRect(-8,-4,16,8);X.restore()}}
