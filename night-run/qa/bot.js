console.log(state,clips.map(c=>c.name),player.rigged.jp['DEF-head'].getWorldPosition(new V()));
let stats=[],deaths=0;
for(let j=0;j<12;j++){
 begin(j);let s=0,framesRun=0,lost=0,secs=0,prev=-1;
 while(framesRun<18000){
  if(state==='film'){finishFilm();continue}
  if(state==='menu'){if(player.hp===0){deaths++;if(++lost>=3)break;retry();continue}break}
  let p=player,o=objects.slice().sort((a,b)=>dist(a,p)-dist(b,p))[0],b=foes.find(e=>e.boss),t=phase[0],e=foes.slice().sort((a,b)=>dist(a,p)-dist(b,p))[0];
  if(prev!==stage){prev=stage;secs=0}
  held={};stickX=stickZ=0;
  if(t==='race'||t==='run'){held.d=true;held.k=true}
  else if(o){let a=ang(p,o);if(dist(p,o)>.65){stickX=Math.sin(a);stickZ=Math.cos(a)}else held.j=true}
  else if(e){
   if(dist(e,p)>4.35){stickX=Math.sin(ang(p,e));stickZ=Math.cos(ang(p,e))}
   if(e.guard||e.kind==='m'&&e.mirror==='blade'&&e.copies>=3||e.kind==='d')held.k=true;
   else held.j=true
  }
  if(foes.some(e=>e.wind>0&&e.wind<.14&&threatened(e,p))||gates.some(g=>!g.hit&&g.x-p.x>0&&g.x-p.x<.8))down(' ');
  if(e&&e.boss&&secs>.95&&secs<1.05)down('e');
  for(let k=0;k<3;k++)tick(1/90);
  if(framesRun%11===0)draw(1/30);
  secs+=1/30;framesRun++;
  if(secs>80){console.log('STUCK',j,stage,t,p.x,p.z,e?.hp);break}
 }
 stats.push([j+1,stage+1,Math.round(framesRun/30),tally.hurt,tally.perfect,player.hp,$('heading').textContent]);
}
console.table(stats);console.log('deaths',deaths,'jobs',Object.keys(save.record).length);


if(Object.keys(save.record).length!==12)throw Error('campaign incomplete');
