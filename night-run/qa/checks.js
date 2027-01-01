function verify(q,m){if(!q)throw new Error(m);console.log("PASS",m)}
verify(state==='title'&&clips.length===9,'six packed assets, nine clips and boot');
begin(0);let real=0;while(state==='film'){tick(1/90);real+=1/90}
verify(real<25&&state==='play','opening hands over in '+real.toFixed(1)+'s');
pause();let a=age;tick(.05);verify(age===a&&paused,'pause freezes simulation');
resume();held.j=true;for(let i=0;i<900;i++){tick(1/90);if(stage===1)break}
verify(stage===1,'blade chain into chase');title();primary();
verify(stage===1&&state==='play'&&foes[0].kind==='run','restore courier checkpoint');
for(let i=0;i<990;i++)tick(1/90);
verify(stage===2,'missed courier route advances');
begin(0);finishFilm();let p=player;p.bank=1;down('e');tick(1/90);verify(p.bank===-2&&tally.borrow===2,'loan crosses zero');earn(2);verify(p.bank===0,'clean debt repayment');
p.hp=1;p.inv=0;hurt(19);tick(1/90);verify(state==='menu'&&$('heading').textContent==='Out of time','knockout');retry();verify(state==='play'&&player.hp===100,'safe retry');
for(let j=0;j<jobs.length;j++){for(let i=0;i<jobs[j][2].length;i++){
 begin(j,{stage:i,hp:100,bank:6,tally:{hurt:0,borrow:0,peak:0,perfect:0,time:0}});
 draw(.02);for(let e of [player,...foes]){if(!Number.isFinite(e.rigged.jp['DEF-head'].getWorldPosition(new V()).y))throw Error(j+' '+i)}
 for(let s of [jobs[j][1],jobs[j][2][i][3],jobs[j][3]])if(s&&s.split('|').length%2)throw Error('dialogue');
}}
verify(true,'all encounter spawns, skeletons, dialogue pairs');
console.log('total encounters',jobs.reduce((n,j)=>n+j[2].length,0))
