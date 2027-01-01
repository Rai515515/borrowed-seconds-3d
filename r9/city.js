const scene=new T.Scene(),cam=new T.PerspectiveCamera(42,2,.08,95);
const screen3D=document.getElementById('view');
const useGL=screen3D.getContext('webgl2',{antialias:true,alpha:false,powerPreference:'high-performance'});
const gfx=!useGL?software(screen3D):new T.WebGLRenderer({canvas:document.getElementById("view"),antialias:true,alpha:false,powerPreference:'high-performance'});
gfx.outputEncoding=T.sRGBEncoding;
scene.background=new T.Color(0x142344);scene.fog=new T.FogExp2(0x213058,.039);
const hemi=new T.HemisphereLight(0xd2ecff,0xd692ab,1.55);scene.add(hemi);
const sun=new T.DirectionalLight(0xffe9cf,1.98);sun.position.set(4,7,5);scene.add(sun);
const backlight=new T.DirectionalLight(0x68e9ff,3.1);backlight.position.set(-3,4,-6);scene.add(backlight);
let seed=71;
function rnd(){seed=(seed*16807)%2147483647;return seed/2147483647}
function tex(w,h,draw){
 let c=document.createElement('canvas');c.width=w;c.height=h;draw(c.getContext('2d'),w,h);
 let t=new T.CanvasTexture(c);t.encoding=T.sRGBEncoding;return t
}
const glowTex=tex(128,128,c=>{let a=c.createRadialGradient(64,64,0,64,64,64);for(let [s,o] of [[0,1],[.14,.58],[.42,.17],[1,0]])a.addColorStop(s,'rgba(255,255,255,'+o+')');c.fillStyle=a;c.fillRect(0,0,128,128)});
function glow(host,x,y,z,w,h,color,a=.7){
 let obj=new T.Sprite(new T.SpriteMaterial({color,map:glowTex,transparent:true,opacity:a,blending:T.AdditiveBlending,depthWrite:false,fog:false}));
 obj.position.set(x,y,z);obj.scale.set(w,h,1);host.add(obj);return obj
}
function basic(g,c,opacity=1){
 return new T.Mesh(g,new T.MeshBasicMaterial({color:c,side:T.DoubleSide,transparent:opacity<1,opacity,depthWrite:opacity===1}))
}
function dial(host,x,y,z,r,color,flat=false){
 let group=new T.Group();host.add(group);group.position.set(x,y,z);if(flat)group.rotation.x=-Math.PI/2;
 for(let n of [1,.96,.78]){
  let ring=basic(new T.RingGeometry(n*r-r*.006,n*r,96),color,.8);group.add(ring)
 }
 let mesh=new T.InstancedMesh(new T.BoxGeometry(1,1,1),new T.MeshBasicMaterial({color}),60);
 for(let i=0;i<60;i++){let a=i*Math.PI/30;mesh.setMatrixAt(i,new T.Matrix4().makeRotationZ(a).scale(new V(r*(i%5?.009:.023),r*(i%5?.055:.15),.012)).setPosition(-Math.sin(a)*r*.87,Math.cos(a)*r*.87,0))}
 group.add(mesh);
 for(let i of [1,-1]){let hand=basic(new T.BoxGeometry(r*.02,r*(i===1?.74:.55),.02),color);hand.rotation.z=i*.92;hand.position.set(-i*r*.26,r*.2,.01);group.add(hand)}
 return group
}
const roadMat=new T.ShaderMaterial({
 uniforms:{time:{value:0},hero:{value:new T.Vector2()},tone:{value:new T.Color()},alt:{value:new T.Color()},slow:{value:0}},
 vertexShader:'varying vec3 v;void main(){v=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(v,1.);}',
 fragmentShader:`varying vec3 v;uniform vec3 tone,alt;uniform float time,slow;uniform vec2 hero;
 float hash(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031); p3+=dot(p3,p3.yzx+33.33); return fract((p3.x+p3.y)*p3.z);}
 float noise(vec2 p){vec2 f=fract(p);p=floor(p);f=f*f*(3.-2.*f);return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+1.),f.x),f.y);}
 void main(){
 vec2 p=v.xz;vec2 t=p*vec2(.6,1.12); t.x+=floor(t.y)*.5;
 float grit=hash(floor(p*115.));float wet=noise(p*1.6)*.6+noise(p*vec2(6.,20.))*.28+grit*.12;
 float u=p.x+(.5-wet)*1.6+sin(p.y*32.+time*2.)*.05;
 float ca=abs(mod(u+5.,12.)-6.);float cb=abs(mod(u-1.,12.)-6.);
 vec3 col=vec3(.021,.028,.048)*(.42+wet+.29*hash(floor(t)));
 float stripe=noise(p*vec2(3.,65.)+time*.6);
 col+=(tone/(1.+ca*ca*3.)+alt/(1.+cb*cb*1.6))*(.045+pow(stripe,3.)*.66)*smoothstep(.15,.76,wet);
 col+=vec3(.12,.115,.17)*pow(wet,3.);
 col*=.5+.5*smoothstep(.0,.022,min(fract(t.x),fract(t.y)));
 float b=abs(p.y);
 if(abs(b-4.6)<.08||abs(b-4.84)<.025|| (b>4.52&&b<4.96&&fract(p.x*.7)<.22))col+=vec3(.45,.34,.18)*wet;
 if(abs(b-5.08)<.045)col+=tone*.76;
 if(abs(b-3.88)<.025&&fract(p.x*.35)<.42)col+=vec3(.34)*wet;
 float d=length(p-hero);col+=vec3(.0,.34,.35)*(.1+slow*.38)/(1.+d*d*1.3);
 col*=1.-smoothstep(5.1,8.,b)*.77;
 gl_FragColor=vec4(col,1.);
 #include <encodings_fragment>
 }`});
