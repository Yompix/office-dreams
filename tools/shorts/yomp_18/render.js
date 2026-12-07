// node render.js keys OUTDIR t1,t2,…  |  node render.js all OUTDIR FROM TO  (кадры 30 к/с)
const {chromium}=require('playwright');const fs=require('fs'),path=require('path');
(async()=>{const [,,mode,out,a,b]=process.argv;fs.mkdirSync(out,{recursive:true});
const br=await chromium.launch({args:['--allow-file-access-from-files']});const p=await br.newPage({viewport:{width:1080,height:1920}});
p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()==='error')console.log('console:',m.text())});
let D=null;try{D=JSON.parse(fs.readFileSync(path.join(__dirname,'data.json')))}catch(e){}let card=null;try{card=JSON.parse(fs.readFileSync(path.join(__dirname,'site/card.json')))}catch(e){}
await p.addInitScript(([d,c])=>{window.__D=d;window.__CARD=c},[D,card]);
await p.goto('file://'+path.join(__dirname,'comp.html'));await p.evaluate(()=>window.ready);
const shot=async(t,f)=>{await p.evaluate(t=>window.renderAt(t),t);const buf=await p.$eval('#c',c=>c.toDataURL('image/jpeg',.93));fs.writeFileSync(f,Buffer.from(buf.split(',')[1],'base64'))};
if(mode==='keys'){for(const t of a.split(',').map(Number))await shot(t,path.join(out,'k_'+t.toFixed(2)+'.jpg'))}
else{for(let f=+a;f<+b;f++)await shot(f/30,path.join(out,String(f).padStart(4,'0')+'.jpg'))}
await br.close()})();
