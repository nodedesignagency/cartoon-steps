/* What happens, as a function of time. No drawing here, so it can go into the app's Swift engine as it is.
   Everything is in the phone's points (393 by 852), y down. */
const K=.2745, LEAN=5*Math.PI/180, ROOT=[168,12], HZ=240, FPS=60, LONG=12.4;
const lerp=(a,b,t)=>a+(b-a)*t, clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)), ease=t=>1-Math.pow(1-clamp(t),3), smooth=t=>{t=clamp(t);return t*t*(3-2*t)};
const place=(x,y)=>{x=(x-600.5)*K;y*=K;return[ROOT[0]+x*Math.cos(LEAN)-y*Math.sin(LEAN),ROOT[1]+x*Math.sin(LEAN)+y*Math.cos(LEAN)]};
const rot=(v,a)=>[v[0]*Math.cos(a)-v[1]*Math.sin(a),v[0]*Math.sin(a)+v[1]*Math.cos(a)];
const bones=RIG.bones.map(b=>{const a=place(...b.a),e=place(...b.b),d=[e[0]-a[0],e[1]-a[1]],l=Math.hypot(...d);return{...b,a,e,d:[d[0]/l,d[1]/l],l}});
const ix=Object.fromEntries(bones.map((b,i)=>[b.name,i]));

/* When. */
const T={grab:1.75, one:[1.95,3.2], two:[4.55,6.0], three:[7.25,9.3], letGo:9.9,
  ticket:2.86, pizza:5.36, taxi:8.42};

/* Where each thing sits in his pockets, in the drawing's pixels, and how it's turned. */
const ITEM={ticket:{c:[424,1300],r:-.21,k:K},pizza:{c:[482.5,1237.5],r:0,k:K},taxi:{c:[PARTS.taxi.x,PARTS.taxi.y],r:.131,k:K/3}};

/* The finger: how far it has dragged the fist. */
function finger(t){
  const env=([a,b],i=.16,o=.22)=>smooth((t-a)/i)*(1-smooth((t-b+o)/o));
  let x=0,y=0; const s=(w,A,f,p=0)=>env(w)*A*Math.sin(2*Math.PI*f*(t-w[0])+p);
  const held=smooth((t-T.grab)/.3)*(1-smooth((t-T.letGo)/.22));
  x+=s(T.one,40,2.0); y+=env(T.one)*7*Math.sin(2*Math.PI*4*(t-T.one[0]));
  x+=s(T.two,54,2.07); y+=env(T.two)*10*Math.sin(2*Math.PI*4.14*(t-T.two[0]));
  x+=s(T.three,46,1.95); y+=s(T.three,17,2.9,-1.2)+env(T.three)*9;
  return[x-held*6,y+held*13,held];
}
/* Every limb follows the one above it, late, and overshoots. A line of springs, so it always comes to rest.
   limb: how fast it answers (rad/s), how soon it stops, how much of the limb above it takes on, how much a jolt sideways and a jolt down throw it, how far it can go. */
const LIMB={shin:[10,.32,0,.0040,0,.6],thigh:[23,.48,.95,.0011,0,.6],hips:[23,.48,.95,.0004,0,.6],belly:[19,.46,.95,0,0,.62],chest:[19,.44,.95,0,0,.66],
  head:[14,.34,.95,0,.0004,.8],hair:[11.5,.24,1,0,.0009,1.15],thigh2:[15,.24,1,.0006,.0016,.5],shin2:[13,.2,1,0,-.0016,.7],foot:[17,.18,1,0,.0012,.7],
  upperL:[13,.27,.95,0,.0007,.85],foreL:[13.5,.23,1,0,-.0006,1.05],handL:[14,.2,1,0,.0009,1.2]};
const SWING=[4.7,.15,.0009];                             // and all of him swings, slower, from the fist

