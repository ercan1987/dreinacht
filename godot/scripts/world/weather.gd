class_name Weather extends Node2D
## Regen am zweiten Tag, Asche am dritten, Laub und Staub am ersten.
var drops: Array[Array] = []
var bolt := 6.0
func _process(d: float) -> void:
	var w: World = G.W
	if w == null or w.map == null or w.map.place != "outdoor":
		visible = false
		return
	visible = true
	var v := w.view()
	var day := G.day()
	var want: int = [16, 130, 46][day]
	while drops.size() < want: drops.append([Vector2(randf() * v.x, randf() * v.y), randf_range(0.7, 1.3), randf()])
	while drops.size() > want: drops.pop_back()
	var tm := Time.get_ticks_msec() / 1000.0
	for e in drops:
		match day:
			0: e[0] += Vector2(-22 - 14 * sin(tm + e[2] * 9), 9 + 8 * cos(tm * 1.3 + e[2] * 7)) * d * e[1]
			1: e[0] += Vector2(-70, 330) * d * e[1]
			2: e[0] += Vector2(-12 + 10 * sin(tm + e[2] * 9), -16 * e[1]) * d
		var q: Vector2 = e[0]
		if q.y > v.y or q.y < -4 or q.x < -4:
			e[0] = Vector2(randf() * (v.x + 60), -3.0 if day == 1 else randf() * v.y) if day != 2 else Vector2(randf() * v.x, v.y)
	if day == 1:
		bolt -= d
		if bolt < 0.0 and not w.frozen():
			bolt = randf_range(9, 24)
			w.flash = 0.55
			Snd.sfx("blitz", -7)
	queue_redraw()
func _draw() -> void:
	var day := G.day()
	for e in drops:
		var q := (e[0] as Vector2).round()
		match day:
			0: draw_rect(Rect2(q, Vector2(2 if e[2] > 0.5 else 1, 1)), Color(0.55, 0.45, 0.3, 0.8))
			1: draw_line(q, q + Vector2(-2, 7), Color(0.55, 0.68, 0.8, 0.42), 1.0)
			2: draw_rect(Rect2(q, Vector2.ONE), Color(0.9, 0.42, 0.2, 0.9) if e[2] > 0.6 else Color(0.55, 0.52, 0.52, 0.8))
