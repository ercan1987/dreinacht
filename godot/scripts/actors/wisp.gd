class_name Wisp extends Node2D
## Das Irrlicht fliegt auf dem Weg zum Ziel voraus.
var t := 0.0
var aim := Vector2.INF
var light: Dictionary
var tail: Array[Vector2] = []
func _ready() -> void:
	z_index = 6
	light = G.W.add_light(self, 44, Color(0.45, 0.85, 1.0), 0.8)
	position = G.W.pl.position + Vector2(0, -16)
func _process(d: float) -> void:
	t += d
	var w := G.W
	aim = w.guide_point()
	visible = aim != Vector2.INF and G.p.get("guide", true) and not (w.boss and is_instance_valid(w.boss) and w.boss.awake)
	if not visible:
		position = w.pl.position + Vector2(0, -16)
		return
	position = position.lerp(aim + Vector2(0, -13), 1.0 - pow(0.035, d))
	tail.push_front(position)
	if tail.size() > 14: tail.pop_back()
	queue_redraw()
func _draw() -> void:
	for i in range(tail.size() - 1, 0, -2):
		draw_rect(Rect2((tail[i] - position + Vector2(sin(t * 5 + i), i * 0.35)).round(), Vector2.ONE * (2 if i < 7 else 1)), Color(0.4, 0.75, 0.95, 0.55 - i * 0.035))
	var o := Vector2(sin(t * 2.3) * 2.0, sin(t * 3.1) * 2.5).round()
	draw_circle(o, 4.0 + sin(t * 7) * 0.6, Color(0.35, 0.7, 1.0, 0.45))
	draw_circle(o, 2.5, Color(0.7, 0.95, 1.0))
	draw_rect(Rect2(o - Vector2(1, 5 + sin(t * 9)), Vector2(2, 3)), Color(0.6, 0.9, 1.0, 0.8))
