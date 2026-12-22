class_name Bits extends Node2D
var q: Array[Array] = []
var c := Color.WHITE
var t := 0.0
func init(col: Color, n: int, v: float) -> void:
	c = col
	z_index = 3
	for i in n:
		q.append([Vector2(randf_range(-4, 4), randf_range(-8, 0)), Vector2.from_angle(randf() * TAU) * randf_range(v * 0.3, v) + Vector2(0, -20), 1 + randi() % 2])
func _process(d: float) -> void:
	t += d
	if t > 0.5: queue_free()
	for e in q:
		e[0] += e[1] * d
		e[1] += Vector2(0, 220) * d
	queue_redraw()
func _draw() -> void:
	for e in q:
		draw_rect(Rect2((e[0] as Vector2).round(), Vector2(e[2], e[2])), c.darkened(t))
