extends GreyLevel
func _build_table() -> void:
	palette = {"floor": Color(0.42, 0.36, 0.32), "wall": Color(0.4, 0.3, 0.26), "prop": Color(0.4, 0.3, 0.2), "glow": Color(1, 0.8, 0.4)}
	zone("zone_start")
	floor_(-9, 9, -6, 9, 0)
	for x in [-6.1, -2.0, 2.1, 6.2]:
		kit("shopfront_open", x, 6.0, 0, 0, false)
	kit("stall", 0, 3.6, 0, 0, false)
	shape("box", Vector3(4.6, 0.08, 0.9), 0, 0, 0.78, Color(0.45, 0.28, 0.16))
	for x in [-2.1, 2.1]:
		shape("box", Vector3(0.1, 0.78, 0.7), x, 0, 0, Color(0.35, 0.22, 0.12))
	for i in 5:
		shape("ball", Vector3(0.30, 0.16, 0.30), -1.7 + i * 0.85, -0.05, 0.86, Color(0.85, 0.25, 0.2))
		shine("tube", Vector3(0.22, 0.03, 0.22), -1.7 + i * 0.85, -0.05, 0.99, Color(0.95, 0.75, 0.4))
	lanterns(-6, 3.4, 6, 3.4, 3.4, 9, [Color(1.0, 0.7, 0.3), Color(1.0, 0.45, 0.3)])
