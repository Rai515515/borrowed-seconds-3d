extends Node
## Every 5 s: PERF n=<N> avg=<fps> low1=<1% low fps> mem=<MB>. Steps N through 4,8,12,16 (60 s each; 8 s each with --fast), then PERF DONE.
const STEPS := [4, 8, 12, 16]
var step: int = -1
var step_len: float = 60.0
var step_t: float = 0.0
var win_t: float = 0.0
var frames: Array[float] = []
var arena: Node

func _ready() -> void:
	arena = get_parent()
	if "--fast" in OS.get_cmdline_user_args():
		step_len = 10.0
	_next_step.call_deferred()

func _next_step() -> void:
	step += 1
	step_t = 0.0
	if step >= STEPS.size():
		print("PERF DONE")
		get_tree().quit()
		return
	arena.set_enemy_count(STEPS[step])
	frames.clear(); win_t = 0.0

func _process(delta: float) -> void:
	if step >= STEPS.size():
		return
	frames.append(delta); win_t += delta; step_t += delta
	if win_t >= 5.0:
		var total := 0.0
		for f in frames: total += f
		var sorted := frames.duplicate(); sorted.sort()
		var k := maxi(int(ceil(sorted.size() * 0.01)), 1)
		var worst := 0.0
		for i in k: worst += sorted[sorted.size() - 1 - i]
		worst /= k
		print("PERF n=%d avg=%.1f low1=%.1f mem=%.0f" % [STEPS[step], frames.size() / total, 1.0 / worst, OS.get_static_memory_usage() / 1048576.0])
		frames.clear(); win_t = 0.0
	if step_t >= step_len:
		_next_step()
