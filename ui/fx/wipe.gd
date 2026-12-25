class_name Wipe
extends CanvasLayer
## Every change of place: a clock hand sweeps once round and takes the picture with it, then sweeps again and gives the next one.
const SHADER := "shader_type canvas_item;
uniform float k = 0.0; uniform float open = 0.0; uniform float aspect = 1.78;
uniform vec4 ink : source_color; uniform vec4 hand : source_color; uniform sampler2D seal : filter_linear;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float a = fract(atan(p.x, -p.y) / TAU + 1.0);
	float d = k - a;                       // > 0: the hand has passed here
	float cover = step(0.0, d);
	if (open > 0.5) cover = 1.0 - cover;
	float r = length(p);
	float line = smoothstep(0.012, 0.0, abs(d) * r * 6.28) * step(0.001, k) * step(k, 0.999);
	float glow = smoothstep(0.10, 0.0, open > 0.5 ? -d : d) * cover * step(0.001, k) * step(k, 0.999);
	float s = texture(seal, clamp(p / 0.62 + 0.5, 0.0, 1.0)).a * step(abs(p.x), 0.31) * step(abs(p.y), 0.31);
	vec3 c = ink.rgb + hand.rgb * (glow * 0.35 + s * 0.22);
	c = mix(c, hand.rgb, line);
	COLOR = vec4(c, max(cover, line));
}"
const SHUT_S := 0.30
const OPEN_S := 0.42
static var busy: bool = false
var rect: ColorRect
var mat: ShaderMaterial

## Sweep the picture away, load `path` ("" = this place again), sweep it back. `covered` = the screen is dark already.
static func go(from: Node, path: String, covered: bool = false) -> void:
	if busy:
		return
	busy = true
	var tree := from.get_tree()
	Ambience.sound("wipe")
	var w := Wipe.new()
	tree.root.add_child(w)
	w._run(tree, path, covered)

func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	mat.set_shader_parameter("ink", Ui.INK)
	mat.set_shader_parameter("hand", Ui.TIME)
	mat.set_shader_parameter("seal", Ui.SEAL)
	rect = ColorRect.new()
	rect.material = mat
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(rect)

func _set_k(v: float) -> void:
	mat.set_shader_parameter("k", v)

func _run(tree: SceneTree, path: String, covered: bool) -> void:
	var vs := rect.get_viewport_rect().size
	mat.set_shader_parameter("aspect", vs.x / maxf(vs.y, 1.0))
	_set_k(1.0 if covered else 0.0)
	if not covered:
		var a := create_tween()
		a.tween_method(_set_k, 0.0, 1.0, SHUT_S).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await a.finished
	tree.paused = false
	var err := tree.reload_current_scene() if path == "" else tree.change_scene_to_file(path)
	for i in 3:
		await tree.process_frame
	busy = false
	if err != OK:
		push_error("Wipe: could not open %s" % path)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.set_shader_parameter("open", 1.0)
	var b := create_tween()
	b.tween_method(_set_k, 0.0, 1.0, OPEN_S).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await b.finished
	queue_free()
