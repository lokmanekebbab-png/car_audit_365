const {chromium}=require('playwright');const fs=require('fs');
const S=JSON.parse(fs.readFileSync('/tmp/edu/timeline.json'));const FPS=24;
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:720,height:1280}});
p.on('pageerror',e=>console.log('PAGEERR',e.message));
await p.goto('http://127.0.0.1:8766/index.html');await p.evaluate(()=>window.ready());
const only=process.argv[2];
for(const v of S){ if(only&&v.id!==only)continue;
 const dir=`/tmp/edu/frames/${v.id}`;fs.mkdirSync(dir,{recursive:true});
 await p.evaluate(([v,tl])=>window.setup(v,tl),[{id:v.id,title:v.title,subtitle:v.subtitle,n:v.n},v.tl]);
 const N=Math.ceil(v.total*FPS);
 for(let f=0;f<N;f++){const d=await p.evaluate(t=>window.renderAt(t),f/FPS);fs.writeFileSync(`${dir}/${String(f).padStart(5,'0')}.jpg`,Buffer.from(d.slice(23),'base64'));}
 console.log(v.id,N);
 // aperçu affiche
 const d=await p.evaluate(t=>window.renderAt(t),v.tl[1].start+2);fs.writeFileSync(`/tmp/edu/out/${v.id}.jpg`,Buffer.from(d.slice(23),'base64'));
}
await b.close();})();
