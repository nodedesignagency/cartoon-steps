// node tools/preview/render.js          every frame, as previews/demo.mp4
// node tools/preview/render.js look     the frames side by side, as build/look.png (add big for one at full size)
const {chromium}=require('playwright'),{execFileSync}=require('child_process'),fs=require('fs');(async()=>{const R=require('path').resolve(__dirname,'../..')+'/',look=process.argv[2]=='look',big=process.argv[3]=='big';
const b=await chromium.launch({args:['--allow-file-access-from-files','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const page=async()=>{const p=await b.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>{console.log('page:',e.message||e);process.exitCode=1});p.on('console',m=>m.type()=='error'&&console.log('page:',m.text()));await p.goto('file://'+__dirname+'/preview.html');return[p,await p.evaluate(()=>ready)]};
const shot=async(p,i,f)=>{await p.evaluate(async i=>{draw(i);await Promise.all([...document.images].map(x=>x.complete||x.decode()));await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))},i);await p.screenshot({path:f,type:'jpeg',quality:95})};
const D=R+'build/clip/';fs.rmSync(D,{recursive:true,force:true});fs.mkdirSync(D,{recursive:true});
const N=4,name=i=>D+String(i).padStart(5,'0')+'.jpg';let n;await Promise.all([...Array(look?1:N).keys()].map(async w=>{const [p,c]=await page();n=c;for(let i=w;i<c;i+=look?1:N)await shot(p,i,name(i))}));
if(look){const per=big?Math.min(n,3):Math.min(n,8);execFileSync('ffmpeg',['-v','error','-y','-i',D+'%05d.jpg','-vf',`crop=841:1777:119:71,scale=${big?660:246}:-1,tile=${per}x${Math.ceil(n/per)}`,'-frames:v','1',R+'build/look.png'])}
else execFileSync('ffmpeg',['-v','error','-y','-framerate','60','-i',D+'%05d.jpg','-c:v','libx264','-crf','20','-preset','medium','-pix_fmt','yuv420p','-movflags','+faststart',R+'previews/demo.mp4']);await b.close()})()
