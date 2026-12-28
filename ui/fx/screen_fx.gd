class_name ScreenFx
extends ColorRect
## The edge of the screen tells you how you stand: red minute marks crawl backwards while you owe, blue ones run while you
## borrow, a red flash when you are hit, a slow beat when you are nearly dead. Hidden (and free) when nothing is wrong.
const SHADER := "shader_type canvas_item;
uniform float aspect = 1.78; uniform float spin = 0.0; uniform float owe = 0.0; uniform float hit = 0.0; uniform float borrow = 0.0; uniform float low = 0.0; uniform float glitch = 0.0;
uniform vec4 debt : source_color; uniform vec4 time_col : source_color; uniform vec4 glitch_col : source_color;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = max(abs(p.x), abs(p.y));
	float r = length(p * vec2(1.0, 0.92));
	float vig = smoothstep(0.78, 1.42, r);
	float a = atan(p.x * aspect, -p.y) / TAU * 60.0 + spin;
	float m = abs(fract(a) - 0.5);
	float five = step(0.5, abs(mod(floor(a), 5.0)) < 0.5 ? 1.0 : 0.0);
	float mark = (1.0 - smoothstep(0.09, 0.13 + five * 0.06, m)) * smoothstep(0.985 - five * 0.045, 1.0 - five * 0.03, edge);
	float red = clamp(owe * (vig * 0.75 + mark) + hit * vig * 1.1 + low * vig * 0.85, 0.0, 1.0);
	float blue = clamp(borrow * (vig * 0.35 + mark * 0.9), 0.0, 1.0);
	float al = max(red, blue) * 0.82;
	vec3 tone = mix(time_col.rgb, debt.rgb, red / max(red + blue, 0.001));
	// Sparse, steady violet marks show the local glitch without a rapid flash.
	float notch = step(0.82, edge) * step(0.78, fract((p.y + 1.0) * 12.0 + spin * 0.12));
	tone = mix(tone, glitch_col.rgb, clamp(glitch * (mark * 0.8 + notch * 0.35), 0.0, 0.85));
	COLOR = vec4(tone, al);
}"
var _hit: float = 0.0
var _spin: float = 0.0
var _t: float = 0.0
var _hp: float = -1.0
var _owe: float = 0.0
var _borrow: float = 0.0
var mat: ShaderMaterial

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("hud_underlay", true)
	mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	mat.set_shader_parameter("debt", Ui.DEBT)
	mat.set_shader_parameter("time_col", Ui.TIME)
	mat.set_shader_parameter("glitch_col", Ui.GLITCH)
	material = mat
	visible = false

func step(delta: float, health: HealthComponent) -> void:
	_t += delta
	var k := 1.0
	if health != null:
		if _hp >= 0.0 and health.current < _hp - 0.5:
			_hit = clampf((_hp - health.current) / 30.0, 0.45, 1.0)
		_hp = health.current
		k = health.current / health.max_health
	_hit = maxf(_hit - delta * 2.6, 0.0)
	_owe = move_toward(_owe, clampf(TimeDebt.debt / TimeDebt.credit_line, 0.0, 1.0) * 0.8 + (0.2 if TimeDebt.debt > 0.05 else 0.0), delta * 2.0)
	_borrow = move_toward(_borrow, 1.0 if TimeDebt.overclock else 0.0, delta * 5.0)
	_spin += delta * (-(1.5 + 5.0 * _owe) if _owe > 0.02 else 9.0 * _borrow)
	var beat := pow(maxf(sin(_t * 5.2), 0.0), 3.0)
	var low := clampf((0.30 - k) / 0.30, 0.0, 1.0) * (0.45 + 0.55 * beat) if k > 0.0 else 0.0
	visible = _hit + _owe + _borrow + low > 0.01     # a full-screen layer at alpha 0 still costs fill rate
	if visible:
		mat.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
		mat.set_shader_parameter("spin", _spin)
		mat.set_shader_parameter("owe", _owe * (0.75 + 0.25 * sin(_t * 6.0)))
		mat.set_shader_parameter("hit", _hit)
		mat.set_shader_parameter("borrow", _borrow)
		mat.set_shader_parameter("low", low)
		mat.set_shader_parameter("glitch", 1.0 if TimeDebt.debt >= TimeDebt.PURPLE_AT and TimeDebt.glitch_radius > 0.0 else 0.0)
