// Renders L1 mocks: node shot.js [names...]  (no names = every *.html here). Writes <name>.png at 1280x800.
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1280,height:800},deviceScaleFactor:1});
let names=process.argv.slice(2);if(!names.length)names=fs.readdirSync(__dirname).filter(f=>f.endsWith('.html')).map(f=>f.slice(0,-5));
for(const f of names){await p.goto('file://'+__dirname+'/'+f+'.html');await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);
await p.screenshot({path:__dirname+'/out/'+f+'.png'});console.log(f);}
await b.close();})();