function play(){
  const n=bones.length, S=bones.map(()=>({f:0,w:0,g:0,s:1,v:0,p:[0,0]})), frames=[];
  const at=(i,p)=>{const b=bones[i],s=S[i],r=[p[0]-b.a[0],p[1]-b.a[1]],k=(r[0]*b.d[0]+r[1]*b.d[1])*(s.s-1);const q=rot([r[0]+b.d[0]*k,r[1]+b.d[1]*k],s.f);return[s.p[0]+q[0],s.p[1]+q[1]]};
  bones.forEach((b,i)=>{S[i].p=[...b.a]});
  const spring={x:0,y:0,vx:0,vy:0}, swing={f:0,w:0}, jolt=[0,0]; let vLast=[0,0];
  const fist=bones[ix.fist], wristRest=bones[ix.handR].a, up=bones[ix.upperR], fo=bones[ix.foreR], ha=bones[ix.handR];
  const W={p:[...wristRest],v:[0,0]}; let freeArm=0, pocketLast=null;
  const marks={}, dt=1/HZ, N=Math.round(LONG*HZ);
  for(let k=0;k<=N;k++){
    const t=k*dt, g=finger(t);
    // the fist is on the finger, but it has weight
    const st=g[2]>.02?1500:260, da=g[2]>.02?62:15;
    spring.vx+=((g[0]-spring.x)*st-spring.vx*da)*dt; spring.vy+=((g[1]-spring.y)*st-spring.vy*da)*dt; spring.x+=spring.vx*dt; spring.y+=spring.vy*dt;
    jolt[0]=lerp(jolt[0],(spring.vx-vLast[0])/dt,.3); jolt[1]=lerp(jolt[1],(spring.vy-vLast[1])/dt,.3); vLast=[spring.vx,spring.vy];
    const F=[fist.a[0]+spring.x,fist.a[1]+spring.y];
    // the arm comes out of the island, wherever along it is nearest
    const slot=[clamp(fist.a[0]+(F[0]-fist.a[0])*.7,170,232),36], ab=bones[0];
    { const dx=F[0]-slot[0],dy=F[1]-slot[1],l=Math.hypot(dx,dy),R=[fist.a[0]-ab.a[0],fist.a[1]-ab.a[1]],A=[slot[0]-dx/l*88,slot[1]-dy/l*88]; S[0].p=A; S[0].f=Math.atan2(dy,dx)-Math.atan2(R[1],R[0]); S[0].s=(l+88)/Math.hypot(...R); }
    { const s=S[1],lean=S[ix.shin].f*.34+S[0].f*.5; s.w+=((lean-s.f)*900-s.w*50)*dt; s.f+=s.w*dt; s.p=F; }
    swing.w+=(-SWING[0]*SWING[0]*swing.f-2*SWING[1]*SWING[0]*swing.w+SWING[2]*jolt[0])*dt; swing.f+=swing.w*dt;
    for(let i=2;i<n;i++){ const b=bones[i],s=S[i],L=LIMB[b.name]; s.p=at(b.parent,b.a); if(!L)continue;
      const par=S[b.parent], calm=.017*Math.sin(t*2.05-i*.33), to=(i==2?swing.f:L[2]*par.f)+calm*(i==2?1:.35);
      s.w+=(L[0]*L[0]*(to-s.g)-2*L[1]*L[0]*s.w+L[3]*jolt[0]+L[4]*jolt[1])*dt; s.g+=s.w*dt; s.f=L[5]*Math.tanh(s.g/L[5]);
      s.v+=(520*(1-s.s)-12*s.v-.0021*jolt[1])*dt; s.s=clamp(s.s+s.v*dt,.92,1.11);       // he's rubber: a jolt along him stretches him
    }
    // the hand on the pocket. it's glued there until the taxi goes; then it flies, and comes back to feel for it
    const pocket=at(ix.hips,wristRest), pv=pocketLast?[(pocket[0]-pocketLast[0])/dt,(pocket[1]-pocketLast[1])/dt]:[0,0]; pocketLast=pocket;
    const loose=smooth((t-T.taxi)/.05)*(1-smooth((t-T.taxi-1.35)/.55)); freeArm=loose;
    if(Math.abs(t-T.taxi)<dt/2){W.v=[pv[0]*.6+420,pv[1]*.4-520]}
    if(loose<.001&&t<T.taxi){W.p=[...pocket];W.v=[...pv]}
    else{ const sh=at(up.parent,up.a), kk=lerp(420,9,loose), cc=lerp(34,2.4,loose);
      const out=[sh[0]+88,sh[1]-10];                                  // where a loose arm wants to be: out to the side, clear of the number
      const aim=[lerp(pocket[0],out[0],loose),lerp(pocket[1],out[1],loose)];
      W.v[0]+=((aim[0]-W.p[0])*kk*(1+loose*3)-(W.v[0]-pv[0]*(1-loose))*cc)*dt; W.v[1]+=((aim[1]-W.p[1])*kk*(1+loose*3)-(W.v[1]-pv[1]*(1-loose))*cc)*dt;
      W.p[0]+=W.v[0]*dt; W.p[1]+=W.v[1]*dt }
    { const sh=at(up.parent,up.a), l1=up.l, l2=Math.hypot(ha.a[0]-fo.a[0],ha.a[1]-fo.a[1]); let dx=W.p[0]-sh[0],dy=W.p[1]-sh[1],d=Math.hypot(dx,dy);
      const st2=Math.max(1,d/((l1+l2)*.985)), near=Math.min(1,d/38), a1=l1*st2,a2=l2*st2, D=clamp(d,Math.abs(a1-a2)+1,(a1+a2)*.999);
      const base=Math.atan2(dy,dx), c=Math.acos(clamp((a1*a1+D*D-a2*a2)/(2*a1*D),-1,1)); const e=[sh[0]+Math.cos(base+c)*a1,sh[1]+Math.sin(base+c)*a1];
      const near2=(x,y)=>{while(x-y>Math.PI)x-=2*Math.PI;while(x-y<-Math.PI)x+=2*Math.PI;return x};
      const U=S[ix.upperR],R=S[ix.foreR],Hn=S[ix.handR]; U.p=sh; R.p=e; Hn.p=[W.p[0],W.p[1]];
      U.f=near2(Math.atan2(e[1]-sh[1],e[0]-sh[0])-Math.atan2(fo.a[1]-up.a[1],fo.a[0]-up.a[0]),U.f); U.s=Math.hypot(e[0]-sh[0],e[1]-sh[1])/Math.hypot(fo.a[0]-up.a[0],fo.a[1]-up.a[1]);
      R.f=near2(Math.atan2(W.p[1]-e[1],W.p[0]-e[0])-Math.atan2(ha.a[1]-fo.a[1],ha.a[0]-fo.a[0]),R.f); R.s=Math.hypot(W.p[1]-e[1],W.p[0]-e[0])/l2;
      const want=lerp(S[ix.hips].f,near2(R.f,S[ix.hips].f),clamp(loose*1.2)); Hn.w+=((want-Hn.f)*lerp(2600,240,loose)-Hn.w*lerp(90,13,loose))*dt; Hn.f+=Hn.w*dt; }
    for(const m of ['ticket','pizza','taxi'])if(!marks[m]&&t>=T[m]){marks[m]={p:at(ix.hips,place(...ITEM[m].c)),f:S[ix.hips].f+LEAN+ITEM[m].r}}
    if(k%(HZ/FPS)==0)frames.push({t,b:S.map(s=>({p:[...s.p],f:s.f,s:s.s})),fist:F,finger:g,head:at(ix.head,bones[ix.head].e),mouth:at(ix.head,place(708,1948)),hipF:S[ix.hips].f,ticket:at(ix.hips,place(...ITEM.ticket.c)),taxi:at(ix.hips,place(...ITEM.taxi.c)),loose:freeArm});
  }
  return{frames,marks};
}
const {frames:FRAMES,marks:MARKS}=play();

