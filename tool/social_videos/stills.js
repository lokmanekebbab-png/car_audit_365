const {chromium}=require('playwright');const fs=require('fs');
const S=JSON.parse(fs.readFileSync('timeline.json'));
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});
p.on('pageerror',e=>console.log('PAGEERR',e.message));p.on('console',m=>console.log(m.text()));
await p.goto('http://127.0.0.1:8777/index.html');await p.evaluate(()=>window.ready());
fs.mkdirSync('stills',{recursive:true});
for(const v of S){await p.evaluate(v=>window.setup(v),v);
 for(const [i,s] of v.tl.entries()){const t=s.start+Math.min(2.6,(s.end-s.start)-0.3);const d=await p.evaluate(t=>window.renderAt(t),t);fs.writeFileSync(`stills/${v.id}_${i}.jpg`,Buffer.from(d.slice(23),'base64'));}}
await b.close();})();
