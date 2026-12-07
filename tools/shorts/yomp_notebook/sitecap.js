// Запись настоящего сайта yompix.github.io/studio (раздел «Авторам») для ролика. API подменяется — на сервер ничего не уходит.
const {chromium}=require('playwright'),fs=require('fs');
const OUT=__dirname+'/site/',BASE=process.env.BASE||'http://localhost:8790/studio/';
const COVER=fs.readFileSync(OUT+'cover.jpg');
const G={id:'u-karakul1',title:'Каракуля',kind:'games',genres:['platformer'],short:'Человечек из тетрадки прыгает по клеточкам. Не упади в кляксу!',about:'Игра, которую я нарисовал в пятом классе.',feats:[],how:'',plat:['web'],play:'https://example.com/karakulya',links:[],langs:['ru'],price:0,version:'1.0',cover:'karakulya01',shots:[],dev:'Миша',devSeed:'misha',ts:Date.now()};
let live=false,dev=null;
(async()=>{
const b=await chromium.launch();
const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:3,isMobile:true,hasTouch:true,locale:'ru-RU',timezoneId:'Europe/Moscow'});
await ctx.addInitScript(()=>{try{localStorage.setItem('yg_lang','ru');localStorage.setItem('yg_acc',JSON.stringify({id:'MishaDemo_01',key:'demo'}));localStorage.removeItem('yg_ugc')}catch(e){};document.addEventListener('DOMContentLoaded',()=>{const st=document.createElement('style');st.textContent='html,body{scroll-behavior:auto!important}#toast{visibility:hidden}';document.head.appendChild(st)})});
await ctx.route('https://office-dreams-production.up.railway.app/**',async r=>{
  const u=new URL(r.request().url()),p=u.pathname.replace('/api/site/',''),m=r.request().method();
  const J=o=>r.fulfill({status:200,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:JSON.stringify(o)});
  if(m==='OPTIONS')return r.fulfill({status:204,headers:{'access-control-allow-origin':'*','access-control-allow-headers':'*','access-control-allow-methods':'*'}});
  if(p.startsWith('img/'))return r.fulfill({status:200,contentType:'image/jpeg',headers:{'access-control-allow-origin':'*'},body:COVER});
  if(p==='img')return J({ok:true,id:'karakulya01'});
  if(p==='games')return J({ok:true,games:live?[G]:[]});
  if(p==='mygames')return J({ok:true,games:live?[{id:G.id,state:'live',live:true,draft:G,stats:{views:0,wish:0,up:0,down:0}}]:[],dev,can:true,money:null});
  if(p==='dev'){dev={name:'Миша',about:'',site:''};return J({ok:true,dev})}
  if(p.startsWith('mygame')){live=true;return J({ok:true,game:{id:G.id,state:'live',live:true,draft:G,stats:{views:0,wish:0,up:0,down:0}}})}
  if(p==='me')return J({ok:true,data:{},bal:0,items:[],equip:{},tg:false});
  return J({ok:false});
});
const pg=await ctx.newPage();pg.on('pageerror',e=>console.log('PAGEERR',e.message));
const shot=async n=>{await pg.waitForTimeout(500);await pg.screenshot({path:OUT+n+'.jpg',type:'jpeg',quality:90});console.log('shot',n)};
await pg.goto(BASE);await pg.waitForTimeout(2500);
await shot('c0');await pg.addStyleTag({content:'#toast{visibility:hidden!important}'}).catch(()=>{});
await pg.goto(BASE+'#publish');await pg.addStyleTag({content:'#toast{visibility:hidden!important}'});await pg.waitForTimeout(1500);await pg.evaluate(()=>scrollTo(0,0));
await shot('c1a');
const nm=pg.locator('#dvform input[name=name]');await nm.scrollIntoViewIfNeeded();await pg.evaluate(()=>scrollBy(0,-120));
await nm.fill('Миша');await pg.locator('#dvform textarea[name=about]').fill('Делаю игры по ночам 🌙');await pg.waitForTimeout(300);await pg.evaluate(()=>{const b=document.querySelector('[data-dvsave]').getBoundingClientRect();scrollBy(0,b.bottom-innerHeight*.86)});
await pg.waitForTimeout(500);const dvb=await pg.locator('[data-dvsave]').boundingBox();await shot('c1b');await pg.addStyleTag({content:'#toast{visibility:visible!important}'});
await pg.click('[data-dvsave]');await pg.waitForTimeout(1200);await pg.evaluate(()=>scrollTo(0,0));
const nb=await pg.locator('.dv-new [data-pbnew="games"]').boundingBox();await shot('c2');
await pg.click('.dv-new [data-pbnew="games"]');await pg.waitForTimeout(800);await pg.evaluate(()=>scrollTo(0,0));
const f=n=>pg.locator('#pbform [name='+n+']');
await f('title').fill('Каракуля');await f('short').fill(G.short);await f('about').fill(G.about);
await pg.waitForTimeout(400);await shot('c3a');
await pg.setInputFiles('#pbform [data-pbimg=cover]',OUT+'cover.jpg');await pg.waitForTimeout(2000);
const cv=pg.locator('#pbform .pb-img').first();await cv.scrollIntoViewIfNeeded();await pg.evaluate(()=>scrollBy(0,150));
await shot('c3b');
await pg.locator('#pbform [data-pblu="0"]').fill('https://example.com/karakulya').catch(()=>{});
await pg.locator('#pbform input[name=agree]').check();
const sb=pg.locator('[data-pbsend]');await sb.scrollIntoViewIfNeeded();await pg.evaluate(()=>scrollBy(0,200));
await shot('c3c');
await pg.waitForTimeout(300);const bb=await sb.boundingBox();
await sb.click();await pg.waitForTimeout(900);
await shot('c4');
await pg.goto(BASE+'#projects');await pg.waitForTimeout(2500);
console.log('tiles',await pg.evaluate(()=>[...document.querySelectorAll('[data-open]')].map(e=>e.dataset.open+(e.offsetParent?'':'(h)')).join(' ')));const card=pg.locator('[data-open="u-karakul1"]').first();
await card.scrollIntoViewIfNeeded().catch(()=>{});await pg.evaluate(()=>{const b=document.querySelector('[data-open="u-karakul1"]').getBoundingClientRect();scrollBy(0,b.top-innerHeight*.2)});await pg.waitForTimeout(600);
const cb=await card.boundingBox().catch(()=>null);
await shot('c5');
const fr=o=>o&&{x:+(o.x/390).toFixed(3),y:+(o.y/844).toFixed(3),w:+(o.width/390).toFixed(3),h:+(o.height/844).toFixed(3)};
fs.writeFileSync(OUT+'card.json',JSON.stringify({card:fr(cb),send:fr(bb),dvsave:fr(dvb),pbnew:fr(nb)}));console.log(fs.readFileSync(OUT+'card.json','utf8'));
await b.close()})();
