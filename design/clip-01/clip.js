// node clip.js            the whole clip, as shake.mp4
// node clip.js 2.4 5.5    those moments, side by side, as build/look.png (add -big for one at full size)
const {chromium}=require('playwright'),{execFileSync}=require('child_process'),fs=require('fs');(async()=>{const d=__dirname+'/',B=d+'build/',big=process.argv.includes('-big'),at=process.argv.slice(2).filter(x=>x!='-big').map(Number);
const b=await chromium.launch({args:['--allow-file-access-from-files','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const page=async()=>{const p=await b.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>console.log('page:',e.message||e));p.on('console',m=>m.type()=='error'&&console.log('page:',m.text()));await p.goto('file://'+d+'clip.html');await p.evaluate(()=>ready);return p};
const shot=async(p,t,f)=>{await p.evaluate(async t=>{draw(t);await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))},t);await p.screenshot({path:f,type:'jpeg',quality:95})};
if(at.length){const p=await page(),fs_=[];for(const [i,t] of at.entries()){const f=`${B}m${i}.jpg`;await shot(p,t,f);fs_.push(f)}
  const per=Math.min(at.length,big?1:6),rows=Math.ceil(fs_.length/per);execFileSync('ffmpeg',['-v','error','-y','-i',B+'m%d.jpg','-vf',`crop=841:1777:119:71,scale=${big?841:320}:-1,tile=${per}x${rows}`,'-frames:v','1',B+'look.png'])}
else{const L=await (await page()).evaluate(()=>[LONG,FPS]),n=Math.round(L[0]*L[1]),N=4,D=B+'clip/';fs.rmSync(D,{recursive:true,force:true});fs.mkdirSync(D);
  await Promise.all([...Array(N).keys()].map(async w=>{const p=await page();for(let i=w;i<n;i+=N)await shot(p,i/L[1],D+String(i).padStart(4,'0')+'.jpg')}));
  execFileSync('ffmpeg',['-v','error','-y','-framerate','60','-i',D+'%04d.jpg','-c:v','libx264','-crf','20','-preset','medium','-pix_fmt','yuv420p','-movflags','+faststart',d+'shake.mp4'])}
await b.close()})()
