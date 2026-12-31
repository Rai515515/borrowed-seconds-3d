#!/usr/bin/env bash
# Browser twin of the actual working tree, without overwriting the Android project.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
TWIN="${1:?Usage: build_current_web.sh /path/to/new-web-twin /path/to/new-export-folder}"
OUT="${2:?Missing export folder}"
if [ -e "$TWIN" ] || [ -e "$OUT" ]; then
  echo "Use fresh twin and output folders; refusing to overwrite." >&2; exit 2
fi
mkdir -p "$TWIN" "$OUT"
python3 - "$ROOT" "$TWIN" <<'PY'
import pathlib, shutil, sys
src,dst=map(pathlib.Path,sys.argv[1:])
shutil.copytree(src,dst,dirs_exist_ok=True,ignore=shutil.ignore_patterns('.git','.godot','build','__pycache__'))
p=dst/'project.godot'
s=p.read_text().replace('"4.7", "Mobile"','"4.7", "GL Compatibility"').replace('renderer/rendering_method="mobile"','renderer/rendering_method="gl_compatibility"').replace('renderer/rendering_method.mobile="mobile"','renderer/rendering_method.mobile="gl_compatibility"').replace('anti_aliasing/quality/msaa_3d=2','anti_aliasing/quality/msaa_3d=0')
s=s.replace('textures/vram_compression/import_etc2_astc=true','textures/vram_compression/import_etc2_astc=true\ntextures/vram_compression/import_s3tc_bptc=true')
s=s.replace('anti_aliasing/quality/msaa_3d=0','anti_aliasing/quality/msaa_3d=0\nscaling_3d/mode=0\nscaling_3d/scale=0.8\nlimits/opengl/max_lights_per_object=4')
p.write_text(s)
# Existing Web preset is unthreaded and tuned for browser compatibility.
preset=dst/'export_presets.cfg'
web=(src/'tools/web/web_preset.cfg').read_text().replace('[preset.1','[preset.0')
web=web.replace('vram_texture_compression/for_mobile=false','vram_texture_compression/for_mobile=true')
# keep the same files out of the browser build as out of the Android one
import re
skip=re.search(r'^exclude_filter=.*$',(src/'export_presets.cfg').read_text(),re.M)
if skip:
    extra=[x.strip() for x in skip.group(0).split('"')[1].split(',') if x.strip().endswith(('.png','.jpg'))]
    web=re.sub(r'^exclude_filter="(.*)"$',lambda m:'exclude_filter="%s"'%', '.join([m.group(1)]+extra),web,flags=re.M)
preset.write_text(web)
PY
cd "$TWIN"
"$GODOT_BIN" --headless --import > "$OUT/import.log" 2>&1
# First import of a fresh project can report the not-yet-imported UI font; require a clean repeat.
"$GODOT_BIN" --headless --import > "$OUT/import-retry.log" 2>&1
if grep -qE 'ERROR|Parse Error' "$OUT/import-retry.log"; then
  cat "$OUT/import-retry.log"; exit 3
fi
"$GODOT_BIN" --headless --export-release Web "$OUT/index.html" > "$OUT/export.log" 2>&1
if grep -qE 'ERROR|Parse Error' "$OUT/export.log"; then
  cat "$OUT/export.log"; exit 4
fi
test -s "$OUT/index.html" && test -s "$OUT/index.js" && test -s "$OUT/index.wasm" && test -s "$OUT/index.pck"
echo "Browser export complete."
ls -lh "$OUT"/index.*
