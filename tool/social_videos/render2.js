const {chromium}=require('playwright');const fs=require('fs');
const S=JSON.parse(fs.readFileSync(process.argv[2]));const ids=process.argv[3]?process.argv[3].split(','):null;const FPS=30;
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});
await p.goto('http://127.0.0.1:8777/index.html');await p.evaluate(()=>window.ready());
for(const v of S){if(ids&&!ids.includes(v.id))continue;const dir=`frames/${v.id}`;fs.mkdirSync(dir,{recursive:true});
 await p.evaluate(v=>window.setup(v),v);const N=Math.ceil(v.total*FPS);
 for(let f=0;f<N;f++){const d=await p.evaluate(t=>window.renderAt(t),f/FPS);fs.writeFileSync(`${dir}/${String(f).padStart(5,'0')}.jpg`,Buffer.from(d.slice(23),'base64'));}
 console.log('done',v.id,N);}
await b.close();})();
