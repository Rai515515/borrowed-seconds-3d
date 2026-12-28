"""Original v7 story costumes and mesh-fitted, bone-weighted garment relief.
Reuses the production cast's surfaces and rest rigs. Nothing fetched. Each
finish is ONE small matte surface and follows the donor's interpolated weights.
"""
from pathlib import Path
import collections,copy,hashlib,math,os,sys
import numpy as np
from PIL import Image
import io
from audit_models import load,arr
from repair_visual_models import keep_indices,save
ROOT=Path(__file__).resolve().parents[2];MODELS=ROOT/'assets/models'
YOUTH={
 'young_dexter':['82999b','949c8c','242a31','28363d','4e5660','556268','26353f','53483c','476d71','344b50','a8694f','ba845a','5c493b','292d35','899294','aa9367'],
 'young_orin':['a4adaa','b7ad81','282b30','2b3540','51525d','65717b','303a45','514238','934f3b','693b37','b08e66','a58761','5c493b','302b30','888a8c','b29b72'],
 'frank_dawn':['34363a','34383a','353338','27292e','353a40','d0c4ac','ab9d81','a38f63','404d50','313a40','b8ab90','938572','665345','313339','85847c','ad996f']}
def badd(j,b,dat,kind,dt,typ,target=None,normalized=False,bounds=False):
 d=np.ascontiguousarray(dat,dtype=np.dtype(dt));off=(len(b)+3)&~3;b.extend(b'\0'*(off-len(b)));b.extend(d.tobytes())
 v={'buffer':0,'byteOffset':off,'byteLength':d.nbytes};v.update({'target':target} if target else {})
 vix=len(j['bufferViews']);j['bufferViews'].append(v);ac={'bufferView':vix,'componentType':typ,'count':d.shape[0],'type':kind}
 if normalized:ac['normalized']=True
 if bounds:ac.update(min=d.min(0).reshape(-1).tolist(),max=d.max(0).reshape(-1).tolist())
 k=len(j['accessors']);j['accessors'].append(ac);return k
def repack(j,b):
 # Drop unreferenced payloads/blocks after pruning surfaces or externalizing an image.
 acset=set()
 for m in j.get('meshes',[]):
  for p in m['primitives']:
   acset.update(p['attributes'].values());acset.add(p['indices'])
 for s in j.get('skins',[]):acset.add(s['inverseBindMatrices'])
 assert not j.get('animations')
 aa=sorted(acset);am={v:k for k,v in enumerate(aa)}
 for m in j.get('meshes',[]):
  for p in m['primitives']:
   p['attributes']={f:am[k] for f,k in p['attributes'].items()};p['indices']=am[p['indices']]
 for s in j.get('skins',[]):s['inverseBindMatrices']=am[s['inverseBindMatrices']]
 j['accessors']=[j['accessors'][a] for a in aa]
 vv=sorted(set(x['bufferView'] for x in j['accessors'])|{x['bufferView'] for x in j.get('images',[]) if 'bufferView' in x});vm={v:k for k,v in enumerate(vv)};new=bytearray()
 for i in vv:
  v=j['bufferViews'][i];off=v.get('byteOffset',0);n=v['byteLength'];new.extend(b'\0'*((-len(new))%4));v['byteOffset']=len(new);new.extend(b[off:off+n])
 for x in j['accessors']+j.get('images',[]):
  if 'bufferView' in x:x['bufferView']=vm[x['bufferView']]
 j['bufferViews']=[j['bufferViews'][i] for i in vv];j['buffers'][0]['byteLength']=len(new);return new
def linear(hex):
 s=np.array([int(hex[i:i+2],16)/255 for i in (0,2,4)])
 return np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4)
