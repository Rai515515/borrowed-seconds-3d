#!/usr/bin/env bash
# Rebuild the browser twin from the committed draft2 branch. Safe to re-run.
# Usage: tools/web/make_web_twin.sh            (TWIN=... to use another folder)
set -euo pipefail
SRC=${SRC:-draft2}
TWIN=${TWIN:-$HOME/borrowed-seconds-3d-web}
cd "$TWIN"
if [ -n "$(git status --porcelain)" ]; then
  echo "The twin has uncommitted changes; commit or set them aside first." >&2
  exit 1
fi
if git show-ref --verify --quiet refs/heads/web-twin-draft2; then
  git checkout -q web-twin-draft2
else
  git checkout -q -b web-twin-draft2
fi
git rm -rqf .                 # tracked files only; .godot/ and build/ stay
git checkout "$SRC" -- .
python3 - <<'PY'
import re
s = open('project.godot').read()
def put(section, key, value):
    global s
    s = re.sub(r'^%s=.*\n' % re.escape(key), '', s, flags=re.M)
    if '[%s]\n\n' % section not in s:
        s += '\n[%s]\n\n' % section
    s = s.replace('[%s]\n\n' % section, '[%s]\n\n%s=%s\n' % (section, key, value), 1)
for k, v in [('renderer/rendering_method', '"gl_compatibility"'), ('renderer/rendering_method.mobile', '"gl_compatibility"'),
             ('scaling_3d/mode', '0'), ('scaling_3d/scale', '0.7'), ('anti_aliasing/quality/msaa_3d', '0'),
             ('anti_aliasing/quality/screen_space_aa', '0'), ('limits/opengl/max_lights_per_object', '4')]:
    put('rendering', k, v)
put('physics', 'common/physics_interpolation', 'true')
put('physics', 'common/max_physics_steps_per_frame', '4')
open('project.godot', 'w').write(s)

p = 'levels/missions/mission_01.tscn'
s = open(p).read()
last = list(re.finditer(r'^\[ext_resource .*\]\n', s, flags=re.M))[-1].end()
s = s[:last] + '[ext_resource type="Script" path="res://levels/missions/web_quality.gd" id="webq"]\n' + s[last:]
s = s.rstrip('\n') + '\n\n[node name="WebQuality" type="Node" parent="."]\nscript = ExtResource("webq")\n'
open(p, 'w').write(s)

s = open('export_presets.cfg').read()
if 'name="Web"' not in s:
    n = len(re.findall(r'^\[preset\.\d+\]', s, flags=re.M))
    web = open('tools/web/web_preset.cfg').read().replace('[preset.1', '[preset.%d' % n)
    s = s.rstrip('\n') + '\n\n' + web
    open('export_presets.cfg', 'w').write(s)
PY
godot --headless --import >/dev/null 2>&1
git add -A
git -c user.name=Rahul -c user.email=noreply@example.com commit -qm "web twin: rebuilt from $SRC $(git rev-parse --short "$SRC")

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_015p3tH9SUtYm1GuuxNyXki4" || echo "twin already up to date"
mkdir -p build/web
godot --headless --export-release Web build/web/index.html 2>&1 | grep -E "ERROR|WARNING" | head -10 || true
ls -l build/web
echo "Serve: cd $TWIN/build/web && python3 -m http.server 8060   then open http://127.0.0.1:8060"
