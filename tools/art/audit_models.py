"""Audit every project GLB, including archived/reference models, at accessor level.
Usage: python tools/art/audit_models.py [--root .] [--json report.json]
No imported godot cache or network is required.
"""
import argparse, collections, hashlib, json, math, struct
from pathlib import Path
import numpy as np

DT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
DIMS={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(p):
 b=p.read_bytes();m,ver,n=struct.unpack_from('<4sII',b);assert(m,ver,n)==(b'glTF',2,len(b)),p
 n,t=struct.unpack_from('<I4s',b,12);assert t==b'JSON';j=json.loads(b[20:20+n]);o=20+n;n,t=struct.unpack_from('<I4s',b,o);assert t==b'BIN\0';return j,bytearray(b[o+8:o+8+n])
def arr(j,b,i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];dt=np.dtype(DT[a['componentType']]);d=DIMS[a['type']]
 assert not a.get('sparse') and v['buffer']==0
 return np.ndarray((a['count'],d),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*d),dt.itemsize))
def audit(path):
 j,b=load(path);r=collections.Counter();bad=[]
 def issue(n,v):
  if v:r[n]+=int(v)
 for k,v in enumerate(j['bufferViews']):
  assert v.get('byteOffset',0)+v['byteLength']<=len(b)
 for s in j.get('skins',[]):
  assert all(0<=x<len(j['nodes']) for x in s['joints']);assert len(s['joints'])==len(arr(j,b,s['inverseBindMatrices']))
 for m in j.get('meshes',[]):
  for p in m['primitives']:
   assert p.get('mode',4)==4
   a=p['attributes'];x=arr(j,b,a['POSITION']);n=arr(j,b,a['NORMAL']) if 'NORMAL' in a else None
   I=arr(j,b,p['indices']).ravel() if 'indices' in p else np.arange(len(x));tri=I.reshape(-1,3).astype(np.int32);assert I.max()<len(x)
   assert np.isfinite(x).all(); av=j['accessors'][a['POSITION']];assert np.allclose(x.min(0),av['min'],atol=1e-4) and np.allclose(x.max(0),av['max'],atol=1e-4)
   xyz=x[tri].astype(float);g=np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0]);area=np.linalg.norm(g,axis=1)
   # Exact/near-exact zero only; never treat a valid thin filigree as a defect.
   issue('collapsed_faces',np.sum(area<=1e-13))
   # Count identical indexed faces without merging close surfaces or material splits.
   issue('repeated_index_faces',len(tri)-len(np.unique(np.sort(tri,axis=1),axis=0)))
   if n is not None:
    assert np.isfinite(n).all();ln=np.linalg.norm(n,axis=1);issue('invalid_normals',np.sum((ln<0.98)|(ln>1.02)))
   if 'JOINTS_0' in a:
    w=arr(j,b,a['WEIGHTS_0']).astype(float);wt=j['accessors'][a['WEIGHTS_0']]
    if wt['componentType']!=5126:w/=np.iinfo(np.dtype(DT[wt['componentType']])).max
    issue('bad_weight_sum',np.sum(np.abs(w.sum(axis=1)-1)>.002));r['weighted_vertices']+=len(w)
    bones=arr(j,b,a['JOINTS_0']);lim=max(len(z['joints']) for z in j['skins']);assert not np.any(bones[w>0]>=lim)
   r['triangles']+=len(tri);r['vertices']+=len(x);r['surfaces']+=1
 for mat in j.get('materials',[]):
  orm=mat.get('pbrMetallicRoughness',{}).get('metallicRoughnessTexture')
  if orm and not mat.get('occlusionTexture'):
   tex=j['textures'][orm['index']];im=j['images'][tex['source']]
   if 'orm' in im.get('name','').lower():r['unbound_packed_ao']+=1
 r['meshes']=len(j.get('meshes',[]));r['skins']=len(j.get('skins',[]))
 return dict(r)
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[2]);p.add_argument('--json',type=Path);args=p.parse_args()
 root=args.root.resolve();rows={}
 for path in sorted((root/'assets').rglob('*.glb')):
  rows[str(path.relative_to(root))]=audit(path)
 active={k:v for k,v in rows.items() if k.startswith('assets/models/') and all(x not in k for x in ('/_old_v1/','/anims/'))}
 print(f"{len(rows)} GLBs checked; {len(active)} active project visual assets (archive and animation/reference sources excluded from active totals).")
 print(dict(sum((collections.Counter(v) for v in active.values()),collections.Counter())))
 if args.json:args.json.write_text(json.dumps(rows,indent=2)+'\n')
if __name__=='__main__':main()