/* What falls. Each is thrown so that it lands where the pile is, then bounces twice and stops. */
function thrown(m,{x,y,up,g=1500,spin,end,hop=.2,slide=14}){
  const p=m.p, T1=(up+Math.sqrt(up*up+2*g*Math.max(1,y-p[1])))/g, vx=(x-p[0])/T1, h1=up*0+Math.sqrt(2*g*(y-p[1]))*hop, T2=2*h1/g, h2=h1*.36, T3=2*h2/g;
  const n=Math.round((m.f+spin-end)/(2*Math.PI))*2*Math.PI+end;     // comes round to lie the way it should
  return{land:T1,at(s){ if(s<T1){const q=s/T1;return{x:p[0]+vx*s,y:p[1]-up*s+g*s*s/2,f:m.f+(n-m.f)*q*.93,hit:0}}
    let r=s-T1,xx=x+slide*(1-Math.exp(-r*4.5)),yy=y; if(r<T2)yy=y-h1*r+g*r*r/2; else if(r<T2+T3){const u=r-T2;yy=y-h2*u+g*u*u/2}
    const lift=r<T2?Math.sin(r/T2*Math.PI):0; return{x:xx,y:yy,f:lerp(m.f+(n-m.f)*.93,n,ease(r/(T2+T3+.02)))-lift*.05,hit:r<.42?Math.exp(-r*11)*Math.cos(r*30):0}}};
}
const FALL={ticket:thrown(MARKS.ticket,{x:214,y:742,up:330,g:1050,spin:7.2,end:.9,hop:.1,slide:8}),
  pizza:thrown(MARKS.pizza,{x:262,y:746,up:330,spin:7.4,end:1.25,hop:.13,slide:9}),
  taxi:thrown(MARKS.taxi,{x:318,y:734,up:300,spin:6.4,end:.0,hop:.3,slide:22})};
