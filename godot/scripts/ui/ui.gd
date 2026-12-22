class_name UI
## Gemeinsame Zeichenhilfen
const BONE := Color(0.87, 0.82, 0.69)
const DIM := Color(0.52, 0.52, 0.52)
const GOLD := Color(0.94, 0.70, 0.30)
const RED := Color(0.76, 0.24, 0.20)
const BG := Color(0.027, 0.031, 0.052, 0.94)
static func panel(c: CanvasItem, r: Rect2, a := 1.0) -> void:
	c.draw_rect(r, Color(BG, BG.a * a))
	c.draw_rect(r.grow(-1.5), Color(0.33, 0.29, 0.26, a), false, 1.0)
	c.draw_rect(r.grow(-3.5), Color(0.16, 0.15, 0.17, a), false, 1.0)
	for p: Vector2 in [r.position, Vector2(r.end.x - 4, r.position.y), Vector2(r.position.x, r.end.y - 4), r.end - Vector2(4, 4)]:
		c.draw_rect(Rect2(p, Vector2(4, 4)), Color(0.53, 0.35, 0.14, a))
		c.draw_rect(Rect2(p + Vector2(1, 1), Vector2(2, 2)), Color(0.9, 0.72, 0.36, a))
static func text(c: CanvasItem, p: Vector2, t: String, col := BONE, size := 10, font: Font = null, shadow := true) -> void:
	var f := font if font else Art.f_text
	p = p.round()
	if shadow: c.draw_string(f, p + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, col.a * 0.85))
	c.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
static func width(t: String, size := 10, font: Font = null) -> float:
	return (font if font else Art.f_text).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
static func center(c: CanvasItem, p: Vector2, t: String, col := BONE, size := 10, font: Font = null) -> void:
	text(c, p - Vector2(width(t, size, font) / 2, 0), t, col, size, font)
static func icon(c: CanvasItem, n: String, p: Vector2, sc := 1.0, mod := Color.WHITE) -> void:
	var r := Art.rect(n)
	c.draw_texture_rect_region(Art.atlas(), Rect2(p.round(), r.size * sc), r, mod)
## Umbruch mit *Hervorhebung*: Liste aus [Wort, hervorgehoben, x, Zeile]
static func flow(t: String, w: float, size := 10) -> Array:
	var out: Array = []
	var hi := false
	var x := 0.0
	var ln := 0
	var sp := width(" ", size)
	for word in t.split(" ", false):
		var plain := word.replace("*", "")
		var ww := width(plain, size)
		if x > 0 and x + ww > w:
			x = 0.0
			ln += 1
		var parts := word.split("*")
		for i in parts.size():
			if i > 0: hi = not hi
			if parts[i] != "":
				out.append([parts[i], hi, x, ln])
				x += width(parts[i], size)
		x += sp
	return out
static func arrow(c: CanvasItem, p: Vector2, ch: String, col: Color, r := 4.0) -> void:
	var a: float = {"u": -PI / 2, "d": PI / 2, "l": PI, "r": 0.0}[ch]
	var pts := PackedVector2Array([p + Vector2(r, 0).rotated(a), p + Vector2(-r * 0.8, r * 0.95).rotated(a), p + Vector2(-r * 0.8, -r * 0.95).rotated(a)])
	c.draw_colored_polygon(pts, col)
