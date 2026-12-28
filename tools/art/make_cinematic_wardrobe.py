"""Generate four original wardrobe variants from the game's own GLBs.
Only clothing texture/positions/material properties change: skin, animation
channels, joints and weights remain byte-identical. Reproducible, no paid art.
"""
from pathlib import Path
import io,json,struct
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
ASSETS=ROOT/'assets/models'
# 4x4 swatch atlas. Subdued cloth colours with distinct jacket linings,
# seams and trim, retaining the original cloth grain.
PALETTES={
 'dexter_workshop': ['69513e','343f45','65727a','b1b1a0','718f8c','ac8870','6b5147','303a3f','4c4740','344047','999e98','303842','7f918f','805d45','454653','30383c'],
 'dexter_dawn': ['7d806f','425b61','678f8b','d4c8a9','80b7ac','be9a64','4c736d','414e54','64766e','3d5055','b4bfae','3c444e','8baba2','af9471','53666c','39474d'],
 'mara_workshop': ['845e56','6b918d','ae8269','181e23','c6baa0','7c9f9b','34414a','83977b','a87c52','855941','464e63','353c45','655245','3c4145','969b97','a58b59'],
 'mara_dawn': ['b48e70','80bcb4','d6ad88','273b42','e3d6bb','85b9b2','637d7d','a9c4a0','b8a785','928269','506b72','53666f','8e7660','485e65','b6c5b8','c2a477'],
}
def load_glb(p):
 raw=p.read_bytes(); magic,version,total=struct.unpack_from('<4sII',raw,0);assert magic==b'glTF' and version==2 and total==len(raw)
 n,t=struct.unpack_from('<I4s',raw,12);assert t==b'JSON';j=json.loads(raw[20:20+n]);off=20+n
 n,t=struct.unpack_from('<I4s',raw,off);assert t==b'BIN\0';return j,bytearray(raw[off+8:off+8+n])
def image_data(j,b,idx):
 v=j['bufferViews'][j['images'][idx]['bufferView']]
 return bytes(b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])
def remap(src,pal):
 a=np.array(Image.open(io.BytesIO(src)).convert('RGBA'));h,w=a.shape[:2];assert h%4==0 and w%4==0
 for k,col in enumerate(pal):
  y=k//4;x=k%4; tile=a[y*h//4:(y+1)*h//4,x*w//4:(x+1)*w//4]
  rgb=tile[:,:,:3].astype(np.float32); lum=rgb@np.array([.2126,.7152,.0722],np.float32)
  grain=np.clip(lum-np.median(lum),-24,24)*.7
  base=np.array([int(col[i:i+2],16) for i in (0,2,4)],np.float32)
  tile[:,:,:3]=np.clip(base+grain[:,:,None],0,255).astype(np.uint8)
 out=io.BytesIO();Image.fromarray(a).save(out,format='PNG',optimize=True);return out.getvalue()
def append_image(j,b,index,data,name):
 while len(b)%4:b.append(0)
 off=len(b); b.extend(data)
 j['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(data)})
 j['images'][index]['bufferView']=len(j['bufferViews'])-1;j['images'][index]['mimeType']='image/png';j['images'][index]['name']=name
def tailor(j,b,amount):
 # Change only the coat hem/waist silhouette, fading out near arm seam,
 # skin/feet and joints. All bone weights and texture UVs untouched.
 p=j['meshes'][0]['primitives'][0];a=j['accessors'][p['attributes']['POSITION']];v=j['bufferViews'][a['bufferView']]
 assert a['type']=='VEC3' and a['componentType']==5126 and not a.get('sparse')
 start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',12)
 xyz=np.ndarray((a['count'],3),dtype='<f4',buffer=b,offset=start,strides=(stride,4))
 x,y,z=xyz[:,0].copy(),xyz[:,1].copy(),xyz[:,2].copy()
 w=np.exp(-((y-.94)/.29)**2)*np.exp(-((np.abs(x))/.39)**4)*np.minimum(1,np.maximum(0,(y-.37)/.18))
 xyz[:,0]=x*(1+amount*w);xyz[:,2]=z*(1+amount*.65*w)
 a['min']=xyz.min(axis=0).tolist();a['max']=xyz.max(axis=0).tolist()
def save(j,b,path):
 while len(b)%4:b.append(0)
 j['buffers'][0]['byteLength']=len(b)
 raw=json.dumps(j,separators=(',',':'),ensure_ascii=True).encode()
 raw+=b' '*((-len(raw))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(raw)+8+len(b))+struct.pack('<I4s',len(raw),b'JSON')+raw+struct.pack('<I4s',len(b),b'BIN\0')+b)
def make(src,who,scene,amount):
 j,b=load_glb(src);mat=j['materials'][0];tex=j['textures'][mat['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
 data=remap(image_data(j,b,tex),PALETTES[who+'_'+scene])
 tailor(j,b,amount)
 append_image(j,b,tex,data,who+'_'+scene+'_wardrobe_basecolor')
 mat['pbrMetallicRoughness']['roughnessFactor']=.88;mat['pbrMetallicRoughness']['metallicFactor']=.14
 mat['emissiveFactor']=[.30,.33,.30];mat.get('extensions',{}).get('KHR_materials_emissive_strength',{})['emissiveStrength']=.38
 if len(j['materials'])>2:
  t=j['materials'][2];t['emissiveFactor']=[.12,.14,.12];t.get('extensions',{}).get('KHR_materials_emissive_strength',{})['emissiveStrength']=.22
 j['asset']['extras']={'wardrobe':who+'_'+scene,'source':src.name,'geometry':'tailored coat hem; original bones, weights and skin kept'}
 out=src.with_name(src.stem+'_'+scene+'.glb');save(j,b,out)
 # Verify unchanged rig structure and image metadata.
 jj,bb=load_glb(out); old,_=load_glb(src)
 assert jj['skins']==old['skins'] and jj['nodes']==old['nodes'] and jj.get('animations',[])==old.get('animations',[])
 assert jj['materials'][1]==old['materials'][1]
 print(out.relative_to(ROOT),out.stat().st_size,flush=True)
if __name__=='__main__':
 for who,rel in [('dexter','debtor/bs3d_hero_debtor.glb'),('mara','npc_mara_real/bs3d_npc_mara_real.glb')]:
  for sc,amt in [('workshop',.075),('dawn',-.06)]:make(ASSETS/rel,who,sc,amt)
