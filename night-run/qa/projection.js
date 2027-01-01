// Actual CPU mesh projection against Three's boneTransform for multiple actor positions.
let maxError=0,checked=0;
for(let i of [0,2,8,10,11]){
 begin(i);finishFilm();
 for(let n=0;n<4;n++){
  player.x=-2.6+n;player.z=Math.sin(n);player.a=.5*n;
  draw(.063);
  for(let a of [player,...foes])a.root.traverseVisible(m=>{
   if(!m.isSkinnedMesh)return;
   let g=m.geometry,verts=projected.get(m);
   if(!verts)throw Error('mesh skipped');
   for(let j=0;j<g.attributes.position.count;j+=113){
    let v=new V().fromBufferAttribute(g.attributes.position,j);
    m.boneTransform(j,v).applyMatrix4(m.matrixWorld).project(cam);
    let dx=(v.x+1)*width/2-verts[j*3],dy=(1-v.y)*height/2-verts[j*3+1];
    maxError=Math.max(maxError,Math.hypot(dx,dy));checked++
   }
  })
 }
}
console.log('Compared',checked,'points. Max pixel error',maxError);
if(!checked||!(maxError<.1))throw Error('CPU / GPU projection mismatch')
