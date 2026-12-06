const { chromium } = require('playwright'); const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});
p.on('pageerror',e=>console.log('ERR',e.message));
await p.addInitScript(d=>{window.__D=d;window.EN=1},JSON.parse(fs.readFileSync(__dirname+'/data.json','utf8')));
await p.goto('file://'+__dirname+'/comp.html');await p.evaluate(()=>window.ready);await p.evaluate(()=>window.poster());
await p.screenshot({path:process.argv[2],type:'jpeg',quality:88});await b.close()})();
