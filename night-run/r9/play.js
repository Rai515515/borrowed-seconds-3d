'use strict';
const $=id=>document.getElementById(id),put=(id,s)=>{if($(id).textContent!==s)$(id).textContent=s},show=(id,b)=>$(id).hidden=!b;
const clamp=(x,l,h)=>Math.max(l,Math.min(x,h)),dist=(a,b)=>Math.hypot(b.x-a.x,b.z-a.z),ang=(a,b)=>Math.atan2(b.x-a.x,b.z-a.z),PI=Math.PI;
let state='boot',paused=false,job=0,stage=0,phase,elapsed=0,age=0,sim=0,freeze=0,quake=0,redFlash=0,slow=0,perfect=0,cleared=0,camX=0,camZ=0,camFar=11;
let player,foes=[],shots=[],effects=[],objects=[],gates=[],pool=[],tally,checkpoint,film=[],part=0,afterFilm,tipLife=0,alertLife=0,primary,hideTime=0,autoTime=0,loanLock=false;
let mobile=navigator.maxTouchPoints>0,stickId=null,stickX=0,stickZ=0,ox,oy,held={},pressed={},taps={},metrics=false,muted=false,lite=false,assist=false;
const saveKey='bs3d_nightrun_09';
let save={open:0,record:{},at:null};
try{save=JSON.parse(localStorage.getItem(saveKey))||save;muted=!!save.muted;lite=!!save.lite;assist=!!save.assist}catch{}
function store(){try{Object.assign(save,{muted,lite,assist});localStorage.setItem(saveKey,JSON.stringify(save))}catch{put('foot','Storage unavailable • this tab only')}}
const touch=()=>document.body.classList.toggle('mobile',mobile);
touch();
let ac,bus,noiseBuf,music=new Audio();music.loop=true;music.preload='none';
function audio(){
 try{
 if(navigator.audioSession)try{navigator.audioSession.type='playback'}catch{}
 if(!ac){ac=new (window.AudioContext||window.webkitAudioContext)();bus=ac.createGain();bus.connect(ac.destination);noiseBuf=ac.createBuffer(1,ac.sampleRate*.35,ac.sampleRate);let a=noiseBuf.getChannelData(0);for(let i=0;i<a.length;i++)a[i]=Math.random()*2-1}
 ac.resume().catch(()=>{});bus.gain.value=muted?0:.44;
 let src=['market','tide','row','tower'][Math.floor(job/3)]+'.m4a';
 if(!music.src.endsWith(src))music.src=src;
 music.volume=.54;music.muted=muted;if(!muted)music.play().catch(()=>{});
 }catch{}
}
function sfx(f,end,len,vol,type='sine'){
 if(!ac||muted)return;let now=ac.currentTime,g=ac.createGain(),node;
 g.gain.setValueAtTime(.001,now);g.gain.exponentialRampToValueAtTime(vol,now+.007);g.gain.exponentialRampToValueAtTime(.001,now+len);g.connect(bus);
 if(type==='noise'){node=ac.createBufferSource();node.buffer=noiseBuf;let b=ac.createBiquadFilter();b.type='bandpass';b.frequency.setValueAtTime(f,now);b.frequency.exponentialRampToValueAtTime(end,now+len);node.connect(b);b.connect(g)}
 else{node=ac.createOscillator();node.type=type;node.frequency.setValueAtTime(f,now);node.frequency.exponentialRampToValueAtTime(end,now+len);node.connect(g)}
 node.start();node.stop(now+len)
}
function ping(){sfx(1050,1180,.32,.21);sfx(2050,2150,.24,.09)}
function hitSound(heavy){sfx(heavy?154:236,43,heavy?.23:.14,.83,'triangle');sfx(4700,350,.17,.85,'noise');sfx(789,390,.13,.16)}
function resetInput(){held={};pressed={};taps={};stickX=stickZ=0;stickId=null;$('stick').style.cssText='';$('stick').firstElementChild.style.transform='';for(let b of document.querySelectorAll('[data-key]'))b.classList.remove('on')}
function down(k){held[k]=true;pressed[k]=.19}
window.addEventListener('keydown',e=>{
 if(e.repeat)return;let k=e.key.toLowerCase();if(k===' '||k.startsWith('arrow'))e.preventDefault();
 if(state==='film'){if(k==='escape')finishFilm();else if(k===' '||k==='enter'||k==='j')advance();return}
 if(k==='escape'){if(paused)resume();else if(state==='play')pause();return}
 if(k==='enter'&&state!=='play'){e.preventDefault();primary?.();return}
 if(state==='play'&&!paused){mobile=false;touch();down(k==='shift'?' ':k)}
});
window.addEventListener('keyup',e=>{let k=e.key.toLowerCase();held[k==='shift'?' ':k]=false});
window.addEventListener('contextmenu',e=>e.preventDefault());
window.addEventListener('blur',()=>{if(state==='play')pause();resetInput()});
document.addEventListener('visibilitychange',()=>{if(document.hidden){music.pause();if(state==='play')pause()}});
window.addEventListener('pointerdown',e=>{if(e.pointerType==='touch'){mobile=true;touch()}if(ac?.state==='suspended'&&!paused)audio()},{capture:true});
for(let b of document.querySelectorAll('[data-key]')){
 b.onpointerdown=e=>{e.preventDefault();b.setPointerCapture(e.pointerId);taps[e.pointerId]=b.dataset.key;down(b.dataset.key);b.classList.add('on')};
 b.onlostpointercapture=b.onpointerup=b.onpointercancel=e=>{let k=taps[e.pointerId];if(k){held[k]=false;delete taps[e.pointerId];b.classList.remove('on')}}
}
let pad=$('pad');
pad.onpointerdown=e=>{if(stickId!==null)return;pad.setPointerCapture(e.pointerId);let box=pad.getBoundingClientRect();stickId=e.pointerId;ox=e.clientX;oy=e.clientY;$('stick').style.cssText='left:'+(ox-box.left)+'px;top:'+(oy-box.top)+'px;transform:translate(-50%,-50%)'};
pad.onpointermove=e=>{if(e.pointerId!==stickId)return;let x=e.clientX-ox,z=e.clientY-oy,r=$('stick').offsetWidth*.37,d=Math.max(r,Math.hypot(x,z));stickX=x/d;stickZ=z/d;$('stick').firstElementChild.style.transform='translate('+stickX*r+'px,'+stickZ*r+'px)'};
pad.onpointerup=pad.onlostpointercapture=pad.onpointercancel=e=>{if(stickId===e.pointerId){stickId=null;stickX=stickZ=0;$('stick').style.cssText='';$('stick').firstElementChild.style.transform=''}};
function setScreen(name){state=name;for(let id of ['title','film','menu','hud'])show(id,id===name||id==='hud'&&name==='play');resetInput()}
function panel(tag,title,info,actions,grid=false){
 setScreen('menu');put('tag',tag);put('heading',title);put('detail',info);let box=$('actions');box.replaceChildren();box.className=grid?'grid':'';primary=actions[0][1];
 for(let [label,fn] of actions){let b=document.createElement('button');b.textContent=label;b.disabled=!fn;b.onclick=()=>{b.blur();fn()};box.appendChild(b)}
}
function pause(){
 if(state!=='play'&&!paused)return;paused=true;music.pause();panel('JOB '+(job+1)+'  /  '+jobs[job][0],'Time suspended',
 'Hold Blade for a four-hit chain. Tick breaks shields. Dodge on impact to counter.\nBorrow slows enemies. Fight to repay the Tower. At 5s debt enemies speed up.',
 [['Resume',resume],['Retry',retry],['Sound '+(muted?'off':'on'),()=>{muted=!muted;store();pause()}],['Graphics '+(lite?'low':'high'),()=>{lite=!lite;resize();store();pause()}],['Assist '+(assist?'on':'off'),()=>{assist=!assist;store();pause()}],['DIAG',()=>{metrics=!metrics;show('diag',metrics);pause()}],['Title',title]])
}
$('pause').onclick=pause;
function resume(){if(!paused)return;paused=false;audio();setScreen('play')}
function say(msg,t=4){tipLife=t;put('tip',msg||'')}
function banner(msg,t=1.15){alertLife=t;put('alert',msg)}
function movie(words,next){
 if(!words){next();return}
 film=words.split('|');afterFilm=next;part=-2;setScreen('film');advance(true)
}
function advance(force=false){if(state!=='film'||(!force&&hideTime>0))return;part+=2;if(part>=film.length)return finishFilm();
 put('who',film[part]);put('quote',film[part+1]);hideTime=.18;autoTime=clamp(1+film[part+1].length*.049,2,7);ping()
}
function finishFilm(){if(state==='film'){let next=afterFilm;afterFilm=null;next()}}
$('film').onclick=()=>advance();$('skip').onclick=e=>{e.stopPropagation();finishFilm()};
function fx(mesh,life,step){scene.add(mesh);effects.push({mesh,life,left:life,step});return mesh}
function remove(o){scene.remove(o);o.traverse(p=>{if(p.geometry)p.geometry.dispose();if(p.material)p.material.dispose()})}
function burst(x,z,c,count=10,y=1){
 for(let i=0;i<count;i++){let a=Math.random()*PI*2,l=1+Math.random()*4,dy=Math.random()*6-1,s=basic(new T.BoxGeometry(.035,.035,.23),c,.98);s.position.set(x,y,z);s.rotation.y=a;s.rotation.x=-Math.atan2(dy,l);fx(s,.19+Math.random()*.19,(o,t,d)=>{o.position.x+=Math.sin(a)*l*d;o.position.z+=Math.cos(a)*l*d;o.position.y+=(dy-t*5)*d;o.scale.setScalar(1-t)})}
}
function circle(x,z,r,c,time=.32){
 let m=basic(new T.RingGeometry(.91,1,48),c,.95);m.rotation.x=-PI/2;m.position.set(x,.075,z);fx(m,time,(o,t)=>{o.scale.setScalar(r*(.18+t*.82));o.material.opacity=1-t})
}
function slash(p,c,big=false){
 let r=big?2.7:2.08,arc=basic(new T.RingGeometry(r-.16,r,38,1,-1.25,2.5),c,.95);
 let dir=p.combo%2?-1:1;arc.position.set(p.x,1,p.z);arc.rotation.order='YXZ';arc.rotation.set(PI*.5+dir*.25,p.a-PI*.5,0);
 fx(arc,.19,(o,t)=>{o.rotation.z=(t-.5)*dir*1.8;o.scale.setScalar(.83+t*.25);o.material.opacity=1-t})
}
function ray(p,e,c){
 let a=new V(p.x,1,p.z),b=new V(e.x,e.kind==='d'?1.75:1,e.z),o=basic(new T.BoxGeometry(.036,.036,a.distanceTo(b)),c,.99);
 o.position.lerpVectors(a,b,.5);o.lookAt(b);fx(o,.12,(o,t)=>o.material.opacity=1-t)
}
function fighter(kind,x,z){
 let isP=kind==='p',boss='ohmgf'.includes(kind),col=isP?cyan:kind==='run'?0xffffff:kind==='d'?0xffa024:kind==='m'?0xd580ff:red;
 let key=isP||kind==='m'?'hero':kind==='o'?'collector':'gf'.includes(kind)?'regent':'clocker';
 let a=pool.find(o=>o.kind===kind&&!o.used);
 if(!a){
  let rigged=kits[key](col,kind==='run'?3.6:1.08);
  let root=new T.Group();root.add(rigged.root);let s=kind==='o'?1.26:boss?1.16:kind==='b'?1.13:kind==='r'?.9:kind==='d'?.64:1;
  rigged.root.scale.setScalar(s);
  let shade=basic(new T.PlaneGeometry(2.45,1.38),0x000000,.89);shade.material.map=glowTex;shade.rotation.x=-PI/2;shade.position.y=.044;root.add(shade);
  let ring=basic(new T.RingGeometry(.5,.54,42),col,.95);ring.rotation.x=-PI/2;ring.position.y=.055;root.add(ring);
  let shield=basic(new T.RingGeometry(.65,.706,36),gold,.9);shield.position.set(0,1,.52);root.add(shield);
  let aura=glow(root,0,1.05,-.3,1.9,2.75,col,isP?.23:.31);
  let blade;
  if(isP||boss||kind==='r'){blade=kits.blade(col);rigged.jp['DEF-hand.R'].add(blade);blade.rotation.x=PI/2;blade.position.set(-.008,.06,0);blade.scale.setScalar(boss?1.42:1.22);glow(blade,0,.8,0,.56,.67,col,.48)}
  if(kind==='g'){let mask=basic(new T.OctahedronGeometry(.18),0xffc068);mask.scale.set(.72,1.15,.47);mask.position.set(0,.11,.107);rigged.jp['DEF-head'].add(mask)}
  if(kind==='run'){let box=basic(new T.BoxGeometry(.54,.65,.3),0xffffff);box.position.set(0,1.18,-.23);root.add(box)}
  let bar=document.createElement('div');bar.className='enemy';$('hud').appendChild(bar);
  a={kind,root,rigged,shade,shield,ring,aura,bar,blade,boss,col};pool.push(a)
 }
 let hp=({p:100,c:82,r:64,d:48,b:123,o:job===8?940:568,g:646,f:796,h:391,m:655,run:6})[kind];
 if(!isP&&kind!=='run')hp=Math.round(hp*(1+job*.021));
 Object.assign(a,{used:true,x,z,hp,max:hp,a:isP||kind==='run'?PI/2:-PI/2,cool:.54+foes.length*.37,inv:0,stun:0,wind:0,attack:0,jump:0,guard:'bhf'.includes(kind)?3:0,move:false,dodge:0,dashCD:0,gun:0,combo:0,chain:0,fl:0,knock:0,turn:0,lastWarp:-1,count:0,stagger:0,mark:null,runTime:0,flash:0,special:0,mirror:'',copies:0});
 a.root.position.set(x,0,z);a.root.rotation.y=a.a;a.root.visible=true;a.bar.hidden=true;a.rigged.root.position.y=0;a.rigged.flash.value=0;a.shield.visible=a.guard>0;if(a.blade)a.blade.visible=true;
 scene.add(a.root);return a
}
function park(e){scene.remove(e.root);e.used=false;e.bar.hidden=true;if(e.mark){remove(e.mark);e.mark=null}}
function clean(){for(let a of pool)if(a.used)park(a);for(let o of [...shots,...effects,...objects,...gates])remove(o.mesh);foes=[];objects=[];effects=[];shots=[];gates=[];cleared=slow=perfect=freeze=quake=redFlash=0;loanLock=false;banner('');say('');show('boss',false);$('flash').style.background='none'}
function title(){
 phase=null;paused=false;music.pause();clean();setCity(0);clock.position.set(1.35,2.55,-3.4);clock.scale.setScalar(.64);player=fighter('p',0,0);player.a=-.56;player.blade.visible=false;
 setScreen('title');put('start',save.at?'Continue  /  '+jobs[save.at.job][0]+'  ›':'Start night run   ›');$('start').disabled=false;
 show('select',save.open>0||!!save.at);primary=$('start').onclick=()=>{if(save.at)begin(save.at.job,save.at);else begin(0)}
}
function choose(){panel('JOB BOARD','Choose a job','Replaying replaces the current checkpoint. Best results stay saved.',[...jobs.map((j,i)=>[i<=save.open?(i+1)+' / '+j[0]:'— Locked',i<=save.open?()=>begin(i):null]),['Back',title]],true)}
$('select').onclick=choose;
function begin(n,data){
 paused=false;
 job=n;audio();setCity(Math.floor(n/3));stage=data?.stage||0;
 tally=data?{...data.tally}:{hurt:0,borrow:0,perfect:0,peak:0,time:0};
 enter(data?.hp||100,data?.bank??10,!!data&&!data.fresh)
}
function enter(hp,bank,skip=false){
 clean();phase=jobs[job][2][stage];age=0;elapsed=0;camX=0;camZ=0;camFar=11;
 clock.position.set(0,4.7,-5.1);clock.scale.setScalar(.75);
 player=fighter('p',-2.65,0);Object.assign(player,{hp,bank,hits:0,flow:0,counter:0,grace:0});
 let type=phase[0];
 if(type==='run'||type==='race'){
  if(type==='run')foes.push(fighter('run',4,0));
  for(let i=0;i<6;i++){let z=(i%2?1:-1)*1.73,mesh=basic(new T.BoxGeometry(.15,.73,4.75),red,.8);mesh.position.set(6+i*8,.39,z);glow(mesh,0,.5,0,1.4,1.7,red,.6);scene.add(mesh);gates.push({mesh,x:mesh.position.x,z,hit:false})}
 }else if(type==='give'||type==='link'){
  for(let [x,z] of type==='give'?[[3,0]]:[[0,-2.2],[4,2.1],[-4,1.7]]){
   let mesh=dial(scene,x,.085,z,.94,gold,true);let beacon=basic(new T.CylinderGeometry(.14,.48,2,12),gold,.38);beacon.position.z=1;beacon.rotation.x=PI/2;mesh.add(beacon);glow(mesh,0,0,.78,1.6,2.1,gold,.64);objects.push({x,z,mesh,progress:0})
  }
  if(type==='link'){
   foes.push(fighter(job>=5?'d':'c',4,-1.4));
   if(job===3||job===6)foes.push(fighter('r',-5,-2.5));
   if(job===5||job===7)for(let gateX of [-1.25,2.4]){
    let mesh=basic(new T.BoxGeometry(.12,.55,5.5),red,.64);scene.add(mesh);
    gates.push({mesh,x:gateX,z:0,hit:false})
   }
  }
 }else{
  [...type].forEach((k,i)=>foes.push(fighter(k,[2.2,4.25,-5,1][i],[0,-1.96,1.85,2.4][i])))
 }
 checkpoint={job,stage,hp,bank,tally:{...tally}};save.at=checkpoint;store();
 put('chapter','0'+(Math.floor(job/3)+1)+'  /  '+jobs[job][0]+'  •  '+(stage+1)+'/'+jobs[job][2].length);put('goal',phase[1]);
 let start=()=>{setScreen('play');say(phase[2]|| (type==='link'?'Stand by each gold dial and strike with Blade.':'Dodge at the last instant, then counter with Blade.'),5.2);player.blade.visible=true;updateUI()};
 if(!skip&&(phase[3]||stage===0)){player.blade.visible=false;movie(phase[3]||jobs[job][1],start)}else start()
}
function retry(){paused=false;begin(checkpoint.job,{...checkpoint,hp:Math.max(76,checkpoint.hp),bank:Math.max(4,checkpoint.bank)})}
function nextStage(){
 if(stage+1<jobs[job][2].length){stage++;enter(Math.min(100,player.hp+19),Math.min(10,player.bank+1));return}
 player.blade.visible=false;
 movie(jobs[job][3],results)
}
function results(){
 let grade=clamp(4-Math.ceil(tally.hurt/27)-Math.ceil(tally.borrow/4)+Number(tally.peak>=9)+Number(tally.perfect>=2),0,6),record=save.record[job];
 save.record[job]={grade:Math.max(grade,record?.grade??0),borrow:Math.min(tally.borrow,record?.borrow??Infinity)};
 save.open=Math.max(save.open,Math.min(11,job+1));save.at=job<11?{job:job+1,stage:0,hp:100,bank:10,tally:{hurt:0,borrow:0,perfect:0,peak:0,time:0},fresh:true}:null;store();
 let ending=job===11,all=Object.values(save.record),extra=ending&&all.length===12&&(all.reduce((a,v)=>a+v.borrow,0)<=30||all.every(v=>v.grade>=4));
 let done=()=>panel(jobs[job][0]+'   /   '+(ending?'END OF THE NIGHT':'JOB COMPLETE'),['Defaulted','Overdue','Part paid','Paid','Paid in full','In credit','Debt free'][grade],Math.round(tally.time)+'s   ·   '+tally.peak+' best chain   ·   '+tally.perfect+' perfect dodges   ·   '+tally.borrow.toFixed(1)+'s borrowed'+(ending?'\nThe Dial belongs to the people again.':''),
 [[ending?'Job board':'Next  /  '+jobs[job+1][0],ending?choose:()=>begin(job+1)],['Replay',()=>begin(job)],['Title',title]]);
 if(extra)movie('After the inquiry|Frank holds out his wrist. There’s no order this time. No loan. For the first time, he gives a stranger a minute of his own.',done);else done()
}
function earn(n){let p=player;p.bank=Math.min(10,p.bank+n);if(p.bank>=0)loanLock=false}
function damage(e,n,method,heavy=false){
 if(e.hp<=0)return;
 let p=player;
 if(e.kind==='run'){if(method!=='tick')return;n=1;if(e.hp===4){e.x=Math.min(46,e.x+3.5);banner('Keep up!',.74)}}
 if(e.kind==='m'){
  e.copies=e.mirror===method?e.copies+1:1;e.mirror=method;
  if(e.copies>3&&!heavy){n=2;banner('Switch weapons',.75)}
 }
 if(e.guard&&!(heavy&&p.special===2)){e.guard=Math.max(0,e.guard-(method==='tick'?1:heavy?.9:.12));n*=.2;if(!e.guard){e.stun=1.5;banner('Guard broken');cancelWind(e)}else{burst(e.x,e.z,gold,4);sfx(870,346,.13,.28);if(e.kind!=='m')n=Math.ceil(n)}}
 else if(heavy&&e.guard){e.guard=0;e.stun=.85;cancelWind(e)}
 if(e.boss&&e.kind!=='h'&&e.hp>e.max*.52&&e.hp-n<=e.max*.52){
  cancelWind(e);e.stun=.25;e.cool=.28;e.stagger=0;circle(e.x,e.z,3.4,red,.51);
  let lines={m:'Mirror  /  Crossfire',o:'Collector  /  Blink',g:'Regent  /  Lockdown',f:'Frank  /  Last reserve'};
  banner(lines[e.kind],1.45);
  if(e.kind==='f')e.guard=3;
  if('omgf'.includes(e.kind)){
   e.x=p.x>0?-4.9:4.9;e.z=-1.2;burst(e.x,e.z,e.col,14);
   if(e.kind==='m'||job===8||e.kind==='g')foes.push(fighter('d',-e.x,2))
  }
 }
 e.hp-=n;e.fl=.085;
 p.hits++;p.flow=2.3;tally.peak=Math.max(tally.peak,p.hits);earn(slow>0?0:method==='tick'?.095:.25);
 e.stagger+=n;
 if(e.kind!=='run'&&!e.guard){
  if(e.boss&&e.stagger>=(e.kind==="h"?205:262)&&e.hp>0){e.stagger=0;cancelWind(e);e.stun=1.04;banner('Staggered');e.cool=.24}
  if(!e.boss&&(heavy||e.kind==='d'&&method==='tick'||(!e.wind&&method==='blade'))){e.stun=heavy?.6:.15;cancelWind(e)}
  if(method!=='tick'){e.knock=heavy?6:1.45;e.ka=ang(p,e);if(heavy&&!e.boss)e.jump=.46}
 }
 burst(e.x,e.z,heavy?gold:cyan,heavy?13:5,e.kind==='d'?1.72:1);
 if(method==='blade'){freeze=Math.max(freeze,heavy?.078:.037);quake=heavy?.15:.065;hitSound(heavy)}
 if(e.hp<=0){
  if(e.kind==='run'){say('Pip  /  The Collector has the case! I just carry things!',2.2);earn(3);p.hp=Math.min(100,p.hp+22)}
  else{burst(e.x,e.z,e.col,15);circle(e.x,e.z,1.6,e.col);if(e.boss){freeze=.18;quake=.21;hitSound(true)}}
  park(e)
 }
}
function hurt(n){
 let p=player;
 if(p.inv>0||p.dodge>0||cleared)return;
 n=Math.ceil(n*(assist?.48:1));p.hp=Math.max(0,p.hp-n);tally.hurt+=n;p.hits=0;p.stun=.15;p.inv=.83;p.attack=0;redFlash=.48;quake=.17;sfx(142,30,.31,.9,'triangle');burst(p.x,p.z,red,8)
}
function cancelWind(e){e.wind=0;if(e.mark){remove(e.mark);e.mark=null}}
function wind(e){
 let p=player; e.turn++;let ranged=e.kind==='d',sweep=e.boss&&e.turn%3===1,line=!sweep&&!ranged&&(e.kind==='r'||e.boss);
 e.mode=ranged?'shot':line?'line':'area';
 e.duration=e.wind=(sweep?1.05:line?.8:ranged?.94:.75)*(assist?1.25:1)*(e.boss&&e.hp<e.max*.38?.82:1);
 e.a=ang(e,p);e.radius=sweep?3.5:e.guard?2.55:2.15;e.length=clamp(dist(e,p)+1.15,3.4,7.4);
 let m=e.mark=new T.Group();scene.add(m);m.position.set(e.x,.068,e.z);m.rotation.y=e.a;
 if(line){
  let strip=basic(new T.PlaneGeometry(1.68,e.length),red,.34);strip.rotation.x=-PI/2;strip.position.z=e.length/2;m.add(strip);
  for(let x of [-.84,.84]){let l=basic(new T.BoxGeometry(.042,.018,e.length),red,.92);l.position.set(x,0,e.length/2);m.add(l)}
 }else if(!ranged){
  let edge=basic(new T.RingGeometry(e.radius-.06,e.radius,54),red,.94);edge.rotation.x=-PI/2;m.add(edge);
  let area=basic(new T.CircleGeometry(e.radius,54),red,.195);area.rotation.x=-PI/2;m.add(area)
 }
 let radius=ranged?.72:line?.84:e.radius;
 e.timer=basic(new T.RingGeometry(radius-.095,radius,48),gold,.98);e.timer.rotation.x=-PI/2;m.add(e.timer);
 sfx(223,698,.32,.16,'triangle')
}
function threatened(e,p){
 let dx=p.x-e.x,dz=p.z-e.z;
 if(e.mode==='line'){let l=dx*Math.sin(e.a)+dz*Math.cos(e.a);return l>-.22&&l<e.length+.24&&Math.abs(dx*Math.cos(e.a)-dz*Math.sin(e.a))<.97}
 return e.mode==='area'&&dist(e,p)<e.radius+.15
}
function strike(e){
 let p=player;
 if(e.mode==='shot'){
  let ball=basic(new T.IcosahedronGeometry(.16,1),0xffc897);glow(ball,0,0,0,1.4,1.4,red,1);scene.add(ball);
  shots.push({mesh:ball,x:e.x,z:e.z,a:ang(e,p),life:3});sfx(1400,120,.32,.18)
 }else{
  if(threatened(e,p))hurt(e.boss?19:e.kind==='b'?16:12);
  if(e.mode==='line'){let old={x:e.x,z:e.z};e.x=clamp(e.x+Math.sin(e.a)*e.length,-5.8,5.8);e.z=clamp(e.z+Math.cos(e.a)*e.length,-3.55,3.55);ray(old,e,red)}
  else circle(e.x,e.z,e.radius,red,.24);
  slash(e,red,e.boss);sfx(1260,92,.22,.56,'noise')
 }
 if(e.boss&&e.hp<e.max*.62&&e.turn%2===1){
  let dir=ang(e,p);
  for(let step of [-.55,0,.55]){
   let ball=basic(new T.IcosahedronGeometry(.15,1),0xffc897);glow(ball,0,0,0,1.4,1.4,red,1);scene.add(ball);
   shots.push({mesh:ball,x:e.x,z:e.z,a:dir+step,life:2.2})
  }
 }
 e.attack=.35;e.cool=e.boss?(e.hp<e.max*.45?.38:.61):1.06;e.move=false;cancelWind(e)
}
function enemy(e,d){
 if(e.kind==='run')return;
 let p=player,D=dist(e,p),ranged=e.kind==='d',speed=(e.kind==='r'?4.8:e.boss?3.55:e.guard?1.78:2.64);
 e.cool-=d;e.move=false;e.stun-=d;e.attack-=d;e.jump=Math.max(0,e.jump-d);
 if(e.knock>.1){e.x+=Math.sin(e.ka)*d*e.knock;e.z+=Math.cos(e.ka)*d*e.knock;e.knock*=Math.exp(-7*d)}
 if(e.wind>0){
  e.wind-=d;e.timer.scale.setScalar(Math.min(1,1-e.wind/e.duration));
  if(e.wind<=0)strike(e)
 }else if(e.stun<=0&&e.attack<=0){
  e.a=ang(e,p);
  if(e.boss&&e.hp<e.max*.66&&e.cool<=0&&e.turn%3===2&&e.turn!==e.lastWarp&&'ogfm'.includes(e.kind)){
   e.lastWarp=e.turn;circle(e.x,e.z,1,red);e.x=clamp(p.x-2*Math.sin(p.a),-5.6,5.6);e.z=clamp(p.z-2*Math.cos(p.a),-3.4,3.4);burst(e.x,e.z,red);e.a=ang(e,p);D=dist(e,p)
  }
  let range=ranged?8:e.kind==='r'?4.9:e.boss?e.turn%3===0?2.75:5.05:e.guard?2.05:1.76;
  if(D<range&&e.cool<=0&&foes.filter(o=>o.wind>0).length<2)wind(e);
  else if(D>(ranged?5.5:1.18)||ranged&&D<3.2){let f=ranged&&D<3.2?-1:1;e.x+=Math.sin(e.a)*speed*d*f;e.z+=Math.cos(e.a)*speed*d*f;e.move=true}
 }
 for(let o of [p,...foes])if(o!==e&&o.hp>0&&dist(e,o)<.91&&!e.wind){let a=ang(o,e),f=(.91-dist(e,o))*.47;e.x+=Math.sin(a)*f;e.z+=Math.cos(a)*f}
 e.x=clamp(e.x,-5.86,5.86);e.z=clamp(e.z,-3.52,3.52)
}
function updatePlayer(dt){
 let p=player,run=phase[0]==='run'||phase[0]==='race';
 for(let k of ['stun','inv','gun','dashCD','attack','chain','flow','counter','dodge','grace'])p[k]=Math.max(0,p[k]-dt);
 if(!p.flow)p.hits=0;
 let x=stickX+Number(!!(held.d||held.arrowright))-Number(!!(held.a||held.arrowleft)),z=stickZ+Number(!!(held.s||held.arrowdown))-Number(!!(held.w||held.arrowup));
 let L=Math.hypot(x,z),moving=L>.12; x/=Math.max(1,L);z/=Math.max(1,L);
 let target=foes.filter(e=>e.hp>0).sort((a,b)=>dist(p,a)-dist(p,b))[0];
 if(pressed.e&&!slow&&!loanLock&&p.bank>=-7&&phase[0]!=='give'){
  pressed.e=0;slow=2.65;tally.borrow+=Math.max(0,3-Math.max(0,p.bank));p.bank-=3;
  if(p.bank<-7)loanLock=true;
  banner(p.bank<0?'Tower loan':'Overclock');circle(p.x,p.z,5,cyan,.62);sfx(1560,85,.56,.35,'triangle')
 }
 p.move=false;
 if(pressed[' ']&&!p.dashCD&&!p.stun){
  pressed[' ']=0;p.dodge=.292;p.dashCD=.71;p.inv=.355;p.attack=0;p.a=moving?Math.atan2(x,z):run?PI/2:target?ang(p,target)+PI/2:PI/2;
  if(!moving&&target&&!run&&(Math.abs(p.z+Math.cos(p.a)*3)>3.45||Math.abs(p.x+Math.sin(p.a)*3)>5.7))p.a+=PI;
  let window=assist?.31:.205;
  if(foes.some(e=>e.wind>0&&e.wind<=window&&threatened(e,p))||shots.some(o=>dist(o,p)<1.34)||gates.some(o=>!o.hit&&Math.abs(o.x-p.x)<1.2&&Math.abs(o.z-p.z)<2.5)){
   perfect=.84;p.counter=1.42;p.inv=.8;tally.perfect++;earn(1);banner('Second saved  +1s');ping();circle(p.x,p.z,3.4,gold,.5)
  }
  sfx(2700,140,.26,.54,'noise');circle(p.x,p.z,1,cyan,.22)
 }
 if(p.dodge>0){p.x+=Math.sin(p.a)*dt*12;p.z+=Math.cos(p.a)*dt*12}
 else if(!p.stun){
  let blade=held.j||pressed.j,gun=held.k||pressed.k;
  if(moving){let speed=(run?6.45:5.75)*(p.attack?.47:1);p.x+=x*speed*dt;p.z+=z*speed*dt;p.move=true;if(!p.attack)p.a=Math.atan2(x,z)}
  if(blade&&objects.length){
   let o=objects.find(o=>dist(o,p)<1.42);
   if(o){o.progress+=dt;if(phase[0]==='give'){banner('Restoring  '+Math.floor(clamp(o.progress/.94,0,1)*100)+' %',.24)}
    if(phase[0]!=='give'||o.progress>=.94){remove(o.mesh);objects.splice(objects.indexOf(o),1);burst(o.x,o.z,gold,16);circle(o.x,o.z,2.6,gold);ping();earn(1);if(objects.length)banner((3-objects.length)+' / 3 connected')}
   }
  }
  if(gun&&!p.gun&&!p.attack&&target&&dist(p,target)<(target.kind==='run'?7.1:9.45)){
   pressed.k=0;p.gun=target.kind==='run'?.67:.255;p.a=ang(p,target);ray(p,target,cyan);sfx(1200,180,.112,.25,'sawtooth');damage(target,(target.kind==='d'?17:7)*(slow?1.25:1),'tick')
  }else if(blade&&!p.attack&&!run){
   pressed.j=0;p.combo=p.chain?p.combo%4+1:1;p.chain=.86;p.special=p.counter>0?2:p.combo===4?1:0;p.counter=0;
   p.length=p.attack=p.special?.43:.268;p.did=false;
   if(target&&dist(p,target)<(p.special===2?8:5.65)){p.a=ang(p,target);p.lunge=clamp(dist(p,target)-1.27,0,p.special===2?6.5:3.2)}
   else p.lunge=.34;
   sfx(4800,260,.19,.52,'noise')
  }
  if(p.attack&&!p.did){
   let f=1-p.attack/p.length;
   if(f<.36){p.x+=Math.sin(p.a)*p.lunge*dt/(p.length*.36);p.z+=Math.cos(p.a)*p.lunge*dt/(p.length*.36)}
   else{p.did=true;slash(p,p.special?gold:cyan,!!p.special);
    for(let e of foes)if(e.hp>0&&dist(p,e)<(p.special?2.85:2.37)&&(p.special||Math.cos(ang(p,e)-p.a)>-.16||dist(p,e)<1.12)){
     damage(e,(p.special===2?81:p.special?39:[0,17,19,22][p.combo])*(slow?1.35:1),'blade',!!p.special)
    }
   }
  }
 }
 p.x=clamp(p.x,run?-3:-5.8,run?55:5.8);p.z=clamp(p.z,-3.5,3.5);
 for(let k in pressed)pressed[k]=Math.max(0,pressed[k]-dt)
}
function tick(dt){
 sim+=dt;if(paused)return;
 if(state==='film'){hideTime-=dt;autoTime-=dt;if(autoTime<=0)advance();return}
 if(state!=='play')return;
 quake=Math.max(0,quake-dt*.68);redFlash=Math.max(0,redFlash-dt*1.1);
 if(freeze>0){freeze-=dt;return}
 if((tipLife-=dt)<=0)put('tip','');if((alertLife-=dt)<=0)put('alert','');
 if(cleared){cleared-=dt;if(cleared<=0)nextStage();return}
 let p=player;age+=dt;tally.time+=dt;slow=Math.max(0,slow-dt);perfect=Math.max(0,perfect-dt);
 updatePlayer(dt);
 let d=dt*(slow?.33:perfect?.19:1)*(p.bank<=-5?1.3:1);
 for(let e of foes)if(e.hp>0)enemy(e,d);
 foes=foes.filter(e=>e.hp>0);
 for(let i=shots.length-1;i>=0;i--){
  let o=shots[i];o.x+=Math.sin(o.a)*d*6;o.z+=Math.cos(o.a)*d*6;o.mesh.position.set(o.x,1,o.z);o.life-=d;
  let hit=dist(o,p)<.55;if(hit)hurt(10);if(hit||o.life<=0){remove(o.mesh);shots.splice(i,1)}
 }
 let type=phase[0],finish=!foes.length;
 if(type==='run'||type==='race'){
  let pip=foes[0];
  if(pip){pip.move=true;pip.x+=d*5.55;pip.z=2.56*Math.sin(age*1.44);pip.a=PI/2;
   put('goal','Tag the courier  •  '+(6-pip.hp)+'/6  ›');
   if(pip.x>=51){say('Mara  /  He’s gone. He was running to the plaza!',2);finish=true}
  }
  if(type==='race'){finish=p.x>=49;put('goal',phase[1]+'   '+Math.ceil(Math.max(0,49-p.x))+' m  ›')}
  for(let g of gates)if(!g.hit&&Math.abs(p.x-g.x)<.36&&Math.abs(p.z-g.z)<2.45){g.hit=true;hurt(15);g.mesh.visible=false}
 }else if(type==='link'||type==='give'){
  for(let g of gates){
   g.z=Math.sin(age*1.77+g.x)*2;g.mesh.position.set(g.x,.33,g.z);
   if(Math.abs(p.x-g.x)<.23&&Math.abs(p.z-g.z)<2.74)hurt(11)
  }
  elapsed+=d;if(type==='link'&&elapsed>3.35){elapsed=0;if(foes.length<3)foes.push(fighter(foes.length?'r':'c',p.x<0?5:-5,2))}
  finish=!objects.length;
  if(type==='link')put('goal',phase[1]+'  •  '+(3-objects.length)+'/3')
 }
 if(age>5.2&&!cleared){
  if(type==='give'&&tipLife<=0)say('Stand in the gold dial and hold Blade.',2.6);
  if(type==='m'&&foes.some(e=>e.copies>3)&&tipLife<=0)say('Switch from Blade to Tick or back to Blade.',2.5);
  if(type==='link'&&tipLife<=0&&age<6) say('Stand in the gold circle and press Blade.',2.4);
  if(type==='race'&&p.x<0)say('Move right to reach the exit ›',1);
  if(foes.some(e=>e.guard>0)&&tipLife<=0)say('Three Tick shots will break a shield.',2.4)
 }
 if(p.hp<=0){music.pause();panel('CHECKPOINT   /   '+phase[1],'Out of time','Dodge just as the gold ring reaches red. Strike back while time slows.',[['Retry',retry],['Assist & retry',()=>{assist=true;store();retry()}],['Title',title]]);return}
 if(finish){cleared=type==='run'?2.15:1.1;banner(type==='give'?'Protocol restored':stage===jobs[job][2].length-1?'Job complete':'Clear');ping();p.move=false;p.attack=0;for(let e of foes)cancelWind(e)}
}
const tempo=['Late','Waking','Ticking','On time','Ahead','Racing','Timeless'];
function updateUI(){
 let p=player;put('hpNum',p.hp);$('hp').style.transform='scaleX('+p.hp/100+')';$('secs').style.transform='scaleX('+Math.abs(p.bank)/10+')';
 $('balance').style.color=$('secs').style.background=p.bank<0?'#ff5e7f':'#7affe8';
 put('balance',(p.bank<0?'DEBT  ':'')+Math.abs(p.bank).toFixed(1)+'s'+(slow?'  × '+slow.toFixed(1):''));
 put('combo',p.hits?'×'+p.hits:'');put('rank',p.hits?tempo[Math.min(6,Math.floor(p.hits/4))]:'');
 $('dash').classList.toggle('wait',!!p.dashCD);$('loan').classList.toggle('wait',!!slow||loanLock);
 $('cut').classList.toggle('on',!!p.counter||!!held.j);
 let b=foes.find(e=>e.boss);show('boss',!!b);
 if(b){put('bossName',({o:'The Collector',g:'The Regent',f:'Frank',m:'Mirror Sentinel',h:'Foreman'})[b.kind]+(b.guard>0?'  ◆':''));
 $('bossHp').style.transform='scaleX('+Math.max(0,b.hp/b.max)+')'}
}
function pose(e,dt){
 const p=e===player,r=e.rigged;
 e.fl=Math.max(0,e.fl-dt);
 let up=e.kind==='d'?.98+Math.sin(sim*3)*.15:e.jump>0?Math.sin(e.jump/.46*PI)*1.1:0;
 r.root.position.y=up;e.root.position.set(e.x,0,e.z);e.root.rotation.y=e.a;
 r.root.rotation.z=e.stun>0?-.24:0;
 r.flash.value=e.fl>0?1.3:e.wind?.14+.22*Math.sin(sim*24):p&&e.inv&&e.dodge===0?.18:0;
 e.aura.material.opacity=e.wind?.9:p?.18:.29;
 e.shield.visible=e.guard>0||e.kind==='m'&&e.copies>3;
 e.ring.visible=state==='play';e.ring.material.color.setHex(p&&e.counter?gold:e.col);
 let d=p?dt:dt*(slow?.33:perfect?.19:1);
 if(e.dodge)r.pose(3,d,1,clamp(1-e.dodge/.292,0,.98));
 else if(e.attack>0)r.pose(p?[4,6,4,8][e.combo-1]:6,d,1,clamp(1-e.attack/(p?e.length:.35),0,.98)*(p&&e.combo===4?.58:1));
 else if(e.wind>0)r.pose(2,d,1,.07+.23*(1-e.wind/e.duration));
 else if(e.move)r.pose(1,d,1.46);else r.pose(0,d,.91);
 e.bar.hidden=p||state!=='play'||e.boss;
 if(!e.bar.hidden){
  let v=new V(e.x,up+(e.kind==='d'?1.46:2.13),e.z).project(cam);
  e.bar.style.left=(v.x*.5+.5)*innerWidth-$('safe').offsetLeft+'px';e.bar.style.top=(.5-v.y*.5)*innerHeight-$('safe').offsetTop+'px';
  e.bar.style.setProperty('--health',100*e.hp/e.max+'%');e.bar.style.setProperty('--tint',e.guard? '#ffcb66':'#ff5768');e.bar.classList.toggle('warn',e.wind>0)
 }
}
function resize(){
 let w=innerWidth,h=innerHeight;cam.aspect=w/h;cam.fov=cam.aspect<1.83?2*Math.atan(Math.tan(21*PI/180)*1.83/cam.aspect)*180/PI:42;
 cam.updateProjectionMatrix();gfx.setPixelRatio(Math.min(devicePixelRatio||1,Math.sqrt((lite?470000:1110000)/(w*h))));gfx.setSize(w,h,false);
 if(w<h&&state==='play')pause()
}
window.addEventListener('resize',resize);
function draw(dt){
 let p=player;if(!p)return;
 let titleView=state==='title'||state==='menu'&&p.x===0&&!phase;
 if(titleView){
  cam.position.set(-.79+Math.sin(sim*.24)*.11,1.16,1.96);cam.lookAt(-.8,1.2,-.12)
 }else if(state==='film'){
  let b=foes.find(o=>o.boss),focus=b&&['Collector','Regent','Frank','The mask falls'].includes(film[part])?b:p;
  let sign=focus===p?1:-1;let close=part%4===0;
  cam.position.set(focus.x+sign*(close?1.6:2.83),close?1.42:1.07,focus.z+(close?1.28:2.53)+Math.sin(sim*.42)*.12);
  cam.lookAt(focus.x,focus===p?1.18:1.32,focus.z)
 }else{
  let run=phase?.[0]==='race'||phase?.[0]==='run';
  let xs=[p.x,...foes.map(e=>e.x),...objects.map(e=>e.x)],lo=Math.min(...xs),hi=Math.max(...xs);
  let tx=run?p.x+3.15:(lo+hi)*.4+p.x*.2,tz=run?0:p.z*.27;
  let dist=run?10.9:Math.max(9.15,(hi-lo)*.8+3.75)+(foes.some(e=>e.boss)?.61:0);
  let f=1-Math.exp(-dt*6.6);camX+=(tx-camX)*f;camZ+=(tz-camZ)*f;camFar+=(dist-camFar)*f;
  let j=lite?0:quake;cam.position.set(camX+(Math.random()-.5)*j,camFar*.685+(Math.random()-.5)*j,camZ+camFar*.88);cam.lookAt(camX,1,camZ)
 }
 cam.updateMatrixWorld();roadMat.uniforms.hero.value.set(p.x,p.z);roadMat.uniforms.slow.value=slow||perfect?1:0;
 if(!paused){
  weather(dt*(slow?.21:1),p.x);
  for(let i=effects.length-1;i>=0;i--){let e=effects[i];e.left-=dt;if(e.left<=0){remove(e.mesh);effects.splice(i,1)}else e.step(e.mesh,1-e.left/e.life,dt)}
  for(let e of [p,...foes])pose(e,freeze>0?0:dt);
  if(state==='play')updateUI();
  $('flash').style.background=redFlash?'radial-gradient(transparent 35%,rgba(255,26,54,'+redFlash+'))':slow||perfect?'radial-gradient(transparent 43%,#05eadd54)':'none'
 }
 gfx.render(scene,cam)
}
let previous=0,frameCount=0,lastMeter=0,acc=0;
function frame(ts){
 let dt=previous?Math.min((ts-previous)*.001,useGL?.09:.155):1/60;previous=ts;acc+=dt;
 while(acc>=1/90){tick(1/90);acc-=1/90}
 if(!paused)draw(dt);
 if(++frameCount&&ts-lastMeter>600){if(metrics)put('diag',Math.round(frameCount*1000/(ts-lastMeter))+' FPS / '+gfx.info.render.calls+' draws / '+gfx.domElement.width+'×'+gfx.domElement.height);frameCount=0;lastMeter=ts}
 requestAnimationFrame(frame)
}
async function loadGame(){
 resize();let n=0;
 if(!window.DecompressionStream)throw Error('Please open in a recent Safari or Chrome.');
 await Promise.all(['anim','hero','blade','clocker','collector','regent'].map(async name=>{await rig(name);put('start','Loading  '+Math.round(++n/6*100)+'%')}));
 title();draw(.016);requestAnimationFrame(frame)
}
loadGame().catch(e=>{console.error(e);failed('Could not start. '+e.message)})
