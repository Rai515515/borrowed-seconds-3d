const T=THREE, V=T.Vector3, clips=[], kits={}, cyan=0x62ffed, red=0xff415c, gold=0xffba60;
async function rig(name){
 const res=await fetch(name+'.bin');if(!res.ok)throw Error(name+' failed to load');
 const buf=await new Response(res.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
 const off=new Uint32Array(buf)[0]+4,g=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,4,off-4)));
 function read(i){
  const a=g.accessors[i],v=g.bufferViews[a.bufferView],type=({5121:Uint8Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array})[a.componentType];
  return new type(buf,off+v.byteOffset+(a.byteOffset||0),a.count*({SCALAR:1,VEC2:2,VEC3:3,VEC4:4})[a.type])
 }
 if(g.animations){
  for(const a of g.animations){
   const tracks=[];
   for(const c of a.channels){
    let {node,path}=c.target;if(path==='scale')continue;
    const s=a.samplers[c.sampler], rot=path==='rotation',n=g.nodes[node].name;
    tracks.push(new (rot?T.QuaternionKeyframeTrack:T.VectorKeyframeTrack)(n+'.'+(rot?'quaternion':'position'),read(s.input),read(s.output)))
   }
   clips.push(new T.AnimationClip(a.name,-1,tracks))
  }
  return
 }
 async function texture(t){
  if(!t||name==='blade')return null;
  const im=g.images[g.textures[t.index].source],v=g.bufferViews[im.bufferView],url=URL.createObjectURL(new Blob([new Uint8Array(buf,off+v.byteOffset,v.byteLength)],{type:im.mimeType}));
  const m=await new T.TextureLoader().loadAsync(url);URL.revokeObjectURL(url);
  m.encoding=T.sRGBEncoding;m.flipY=false;m.wrapS=m.wrapT=T.RepeatWrapping;return m
 }
 let parts=await Promise.all(g.meshes[0].primitives.map(async p=>{
  let geo=new T.BufferGeometry(),m=g.materials[p.material];
  for(let [k,i] of Object.entries(p.attributes)){
   let key=({POSITION:'position',NORMAL:'normal',TEXCOORD_0:'uv',JOINTS_0:'skinIndex',WEIGHTS_0:'skinWeight'})[k];
   if(key)geo.setAttribute(key,new T.BufferAttribute(read(i),+g.accessors[i].type.slice(-1),!!g.accessors[i].normalized))
  }
  geo.setIndex(new T.BufferAttribute(read(p.indices),1));
  const [map,lit]=await Promise.all([texture(m.pbrMetallicRoughness.baseColorTexture),texture(m.emissiveTexture)]);
  return {geo,map,lit,glow:m.name==='telegraph_glow'}
 }));
 kits[name]=(color,bright=1)=>{
  const root=new T.Group(),mat=[],jp={},isBlade=name==='blade';
  let bones,sk;
  if(!isBlade){
   bones=g.nodes.map(n=>{let b=new T.Bone();b.name=n.name;jp[n.name]=b;if(n.translation)b.position.fromArray(n.translation);if(n.rotation)b.quaternion.fromArray(n.rotation);return b});
   g.nodes.forEach((n,i)=>{for(let j of n.children||[])bones[i].add(bones[j])});
   root.add(bones[g.scenes[0].nodes[0]]);root.updateMatrixWorld(true);
   sk=new T.Skeleton(g.skins[0].joints.map(i=>bones[i]))
  }
  const edge=new T.Color(color).multiplyScalar(.56),flash={value:0};
  for(let p of parts){
   let m=new T.MeshPhongMaterial({map:p.map,color:isBlade?0xace8f0:0xffffff,side:T.DoubleSide,emissiveMap:p.lit,emissive:p.glow?color:p.lit?0xffffff:isBlade?0x197d86:0x000000,emissiveIntensity:p.glow?2:1.3,shininess:22});
   if(p.glow)m.emissiveMap=null;
   m.color.multiplyScalar(bright);
   m.onBeforeCompile=s=>{
    s.uniforms.rim={value:edge};s.uniforms.flash=flash;
    s.fragmentShader='uniform vec3 rim; uniform float flash;\n'+s.fragmentShader.replace('#include <output_fragment>','outgoingLight += rim * pow(1.0-abs(dot(normalize(vViewPosition),normal)),2.6) + vec3(flash);\n#include <output_fragment>')
   };
   let o=isBlade?new T.Mesh(p.geo,m):new T.SkinnedMesh(p.geo,m);o.frustumCulled=false;
   if(sk)o.bind(sk,new T.Matrix4());root.add(o);mat.push(m)
  }
  if(isBlade)return root;
  const mix=new T.AnimationMixer(root),act=clips.map(c=>mix.clipAction(c));let last=-1;
  function pose(k,dt,speed=1,at){
   if(last!==k){
    if(last>=0)act[last].fadeOut(.067);
    act[k].reset().fadeIn(last<0?0.001:.067).play();last=k
   }
   let a=act[k];a.timeScale=speed;if(at!==undefined){a.time=at*clips[k].duration;a.timeScale=0}
   mix.update(dt);
   for(let side of ['L','R'])for(let dir of ['F','B']){
    let bone=jp['coat.'+dir+'.'+side];
    if(bone){bone.quaternion.fromArray(g.nodes[bones.indexOf(bone)].rotation||[0,0,0,1]);bone.rotateX((dir==='F'?-1:1)*.15)}
   }
  }
  pose(0,.1);return {root,pose,flash,jp,mat,edge,sk}
 }
}