let street=new T.Mesh(new T.PlaneGeometry(180,24),roadMat);street.rotation.x=-Math.PI/2;street.position.x=34;scene.add(street);
let city=null,clock,signs,act=-1;
const pal=[[0x22f6eb,0xff3267,0x172343],[0x35cfff,0xff9945,0x122e47],[0xffa23d,0xb961ff,0x37214a],[0xff3655,0xffc960,0x361829]]
function setCity(n){
 if(act===n)return;act=n;
 if(city){scene.remove(city);city.traverse(o=>{if(o.isInstancedMesh)o.dispose();if(o.geometry)o.geometry.dispose();if(o.material){if(o.material.map&&o.material.map!==glowTex)o.material.map.dispose();o.material.dispose()}})}
 city=new T.Group();scene.add(city);seed=87+n;
 let [a,b,fog]=pal[n];scene.background.setHex(fog);scene.fog.color.setHex(fog).multiplyScalar(1.5);
 roadMat.uniforms.tone.value.setHex(a);roadMat.uniforms.alt.value.setHex(b);backlight.color.setHex(a);
 let boxes=[],lights=[];
 function block(x,y,z,w,h,d,c=0x182038,lit=false,rot=0){(lit?lights:boxes).push([new T.Matrix4().makeRotationZ(rot).scale(new V(w,h,d)).setPosition(x,y,z),new T.Color(c)])}
 function lamp(x,y,z,w,h,c){block(x,y,z,w,h,.055,c,true);glow(city,x,y,z+.085,w+2.4,h+2,c,.34)}
 function wire(x,y,z,xx,yy,zz,drop){
  let pts=[];for(let i=0;i<=18;i++){let t=i/18;pts.push(new V(x+(xx-x)*t,y+(yy-y)*t-4*drop*t*(1-t),z+(zz-z)*t))}
  city.add(new T.Line(new T.BufferGeometry().setFromPoints(pts),new T.LineBasicMaterial({color:0x060b18})))
 }
 for(let k=-4;k<17;k++){
  let x=k*6,z=-19-rnd()*16,h=6+rnd()*22;
  block(x,h/2,z,5.8,h,6,0x10172b);block(x+1,h+1.5,z,.07,4,.07);block(x+1,h+3.5,z,.14,.2,.14,b,true);
  for(let i=0;i<11;i++)for(let j=0;j<6;j++)if(rnd()>.33)block(x-2.4+j*.86,h-1-i*1.13,z+3.02,.32+rnd()*.38,.14+rnd()*.46,.05,rnd()>.6?a:0xffbb75,true)
  if(k%3===1)block(x-2,h*.62,z+3.1,.16,h*.72,.08,b,true)
 }
 let words=[['ITO’S','PAWN','NIGHT  EXPRESS','SECONDS','NOODLES','DIAL   24H'],['LOW TIDE','PIER 06','TRANSIT','VAULT  07','DRY DOCK','CARGO'],['WINDER’S','BRASS','THE  ARCHIVE','REPAIRS','CLOCKS','FOUNDRY'],['THE TOWER','SECURITY','RESTRICTED','CREDIT','ACCESS','CENTRAL']][n];
 for(let k=-2;k<15;k++){
  let x=k*6+1,z=-6.3-rnd()*.45,c=k%2?b:a,h=7+rnd()*8;
  let building= n===0||n===2||k%3===0;
  if(building){
   block(x,h/2,z-2.05,5.96,h,4,0x111729);
   for(let j=0;j<6;j++)block(x-2.5+j,1.52,z,.97,2.85,.11,k%2?0x432034:0x123348);
   for(let j=0;j<17;j++)block(x,.3+j*.15,z+.09,5.7,.028,.05,0x0c1223);
   for(let j=0;j<4;j++){block(x-2+j*1.36,5.8,z,1.08,2.55,.08,0x090e1b);for(let i=0;i<4;i++)if(rnd()>.38)block(x-2+j*1.36,4.93+i*.52,z+.06,.94,.42,.046,rnd()>.5?0x335675:0x724458,true)}
   block(x,3.18,z+.28,6,.18,1.22);lamp(x,3.1,z+.89,5.7,.055,c);
   block(x,3.86,z+.13,5.87,1.15,.24,0x080e1c);
   let label=tex(768,140,(ctx,w,h)=>{
    ctx.fillStyle='#'+new T.Color(c).getHexString();ctx.shadowColor=ctx.fillStyle;ctx.shadowBlur=12;ctx.font='900 76px sans-serif';ctx.textAlign='center';ctx.fillText(words[(k+6)%6],w/2,100,685);
    ctx.fillRect(24,12,w-48,3);ctx.fillRect(24,h-12,w-48,3)
   });
   let sign=new T.Mesh(new T.PlaneGeometry(5.5,1.06),new T.MeshBasicMaterial({map:label,transparent:true}));sign.position.set(x,3.85,z+.29);city.add(sign);
   if(n===0&&k%3===0){
    block(x,.64,z+.84,4.9,1.2,.7,0x38212a);block(x,1.26,z+.84,5.2,.1,.86,0x935a33);
    for(let j=0;j<5;j++){let xx=x-2.15+j*1.08;block(xx,2.68,z+.94,.36,.55,.33,0xff7743,true);glow(city,xx,2.7,z+1.18,1.55,1.7,0xff5121,.55);block(xx,2.33,z+.94,.12,.17,.12,0x87262b)}
   }
  }else{
   block(x,.24,-6.2,6,.48,.65);block(x,1.12,-6.2,6,.09,.09);for(let j=-2;j<=2;j++)block(x+j,.68,-6.2,.05,.86,.05);
   lamp(x,.45,-5.84,5.5,.07,c);
   if(n===1){block(x,1.92,-13,4.85,3.8,4,0x313b54);for(let j=-4;j<=4;j++)block(x+j*.5,2,-10.9,.08,3.8,.14)}
  }
  block(x-2.93,3,z+.35,.25,7,.4);lamp(x-2.94,2,z+.57,.07,3.5,c);
  if(k%2===0){wire(x-3,5.6,z+.6,x+9,5.6,z+.6,1.8);wire(x-3,5.5,z+.6,x+9,5.25,z+.6,1.28)}
  block(x,.06,-5.69,5.98,.12,1.1,0x363446);
  for(let j=0;j<7;j++)block(x+rnd()*5-2.5,.018,-4.9+rnd()*.55,.05+rnd()*.19,.02,.07+rnd()*.1,0x786d60);
  if(k%2){for(let j=0;j<3;j++)block(x+1.8+j*.4,.42,-5.56,.18,.84,.18,0x967449)}
 }
 for(let [list,m] of [[boxes,new T.MeshLambertMaterial()],[lights,new T.MeshBasicMaterial()]]){
  let mesh=new T.InstancedMesh(new T.BoxGeometry(),m,list.length);list.forEach(([mx,c],i)=>{mesh.setMatrixAt(i,mx);mesh.setColorAt(i,c)});mesh.frustumCulled=false;city.add(mesh)
 }
 clock=dial(city,0,5,-5,3.55,n===3?gold:a);
}
const drops=new Float32Array(360*6),rainGeo=new T.BufferGeometry();
for(let i=0;i<drops.length;i+=6){
 let x=rnd()*29-14.5,y=rnd()*14,z=rnd()*21-12;
 drops.set([x,y,z,x-.045,y-.24-rnd()*.25,z],i)
}
rainGeo.setAttribute('position',new T.BufferAttribute(drops,3));
let rain=new T.LineSegments(rainGeo,new T.LineBasicMaterial({color:0xb5eaff,transparent:true,opacity:.17,depthWrite:false}));rain.frustumCulled=false;scene.add(rain);
function weather(dt,x){
 rain.position.x=x;for(let i=1;i<drops.length;i+=6){let dy=dt*(12+i%8);if(drops[i]<0)dy-=14;drops[i]-=dy;drops[i+3]-=dy}
 rainGeo.attributes.position.needsUpdate=true;roadMat.uniforms.time.value+=dt;clock.rotation.z-=dt*.063
}
