class_name Fx extends Node2D
var n := ""
var frames := 3
var spd := 14.0
var t := 0.0
var s: Sprite2D
func _ready() -> void:
	s = Art.spr(n + "0")
	s.offset.y = -s.texture.get_height() / 2.0
	add_child(s)
func _process(d: float) -> void:
	t += d * spd
	if int(t) >= frames:
		queue_free()
		return
	s.texture = Art.get_tex(n + str(int(t)))
