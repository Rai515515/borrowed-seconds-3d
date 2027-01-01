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
put('application','config/use_custom_user_dir','true')
put('application','config/custom_user_dir_name','"bs3d_s9_preview"')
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