const rnd=s=>{const x=Math.sin(s*127.1)*43758.5453;return x-Math.floor(x)};
const COINS=[];
for(const [m,n,c0,c1] of [['ticket',4,170,300],['pizza',4,190,350],['taxi',7,176,374]])for(let i=0;i<n;i++){const r=k=>rnd(COINS.length*7.3+k);
  const from={p:[MARKS[m].p[0]+(r(1)-.5)*16,MARKS[m].p[1]+(r(2)-.5)*10],f:r(3)*3};
  COINS.push({kind:r(4)>.5?'coin-a':'coin-b',t:T[m]+.02+i*.045+r(5)*.03,move:thrown(from,{x:lerp(c0,c1,(i+.25+r(6)*.5)/n),y:717+r(7)*44,up:220+r(8)*260,spin:(r(9)-.5)*24,end:(r(10)>.5?1:-1)*(1.25+r(11)*.3)+.3,hop:.32+r(12)*.14,slide:(r(13)-.4)*26})})}

const LANDS={ticket:T.ticket+FALL.ticket.land,pizza:T.pizza+FALL.pizza.land,taxi:T.taxi+FALL.taxi.land};
/* The number, the list and the words. */
function bill(t){
  const steps=[[LANDS.ticket,42,28],[LANDS.pizza,28,16],[LANDS.taxi,16,0]]; let v=42,b=0;
  for(const [at,a,z] of steps){if(t>=at){v=Math.round(lerp(a,z,ease((t-at)/.42)));const r=t-at;b=r<.6?Math.exp(-r*9)*Math.cos(r*26):0}}
  return{v,bump:b,struck:[LANDS.ticket,LANDS.pizza,LANDS.taxi].map(a=>smooth((t-a-.06)/.24)),done:t-LANDS.taxi-.75};
}
/* His face: whistling, until you start. */
const hard=[[T.one[0]+.1,T.one[1]+.32],[T.two[0]+.08,T.two[1]+.34],[T.three[0]+.08,T.three[1]+.75]], blinks=[.62,3.95,6.72,10.75,11.0];
const mood=t=>hard.some(([a,b])=>t>a&&t<b)?'shock':blinks.some(b=>t>b&&t<b+.12)?'blink':'calm';
const NOTES=[.18,.95,3.72,6.42].map((t,i)=>({t,i}));
if(typeof module!='undefined')module.exports={T,LANDS,FRAMES};
