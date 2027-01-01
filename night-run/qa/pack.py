sources={'hero': 'debtor/bs3d_hero_debtor', 'anim': 'anims/bs3d_anims_debtor_p5', 'clocker': 'clocker/bs3d_enemy_clocker', 'collector': 'collector/bs3d_boss_collector', 'regent': 'pawnbroker/bs3d_boss_pawnbroker', 'blade': 'chrono_blade/bs3d_weapon_chrono_blade'}
import json,struct,gzip
for name in 'hero anim blade clocker collector regent'.split():
 f=open('../assets/models/'+sources[name]+'.glb','rb');f.seek(12);n=struct.unpack("I",f.read(4))[0];f.read(4);g=json.loads(f.read(n));f.read(8);d=f.read();out=bytearray()
 keep=set()
 for m in g.get('meshes',[]):
  for p in m['primitives']:
   p['attributes'].pop('TANGENT',None)
   for i in [*p['attributes'].values(),p['indices']]:keep.add(g['accessors'][i]['bufferView'])
 for a in g.get('animations',[]):
  for c in a['channels']:
   if c['target']['path']=='scale':continue
   s=a['samplers'][c['sampler']]
   for i in [s['input'],s['output']]:keep.add(g['accessors'][i]['bufferView'])
 for m in g.get('materials',[]):
  for tex in [m.get('emissiveTexture'),m['pbrMetallicRoughness'].get('baseColorTexture')]:
   if tex and name!='blade':keep.add(g['images'][g['textures'][tex['index']]['source']]['bufferView'])
 for i,v in enumerate(g['bufferViews']):
  if i not in keep:g['bufferViews'][i]=None;continue
  j=v.get('byteOffset',0);v['byteOffset']=len(out);out+=d[j:j+v['byteLength']];out+=bytes(-len(out)%4)
 h=json.dumps(g,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
 raw=struct.pack('<I',len(h))+h+out
 r=gzip.compress(raw,mtime=0);print(name,len(raw),len(r));open('r9/'+name+'.bin','wb').write(r)
