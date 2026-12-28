"""Bake the v7 asset repairs into original active model GLBs; rig/animation/viewport agnostic.
Uses existing art and PBR maps only. No network, Blender install or physical file deletion.
Idempotent. To reproduce: start at v6 commit 8b1872c, copy these tools, run this file.
"""
import argparse, collections, json, struct
from pathlib import Path
import numpy as np
from audit_models import load,arr
def save(path,j,b):
 payload=bytes(b)+bytes((-len(b))%4);j['buffers'][0]['byteLength']=len(b)
 s=json.dumps(j,separators=(',',':')).encode('utf8');s+=b' '*((-len(s))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(s)+len(payload))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(payload),b'BIN\0')+payload)
def keep_indices(j,b,p,keep):
 a=j['accessors'][p['indices']];old=arr(j,b,p['indices']).reshape(-1,3)
 keep=np.asarray(keep,dtype=bool);assert len(keep)==len(old) and np.any(keep)
 if keep.all():return
 left=old[keep].ravel().copy();old.ravel()[:len(left)]=left
 a['count']=int(len(left));a['min']=[int(left.min())];a['max']=[int(left.max())]
def repair(j,b):
 old=j['asset'].get('extras',{})
 if isinstance(old,dict) and old.get('bs3d_quality_pass')==7:return {}
 c=collections.Counter()
 for m in j.get('meshes',[]):
  for p in m['primitives']:
   if p.get('mode',4)!=4 or 'indices' not in p:continue
   a=p['attributes'];x=arr(j,b,a['POSITION']);i=arr(j,b,p['indices']).ravel().reshape(-1,3);xyz=x[i].astype(float);g=np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
   bad=np.linalg.norm(g,axis=1)<=1e-13
   if 'WEIGHTS_0' in a and bad.any():
    w=arr(j,b,a['WEIGHTS_0']);joint=arr(j,b,a['JOINTS_0'])
    for f in np.nonzero(bad)[0]:
     ids=i[f];weights=[{int(k):float(v) for k,v in zip(joint[idx],w[idx]) if v} for idx in ids]
     # In a rest-pose collapse, vertices might legitimately separate under animation.
     # Remove only equal influences across the face, or truly coincident twin corners.
     safe=weights[0]==weights[1]==weights[2] or any(np.array_equal(x[ids[u]],x[ids[v]]) and weights[u]==weights[v] for u,v in [(0,1),(1,2),(2,0)])
     if not safe:bad[f]=False
   if bad.any() and not bad.all():keep_indices(j,b,p,~bad);c['permanently_collapsed_faces_removed']+=int(bad.sum())
 for m in j.get('materials',[]):
  name=m.get('name','').lower();pbr=m.get('pbrMetallicRoughness',{});tx=pbr.get('metallicRoughnessTexture')
  if tx and 'occlusionTexture' not in m:
   im=j['images'][j['textures'][tx['index']]['source']]
   if 'orm' in im.get('name','').lower():
    # R=occlusion, G=roughness, B=metallic. Bind the SAME map/sampler/UV set, not an additional image.
    m['occlusionTexture']={**tx,'strength':.52 if name.endswith('_skin') else .68};c['packed_ao_bound']+=1
  if name.endswith('_skin') and 'normalTexture' in m and m['normalTexture'].get('scale',1.0)>.56:
   # Old 1k noise was disproportionately deep on eyelids, cheeks and lips.
   m['normalTexture']['scale']=.56;c['skin_normals_softened']+=1
  ext=m.get('extensions',{}).get('KHR_materials_emissive_strength',{});e=ext.get('emissiveStrength',1.)
  # Telegraph, boss/pickup cues and action-only emitters are intentionally untouched.
  # Reduce the incandescent grime, garments and background kit trim, NOT all light in a scene.
  cap=None
  if name.startswith('dr_grime') or name.startswith('dr_streak'):cap=.6
  elif name=='env_props':cap=1.5
  elif name in ('env_neon','tower_neon','clocktower_neon','tide_glow','row_glow','tower_glow','env_glow'):cap=1.85
  elif (name.endswith('body_neon') or name in ('mara_real_body','memory_girl_body')) and name!='telegraph_glow':cap=1.7 if name.startswith(('clocker','bailiff','pinger','skipper','ticker','harpooner','rusher','lancer')) else 1.35
  if cap is not None and e>cap:ext['emissiveStrength']=cap;c['idle_emission_rebalanced']+=1
 if c:j['asset'].setdefault('extras',{})['bs3d_quality_pass']=7
 return c
def main():
 p=argparse.ArgumentParser();p.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[2]);a=p.parse_args();root=a.root/'assets/models'
 total=collections.Counter();count=0
 for path in sorted(root.rglob('*.glb')):
  if '_old_v1' in path.parts or 'anims' in path.parts:continue
  j,b=load(path);c=repair(j,b)
  if c:
   save(path,j,b);count+=1;total.update(c);print(path.relative_to(root),dict(c))
 print('models changed:',count,dict(total))
if __name__=='__main__':main()
