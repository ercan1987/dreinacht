@tool
class_name Thing extends Node2D
## Ein Eintrag im Level: Deko, Figur, Truhe, Gegner, Tür … Im Editor frei verschiebbar.
@export var kind := "deco":
	set(v):
		kind = v
		queue_redraw()
@export var obj := "":            ## Sprite-Name, Gegnerart oder Figur
	set(v):
		obj = v
		queue_redraw()
@export var data := {}

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	if Art.meta.has(obj):
		var r := Art.rect(obj)
		draw_texture_rect_region(Art.atlas(), Rect2(-r.size.x / 2, -r.size.y, r.size.x, r.size.y), r)
	else:
		draw_rect(Rect2(-7, -14, 14, 14), Color(1, 0.4, 0.3, 0.6))
		draw_string(ThemeDB.fallback_font, Vector2(-14, 8), kind + ":" + obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
