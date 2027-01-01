import json,re,shutil,hashlib,sys
from pathlib import Path
root=Path(sys.argv[1])
base=root/'s8r'
out=root/'s9'
out.mkdir(exist_ok=True)
shutil.copyfile('tools/s9/index.html',out/'index.html')
html=(base/'index.html').read_text()
html=html.replace('bs3d_s8r_preview','bs3d_s9_preview').replace('S8-R preview v0.0.7 · 06cd50a','S9 · '+sys.argv[2][:8]).replace('bs3d_s8r_diag','bs3d_s9_diag')
for name in ['SpaceGrotesk-500.ttf','Oxanium-600.ttf','index.png','index.icon.png','index.apple-touch-icon.png']:
 html=html.replace(name,'../s8r/'+name)
loader=(base/'chunk-loader.js').read_text()
meta=json.loads(re.search('const manifest = (.*);',loader)[1])
web=Path('build/web')
shutil.copyfile(web/'index.js',out/'index.js')
for script in ('index.audio.worklet.js','index.audio.position.worklet.js'):
 shutil.copyfile(web/script,out/script)
for name,info in meta['files'].items():
 f=web/name
 h=hashlib.sha256()
 info.update(size=f.stat().st_size,parts=[])
 html=re.sub('("'+re.escape(name)+'":)[0-9]+',lambda m:m[1]+str(info['size']),html)
 with f.open('rb') as stream:
  while data:=stream.read(meta['chunkSize']):
   sha=hashlib.sha256(data).hexdigest()
   h.update(data)
   path=sha+'.bin'
   (out/path).write_bytes(data)
   info['parts'].append(dict(path=path,size=len(data),sha256=sha))
 info['sha256']=h.hexdigest()
 print(name,info['size'],h.hexdigest())
(out/'game.html').write_text(html)
(out/'chunk-loader.js').write_text(re.sub('const manifest = .*;',lambda m:'const manifest = '+json.dumps(meta)+';',loader))