class Tailor:
 def __init__(self,j,b):
  self.j=j;self.b=b;self.p=j['meshes'][0]['primitives'][0];a=self.p['attributes']
  self.x=arr(j,b,a['POSITION']).copy();I=arr(j,b,self.p['indices']).ravel().reshape(-1,3);self.I=I.copy()
  self.tri=self.x[I].astype(float);self.v0=self.tri[:,0];self.e1=self.tri[:,1]-self.v0;self.e2=self.tri[:,2]-self.v0
  det=self.e1[:,0]*self.e2[:,1]-self.e1[:,1]*self.e2[:,0];self.valid=np.abs(det)>1e-11;self.den=np.where(self.valid,det,1.)
  self.J=arr(j,b,a['JOINTS_0']).copy();self.W=arr(j,b,a['WEIGHTS_0']).astype(float)
  if j['accessors'][a['WEIGHTS_0']]['componentType']!=5126:self.W/=np.iinfo(arr(j,b,a['WEIGHTS_0']).dtype).max
  self.verts=[];self.col=[];self.norm=[];self.js=[];self.ws=[];self.faces=[];self.contact={}
 def point(self,x,y,z):
  key=(round(float(x),6),round(float(y),6))
  if key not in self.contact:
   dx=x-self.v0[:,0];dy=y-self.v0[:,1]
   u=(dx*self.e2[:,1]-dy*self.e2[:,0])/self.den;v=(self.e1[:,0]*dy-self.e1[:,1]*dx)/self.den
   ok=self.valid&(u>=-1e-5)&(v>=-1e-5)&(u+v<=1.00001)
   zz=self.v0[:,2]+u*self.e1[:,2]+v*self.e2[:,2];zz=np.where(ok,zz,-np.inf);k=int(np.argmax(zz))
   if not ok[k]:raise ValueError('no garment projection at '+repr(key))
   wts=collections.Counter()
   for idx,c in zip(self.I[k],(1-u[k]-v[k],u[k],v[k])):
    for bone,w in zip(self.J[idx],self.W[idx]):
     wts[int(bone)]+=w*max(c,0)
   vals=sorted(wts.items(),key=lambda v:(-v[1],v[0]))[:4];vals += [(0,0)]*(4-len(vals));total=sum(w for _,w in vals);self.contact[key]=(float(zz[k]),[a for a,_ in vals],[w/total for _,w in vals])
  h,bones,w=self.contact[key];return np.array([x,y,h+z]),bones,w
 def face(self,seq,col):
  pos=np.array([r[0] for r in seq]);n=np.cross(pos[1]-pos[0],pos[2]-pos[0]);nn=np.linalg.norm(n)
  if nn<1e-10:return
  n/=nn;inds=[]
  for pt,bone,ws in seq:
   inds.append(len(self.verts));self.verts.append(pt);self.js.append(bone);self.ws.append(ws);self.norm.append(n);self.col.append(np.rint(np.append(linear(col),1)*255).astype('u1'))
  self.faces.extend(inds)
 def patch(self,poly,col,edge='393b3b',h=.004):
  poly=np.array(poly,dtype=float);center=poly.mean(0);inner=center+(poly-center)*.88
  if (poly[1,0]-poly[0,0])*(poly[2,1]-poly[0,1])-(poly[1,1]-poly[0,1])*(poly[2,0]-poly[0,0])<0:poly=poly[::-1];inner=inner[::-1]
  try:
   low=[self.point(*p,.0016) for p in poly];high=[self.point(*p,h) for p in inner];mid=self.point(*center,h+.00045)
  except ValueError:return # optional verge: don't bridge empty space
  for i in range(len(poly)):
   k=(i+1)%len(poly);self.face([mid,high[i],high[k]],col);self.face([low[i],low[k],high[k]],edge);self.face([low[i],high[k],high[i]],edge)
 def seam(self,a,b,width,col,z=.0045):
  a=np.array(a);b=np.array(b);v=b-a;perp=np.array([-v[1],v[0]])*width/(2*np.linalg.norm(v));self.patch([a-perp,b-perp,b+perp,a+perp],col,col,z)
 def disc(self,x,y,rx,ry,col,z=.005,n=9):
  self.patch([(x+rx*math.cos(i*2*math.pi/n),y+ry*math.sin(i*2*math.pi/n)) for i in range(n)],col,'484941',z)
 def costume(self,who):
  if who=='dexter':
   # Breathable panels sit on the MASK, below the eyes; one warm pin and discreet paired slots.
   for s in [-1,1]:
    self.patch([(s*.012,1.610),(s*.042,1.624),(s*.068,1.619),(s*.070,1.589),(s*.039,1.557),(s*.012,1.572)],'4a555a','272d34',.004)
    for k in range(3):self.seam((s*(.026+.003*k),1.578+.010*k),(s*(.051+.004*k),1.585+.010*k),.0028,'282c31',.0058)
    self.disc(s*.059,1.610,.0036,.0035,'ae9b80',.0063,6)
   for s in [-1,1]:
    # Sculpted shoulder facings and enclosing hem, not a neon paint streak.
    self.patch([(s*.119,1.497),(s*.171,1.494),(s*.204,1.472),(s*.197,1.451),(s*.153,1.453),(s*.122,1.471)],'46515b','30353b',.006)
    self.seam((s*.134,1.475),(s*.180,1.463),.0031,'9c9e90',.008)
  elif who=='mara':
   # Double-stitched mechanic's lapel, raised pen loops and a worn shop badge.
   self.patch([(-.145,1.477),(-.094,1.493),(-.057,1.460),(-.071,1.394),(-.094,1.376),(-.116,1.430)],'748c89','48545a',.0055)
   self.patch([(.068,1.448),(.138,1.438),(.134,1.394),(.093,1.383),(.068,1.403)],'637a78','425554',.0055)
   self.seam((.074,1.437),(.131,1.430),.004,'b6a584',.008)
   self.disc(.100,1.409,.011,.010,'b4a183',.008,10)
   self.seam((-.114,1.465),(-.087,1.431),.0035,'b8baaa',.0075)
   self.seam((-.117,1.454),(-.093,1.424),.0024,'9bad9f',.0075)
  elif who=='frank_dawn':
   for s in [-1,1]:
    self.patch([(s*.061,1.494),(s*.121,1.482),(s*.154,1.442),(s*.123,1.421),(s*.131,1.409),(s*.045,1.300)],'414e50','2b3738',.006)
    self.seam((s*.112,1.445),(s*.058,1.346),.0034,'a09378',.008)
   for iy in range(3):self.disc(.018,1.277-iy*.056,.0065,.0065,'9b8968',.008)
   self.disc(.098,1.388,.014,.014,'9e916e',.0085,12)
   self.seam((.097,1.389),(.098,1.396),.0024,'41484a',.0097)
  else:
   s=-1 if who=='young_dexter' else 1
   self.patch([(s*.060,1.435),(s*.151,1.434),(s*.146,1.366),(s*.103,1.345),(s*.069,1.366)],'56686b' if s<0 else '73564e','374044',.006)
   self.seam((s*.072,1.421),(s*.142,1.416),.0042,'c3ab87',.008)
   self.disc(s*.103,1.397,.006,.006,'a79571',.008)
   for k in range(2 if s<0 else 3):
    self.seam((-s*.073,1.44-.013*k),(-s*.110,1.425-.013*k),.004,'849b9e' if s<0 else 'bd9c74',.0075)
 def bake(self):
  assert len(self.faces)>72
  j=self.j;b=self.b;i=len(j.setdefault('materials',[]));j['materials'].append({'name':'fitted_matte_trim','pbrMetallicRoughness':{'metallicFactor':.17,'roughnessFactor':.69},'doubleSided':False})
  ats={};ats['POSITION']=badd(j,b,self.verts,'VEC3','<f4',5126,34962,bounds=True);ats['NORMAL']=badd(j,b,self.norm,'VEC3','<f4',5126,34962)
  ats['COLOR_0']=badd(j,b,self.col,'VEC4','u1',5121,34962,normalized=True);ats['JOINTS_0']=badd(j,b,self.js,'VEC4','<u2',5123,34962);ats['WEIGHTS_0']=badd(j,b,self.ws,'VEC4','<f4',5126,34962)
  return {'attributes':ats,'indices':badd(j,b,self.faces,'SCALAR','<u2',5123,34963,bounds=True),'material':i,'mode':4}
