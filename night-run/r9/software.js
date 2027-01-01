// Canvas fallback for browsers with GPU acceleration disabled.
// Skin the same meshes on the CPU and depth-test at a capped resolution.
function software(canvas){
 const ctx=canvas.getContext('2d',{alpha:false}),layer=document.createElement('canvas'),c=layer.getContext('2d');
 let W,H,buf,img,depth,projection=new T.Matrix4(),cache=new WeakMap(),px=1;
 const mat=new T.Matrix4(),bone=new T.Matrix4();
 function setSize(w,h){
  let r=Math.min(px,Math.sqrt(630000/(w*h)));
  W=canvas.width=layer.width=Math.round(w*r);H=canvas.height=layer.height=Math.round(h*r);
  img=c.createImageData(W,H);buf=new Uint32Array(img.data.buffer);depth=new Float32Array(W*H)
 }
 function prepare(g,m){
  let a=g.attributes,n=a.position.count,t=m.map?.image,colors=new Uint8ClampedArray(n*3);
  if(t){
   let cv=document.createElement('canvas');cv.width=t.width;cv.height=t.height;
   let cx=cv.getContext('2d');cx.drawImage(t,0,0);let data=cx.getImageData(0,0,t.width,t.height).data;
   for(let i=0;i<n;i++){
    let j=4*((Math.floor(a.uv.getX(i)*t.width)+t.width)%t.width+t.width*((Math.floor(a.uv.getY(i)*t.height)+t.height)%t.height));
    colors[i*3]=data[j];colors[i*3+1]=data[j+1];colors[i*3+2]=data[j+2]
   }
  }else for(let i=0;i<n;i++)colors.set([146,244,248],i*3);
  let obj={colors,verts:new Float32Array(n*3),matrices:new Float32Array(80*16)};cache.set(g,obj);return obj
 }
 function drawMesh(mesh,a){
  const geo=mesh.geometry,attr=geo.attributes,pos=attr.position.array,indices=geo.index.array;
  const {colors,verts,matrices}=cache.get(geo)||prepare(geo,mesh.material);
  mat.multiplyMatrices(projection,mesh.matrixWorld);
  const sk=mesh.skeleton;
  if(sk){
   // The joint palette includes each actor’s world transform.
   mat.multiply(mesh.bindMatrixInverse);
   sk.update();for(let i=0;i<sk.bones.length;i++){
    bone.fromArray(sk.boneMatrices,i*16).premultiply(mat).toArray(matrices,i*16)
   }
  }
  let joints=attr.skinIndex?.array,weights=attr.skinWeight?.array,A=sk?matrices:mat.elements;
  for(let i=0,k=0;i<pos.length;i+=3,k+=4){
   let x=pos[i],y=pos[i+1],z=pos[i+2],sx=0,sy=0,sw=0;
   for(let j=0;j<(sk?4:1);j++){
    let wt=sk?weights[k+j]:1;if(wt<.001)continue;
    let q=sk?joints[k+j]*16:0;
    sx+=(A[q]*x+A[q+4]*y+A[q+8]*z+A[q+12])*wt;sy+=(A[q+1]*x+A[q+5]*y+A[q+9]*z+A[q+13])*wt;
    sw+=(A[q+3]*x+A[q+7]*y+A[q+11]*z+A[q+15])*wt
   }
   verts[i]=(1+sx/sw)*W*.5;verts[i+1]=(1-sy/sw)*H*.5;verts[i+2]=sw
  }
  const light=a.rigged.flash.value*135,hot=a.col===red;
  for(let i=0;i<indices.length;i+=3){
   let u=indices[i]*3,v=indices[i+1]*3,w=indices[i+2]*3;
   let x=verts[u],y=verts[u+1],z=verts[u+2],x1=verts[v],y1=verts[v+1],x2=verts[w],y2=verts[w+1];
   let ax=x1-x,ay=y1-y,bx=x2-x,by=y2-y,D=ax*by-ay*bx;
   if(Math.abs(D)<.11||z<.07||verts[v+2]<.07||verts[w+2]<.07)continue;
   let l=Math.max(0,Math.ceil(Math.min(x,x1,x2))),r=Math.min(W-1,Math.floor(Math.max(x,x1,x2))),t=Math.max(0,Math.ceil(Math.min(y,y1,y2))),b=Math.min(H-1,Math.floor(Math.max(y,y1,y2)));
   if(r<l||b<t)continue;
   let da=verts[v+2]-z,db=verts[w+2]-z,dx=by/D,dy=-bx/D,ex=-ay/D,ey=ax/D;
   let nx=(da*dx+db*ex)*H/z,ny=(da*dy+db*ey)*H/z,edge=1-1/Math.sqrt(1+nx*nx+ny*ny),f=1.09+.25*Math.tanh(-ny+nx*.4);
   let rr=(colors[u]+colors[v]+colors[w])*f/3+light+edge*(hot?110:13);
   let gg=(colors[u+1]+colors[v+1]+colors[w+1])*f/3+light+edge*(hot?13:95);
   let bb=(colors[u+2]+colors[v+2]+colors[w+2])*f/3+light+edge*(hot?35:112);
   let col=0xff000000|Math.min(255,rr)|(Math.min(255,gg)<<8)|(Math.min(255,bb)<<16);
   for(let j=t;j<=b;j++){
    let aa=dx*(l-x)+dy*(j-y),ab=ex*(l-x)+ey*(j-y);
    for(let k=l+j*W,last=r+j*W;k<=last;k++,aa+=dx,ab+=ex)if(aa>=-.001&&ab>=-.001&&aa+ab<=1.001){
     let d=z+da*aa+db*ab;if(d<depth[k]){depth[k]=d;buf[k]=col}
    }
   }
  }
 }
 let v=new V();
 function xy(x,y,z){v.set(x,y,z).applyMatrix4(projection);return [(v.x+1)*W*.5,(1-v.y)*H*.5]}
 function line(x,y,u,v,color,width=1){ctx.strokeStyle=color;ctx.lineWidth=width;ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(u,v);ctx.stroke()}
 function ellipse(x,y,rx,ry,col,stroke=0){
  ctx.beginPath();ctx.ellipse(x,y,Math.abs(rx),Math.abs(ry),0,0,Math.PI*2);if(stroke){ctx.strokeStyle=col;ctx.lineWidth=stroke;ctx.stroke()}else{ctx.fillStyle=col;ctx.fill()}
 }
 function ring(x,z,r,color,width=2){
  let a=xy(x,0,z),b=xy(x+r,0,z),d=xy(x,0,z+r);
  ellipse(...a,Math.hypot(a[0]-b[0],a[1]-b[1]),a[1]-d[1],color,width)
 }
 function draw(scene,cam){
  scene.updateMatrixWorld();projection.multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse);
  let front=state==='title'||state==='film',horizon=front?.62*H:.21*H;
  let [a,b]=pal[act].map(c=>'#'+c.toString(16).padStart(6,'0'));
  let sky=ctx.createLinearGradient(0,0,0,horizon);sky.addColorStop(0,'#080e22');sky.addColorStop(1,b+'80');ctx.fillStyle='#10172c';ctx.fillRect(0,0,W,H);ctx.fillStyle=sky;ctx.fillRect(0,0,W,horizon);
  let offset=front?0:cam.position.x*H*.087;
  for(let i=-1;i<18;i++){
   let x=i*W/14-offset*.36%(W/14),y=horizon*(.13+.36*Math.abs(Math.sin(i*37)));
   ctx.fillStyle='#121b33';ctx.fillRect(x,y,W/15,horizon-y);
   for(let j=0;j<9;j++)for(let k=0;k<4;k++)if((i*j+k*21)%5<2){ctx.fillStyle=(i%3?a:b)+'77';ctx.fillRect(x+k*W*.015+5,y+H*.023*j+6,W*.007,H*.006)}
  }
  let street=ctx.createLinearGradient(0,horizon,0,H);street.addColorStop(0,'#12182d');street.addColorStop(.58,'#283451');street.addColorStop(1,'#0b1225');ctx.fillStyle=street;ctx.fillRect(0,horizon,W,H-horizon);
  let step=H*.56;
  for(let i=-1;i<W/step+2;i++){
   let j=i+Math.floor(offset/step),x=i*step-offset%step,color=j%2?a:b;
   ctx.fillStyle='#0b1121';ctx.fillRect(x,horizon-H*.15,step-3,H*.15);
   ctx.fillStyle=color+'21';ctx.fillRect(x+6,horizon-H*.098,step-16,H*.098);
   for(let k=0;k<7;k++)line(x+7,horizon-6*k,x+step-10,horizon-6*k,'#050a1b8c',2);
   ctx.save();ctx.shadowColor=color;ctx.shadowBlur=12;line(x+2,horizon-H*.103,x+step-6,horizon-H*.103,color,2);line(x+5,horizon-H*.132,x+5,horizon,color,2);
   ctx.fillStyle=color;ctx.font='bold '+Math.round(H*.03)+'px monospace';ctx.fillText([['ITO’S','PAWN','NIGHT EXPRESS'],['LOW TIDE','VAULT','PIER 06'],['WINDER’S','ARCHIVE','BRASS'],['THE TOWER','CENTRAL','CREDIT']][act][(j+30)%3],x+step*.12,horizon-H*.118);ctx.restore();
   for(let k=1;k<62;k++){let dx=Math.cos(k*3.74)*.11*step;line(x+dx,horizon+H*k*.014,x+dx+step*.17,horizon+H*k*.014,color+'19',2)}
  }
  for(let i=1;i<15;i++)line(0,horizon+H*i*i*.005,W,horizon+H*i*i*.005,'#0611248f');
  let cx=front?W*.735:W*.5,cy=front?H*.39:horizon*.68,r=H*(front?.37:.24);
  for(let f of [1,.935,.81])ellipse(cx,cy,r*f,r*f,a+'9b',1.3);
  for(let i=0;i<60;i++){let u=r*Math.cos(i*PI/30),v=r*Math.sin(i*PI/30);line(cx+u*.95,cy+v*.95,cx+u*.85,cy+v*.85,a+'ce',i%5?1:3)}
  let rot=sim*.23;line(cx,cy,cx+Math.sin(rot)*r*.81,cy-Math.cos(rot)*r*.81,a,2);
  if(!front)for(let z of [-4.3,4.25])line(...xy(cam.position.x-18,0,z),...xy(cam.position.x+18,0,z),'#ffc2749b',2);
  buf.fill(0);depth.fill(1e4);
  for(let e of [player,...foes]){
   if(!e.used)continue;
   if(front){
    let centre=xy(e.x,1,e.z);
    if(v.z>1||centre[0]<-W*.23||centre[0]>W*1.23)continue
   }
   if(!front){
    ring(e.x,e.z,.67,'#060917bd',0);ring(e.x,e.z,.58,e===player?'#61ffed':e.kind==='run'?'white':'#ff4666');
    if(e.wind){
     let r=e.mode==='area'?e.radius:.82;
     if(e.mode==='line')line(...xy(e.x,0,e.z),...xy(e.x+Math.sin(e.a)*e.length,0,e.z+Math.cos(e.a)*e.length),'#ff214899',H*.12);
     ring(e.x,e.z,r,'#ff2348',4);ring(e.x,e.z,r*(1-e.wind/e.duration),'#ffce65',3)
    }
   }
   e.root.traverseVisible(o=>{if(o.isSkinnedMesh||o.isMesh&&o.parent===e.blade)drawMesh(o,e)})
  }
  c.putImageData(img,0,0);ctx.drawImage(layer,0,0);
  for(let e of [player,...foes]){
   if(front&&e!==player&&!e.boss)continue;
   if(e.shield.visible)ellipse(...xy(e.x,1,e.z),H*.052,H*.075,'#ffcc67',3);
   if(e.kind==='g'){let p=e.rigged.jp['DEF-head'].getWorldPosition(new V());ellipse(...xy(p.x,p.y+.12,p.z),H*(front?.075:.018),H*(front?.10:.023),'#be9647')}
   if(e.kind==='run')ellipse(...xy(e.x,1.12,e.z),H*.04,H*.05,'#fffbea',5);
   if(e.attack>0)ring(e.x,e.z,1.73,e===player?'#73fff2':'#ff6262',3)
  }
  for(let o of objects){ring(o.x,o.z,.91,'#ffd27d',4);line(...xy(o.x,0,o.z),...xy(o.x,2,o.z),'#ffce75bd',H*.025)}
  for(let g of gates)if(!g.hit)line(...xy(g.x,.34,g.z-2.4),...xy(g.x,.34,g.z+2.4),'#ff3257',7);
  for(let o of shots)ellipse(...xy(o.x,1,o.z),9,9,'#ff6946');
  for(let {mesh:m,left,life} of effects){
   let p=m.position;
   if(m.geometry.type==='RingGeometry'){
    let q=m.geometry.parameters,rad=m.scale.x*q.outerRadius;
    if(q.thetaLength<6){
     ctx.beginPath();
     for(let i=0;i<=18;i++){
      let u=q.thetaStart+q.thetaLength*i/18,pt=new V(Math.cos(u)*rad,Math.sin(u)*rad,0).applyQuaternion(m.quaternion).add(p),v=xy(pt.x,pt.y,pt.z);
      if(!i)ctx.moveTo(...v);else ctx.lineTo(...v)
     }
     ctx.strokeStyle='#'+m.material.color.getHexString();ctx.lineWidth=H*.012*(left/life);ctx.stroke()
    }else ring(p.x,p.z,rad,'#9bfdf5a8',2)
   }
   else if(m.geometry.parameters.depth>.5){let d=m.geometry.parameters.depth/2,dir=m.getWorldDirection(new V()).multiplyScalar(d);line(...xy(p.x-dir.x,p.y-dir.y,p.z-dir.z),...xy(p.x+dir.x,p.y+dir.y,p.z+dir.z),'#b2fff9',2)}
   else{let [x,y]=xy(p.x,p.y,p.z);ctx.fillStyle='#ffdda2';ctx.fillRect(x,y,3,3)}
  }
  for(let i=0;i<180;i++){let x=((i*31.77+sim*40)%W),y=(i*63.8+sim*H*.96)%H;line(x,y,x+.005*H,y+.03*H,'#bee9fd47')}
 }
 return {setPixelRatio(r){px=r},setSize,render:draw,info:{render:{calls:'CPU'}},domElement:canvas}
}