def compact_geometry(j,b):
 # The derivative should not retain an invisible halo's bounds or hidden goggles/vertices.
 for m in j['meshes']:
  for p in m['primitives']:
   indices=arr(j,b,p['indices']).ravel();used,new=np.unique(indices,return_inverse=True)
   if len(used)==len(arr(j,b,p['attributes']['POSITION'])):continue
   indices[:]=new.astype(indices.dtype);ia=j['accessors'][p['indices']];ia['min']=[0];ia['max']=[len(used)-1]
   for k,ix in p['attributes'].items():
    a=j['accessors'][ix];v=arr(j,b,ix);left=v[used].copy();v[:len(left)]=left;a['count']=len(left)
    if 'min'in a:a['min']=left.min(0).tolist();a['max']=left.max(0).tolist()
def externalize(j,b,src,dst):
 cands={hashlib.sha256(p.read_bytes()).digest():p for p in sorted(src.parent.iterdir()) if p.suffix in ['.png','.jpg']}
 for im in j.get('images',[]):
  v=j['bufferViews'][im['bufferView']];out=bytes(b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]);p=cands[hashlib.sha256(out).digest()]
  im['uri']=os.path.relpath(p,dst.parent);del im['bufferView'];im.pop('mimeType',None)
def wardrobe(src,dst,who):
 j,b=load(src);oldmat=copy.deepcopy(j['materials'][0]);p=j['meshes'][0]['primitives'][0];at=p['attributes'];pos=arr(j,b,at['POSITION']);idx=arr(j,b,p['indices']).ravel().reshape(-1,3);xx=pos[idx]
 # Nilo's ornamental goggles and Frank's radiant crown are independent closed mesh islands.
 # Remove only these garments in these DERIVATIVES; invisible gameplay/collision bodies stay unchanged.
 if who=='frank_dawn':
  take=~((xx[:,:,2]<-.319).all(1)&(xx[:,:,1]>1.57).all(1))
  # The crown perimeter sits partially lower than the rays; drop all crown/stand parts from back if entirely there.
  take&=~((xx[:,:,2]<-.318).all(1)&(xx[:,:,1]>1.36).all(1))
  keep_indices(j,b,p,take);print(who,'ceremonial faces removed',int((~take).sum()))
  # The emissive clock hands/rays are a second combat-only surface. A civilian never telegraphs.
  prims=j['meshes'][0]['primitives'];boss_fx=[v for v in prims if j['materials'][v['material']]['name']=='telegraph_glow']
  assert len(boss_fx)==1 and j['accessors'][boss_fx[0]['indices']]['count']==454*3
  prims.remove(boss_fx[0]);print(who,'boss-only VFX faces removed',454)
  for m in j['materials']:
   if 'emissiveFactor' in m:
    m['emissiveFactor']=[.13,.13,.13];m.get('extensions',{}).get('KHR_materials_emissive_strength',{})['emissiveStrength']=.42
 else:
  take=~((xx[:,:,1]>1.730).all(1));keep_indices(j,b,p,take);print(who,'goggle faces removed',int((~take).sum()))
  # Give the boys different, younger head proportions without changing skeleton rest/bind poses.
  for pr in j['meshes'][0]['primitives']:
   a=pr['attributes'];pt=arr(j,b,a['POSITION']);x,y,z=pt.T.copy();w=np.clip((y-1.5)/.13,0,1)*np.clip((.24-np.abs(x))/.08,0,1)
   sx=1.+(.086 if who=='young_dexter' else .043)*w;sz=1.+(.048 if who=='young_dexter' else .025)*w
   pt[:,0]=x*sx;pt[:,2]=z*sz;pt[:,1]=y+w*(y-1.57)*(.044 if who=='young_dexter' else .025)
   # Mild form change; renormalize the inverse-transpose local normals.
   norm=arr(j,b,a['NORMAL']);norm[:,0]/=sx;norm[:,2]/=sz;norm[:]=norm/np.maximum(np.linalg.norm(norm,axis=1,keepdims=True),1e-9)
   if 'TANGENT'in a:
    tan=arr(j,b,a['TANGENT']);v=tan[:,:3].copy();v[:,0]*=sx;v[:,2]*=sz;v-=norm*np.sum(v*norm,axis=1,keepdims=True);tan[:,:3]=v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-9)
   acc=j['accessors'][a['POSITION']];acc['min']=pt.min(0).tolist();acc['max']=pt.max(0).tolist()
  j['materials'][0]['emissiveFactor']=[.16,.16,.16]
 # Repaint clothes only. Keep luminance variation, panel edging & stitch detail from the woven atlas.
 externalize(j,b,src,dst);m=j['materials'][0];tex=j['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source'];im=j['images'][tex]
 old=np.array(Image.open(dst.parent/im['uri']).convert('RGB'));h,w=old.shape[:2];out=old.copy()
 for k,col in enumerate(YOUTH[who]):
  ys=slice(k//4*h//4,(k//4+1)*h//4);xs=slice(k%4*w//4,(k%4+1)*w//4);tile=old[ys,xs].astype(float)
  lum=tile@np.array([.2126,.7152,.0722]);grain=np.clip(lum-np.median(lum),-52,50)*.7;rgb=np.array([int(col[i:i+2],16) for i in (0,2,4)])
  out[ys,xs]=np.clip(rgb+grain[:,:,None],0,255).astype('u1')
 palette=dst.with_name(dst.stem+'_cloth.jpg');Image.fromarray(out).save(palette,quality=90,subsampling=0,optimize=True);im['uri']=palette.name;im['name']=who+'_cloth'
 compact_geometry(j,b);t=Tailor(j,b);t.costume(who);j['meshes'][0]['primitives'].append(t.bake());j['meshes'][0]['name']=dst.stem
 j['asset'].setdefault('extras',{}).update(original_cast_finish=who,derived_from=src.name)
 b=repack(j,b);save(dst,j,b);print(dst.name,dst.stat().st_size,'bytes',len(t.faces)//3,'fitted faces')
def detail(src,dst,who):
 j,b=load(src);t=Tailor(j,b);t.costume(who);p=t.bake();mat=j['materials'][p['material']];p['material']=0;j['materials']=[mat];j['meshes']=[{'name':who+'_fitted_finish','primitives':[p]}]
 for key in ['images','textures','samplers','extensionsUsed','extensionsRequired']:j.pop(key,None)
 j['asset']['extras']={'original_cast_finish':who,'derived_from':src.name};b=repack(j,b);save(dst,j,b);print(dst.name,dst.stat().st_size,'bytes',len(t.faces)//3,'fitted faces')
if __name__=='__main__':
 for who in ('young_dexter','young_orin'):
  src=MODELS/'npc_ito_child/bs3d_npc_ito_child.glb';wardrobe(src,src.with_name('bs3d_'+who+'.glb'),who)
 src=MODELS/'pawnbroker/bs3d_boss_pawnbroker.glb';wardrobe(src,src.with_name('bs3d_frank_dawn.glb'),'frank_dawn')
 for who,f in [('dexter','debtor/bs3d_hero_debtor.glb'),('mara','npc_mara_real/bs3d_npc_mara_real.glb')]:
  s=MODELS/f;detail(s,s.with_name('bs3d_'+who+'_fitted_trim.glb'),who)
