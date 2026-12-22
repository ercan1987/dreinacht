class_name Overlay extends Control
## Blenden, Titelbild und Szenen (Geleit-Vision, Umkehr, Untergang, Ende)
var a := 0.0
var mode := ""
var t := 0.0
var who := ""
var line := ""
var sel := 0
var stars: Array[Vector3] = []
var level := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 90: stars.append(Vector3(randf(), randf(), randf()))
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	if a > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(0.004, 0.005, 0.012, a))
	match mode:
		"title": _title()
		"vision": _vision()
		"rewind": _rewind()
		"doom": _doom()
		"intro", "ende": _crawl()
func _sea(y0: float, col := Color(0.05, 0.09, 0.13), n := 7) -> void:
	if y0 >= size.y - 2: return
	for i in n:
		var y := y0 + i * (size.y - y0) / n
		var pts := PackedVector2Array()
		for x in range(0, int(size.x) + 9, 8): pts.append(Vector2(x, y + roundf(sin(x * 0.045 + t * (0.5 + i * 0.13) + i * 1.7) * (1.5 + i * 0.8))))
		pts.append(Vector2(size.x, size.y))
		pts.append(Vector2(0, size.y))
		draw_colored_polygon(pts, col.darkened(0.12 * i))
		for k in 5:
			var x := fposmod(stars[i * 5 + k].x * size.x + t * (6 + i * 3), size.x)
			draw_rect(Rect2(x, y + 4 + stars[k].y * 6, 6 + stars[k].z * 14, 1), Color(0.35, 0.5, 0.55, 0.35))
func _title() -> void:
	var W := size.x
	var H := size.y
	for i in 12: draw_rect(Rect2(0, i * H / 12, W, H / 12 + 1), Color(0.03, 0.04, 0.09).lerp(Color(0.24, 0.10, 0.12), pow(i / 11.0, 2.0)))
	for s in stars:
		if s.y < 0.6: draw_rect(Rect2((s.x * W), (s.y * H), 1, 1), Color(0.8, 0.8, 0.9, 0.25 + 0.3 * sin(t * 2 + s.z * 9)))
	# Mond hinter Wolken
	draw_circle(Vector2(W * 0.9, H * 0.46), 25, Color(0.75, 0.69, 0.55, 0.10))
	draw_circle(Vector2(W * 0.9, H * 0.46), 19, Color(0.80, 0.75, 0.62))
	draw_circle(Vector2(W * 0.9 - 5, H * 0.46 - 4), 4, Color(0.66, 0.60, 0.5))
	draw_circle(Vector2(W * 0.9 + 6, H * 0.46 + 5), 6, Color(0.70, 0.64, 0.53))
	for i in 5: draw_rect(Rect2(fposmod(W * 0.5 + i * 60 + t * (3 + i), W + 160) - 120, H * (0.39 + i * 0.045), 90 + i * 14, 4 + i % 3), Color(0.10, 0.07, 0.12, 0.85))
	# Stadtsilhouette
	var bx := W * 0.5
	for i in 15:
		var x := bx - 190 + i * 27
		var h := 16 + (i * 37 % 23)
		draw_rect(Rect2(x, H * 0.72 - h, 26, h + 30), Color(0.045, 0.045, 0.08))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, H * 0.72 - h), Vector2(x + 28, H * 0.72 - h), Vector2(x + 13, H * 0.72 - h - 13)]), Color(0.045, 0.045, 0.08))
		if i % 2 == 0: draw_rect(Rect2(x + 9, H * 0.72 - h + 7, 3, 4), Color(0.95, 0.62, 0.25, 0.6 + 0.3 * sin(t * 3 + i)))
	var r := Art.rect("cathedral")
	draw_texture_rect_region(Art.atlas(), Rect2((bx - 88), H * 0.72 - 158, r.size.x, r.size.y), r, Color(0.20, 0.20, 0.30))
	draw_circle(Vector2(bx, H * 0.72 - 66), 13, Color(0.95, 0.5, 0.2, 0.12 + 0.05 * sin(t * 2)))
	_sea(H * 0.72)
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0.02, 0.22))
	UI.center(self, Vector2(W / 2 + 1, 66), "Dreinacht", Color(0.4, 0.08, 0.08), 86, Art.f_title)
	UI.center(self, Vector2(W / 2, 64), "Dreinacht", Color(0.94, 0.88, 0.74), 86, Art.f_title)
	UI.center(self, Vector2(W / 2, 84), "Drei Tage. Drei Glocken. Eine Flut.", Color(0.78, 0.66, 0.5))
	var o := title_opts()
	for i in o.size():
		var y := H - 44 + i * 15
		UI.center(self, Vector2(W / 2, y), o[i], UI.GOLD if i == sel else Color(0.62, 0.6, 0.6))
		if i == sel:
			var w := UI.width(o[i]) / 2 + 9
			UI.arrow(self, Vector2(W / 2 - w, y - 3), "r", UI.GOLD, 3)
			UI.arrow(self, Vector2(W / 2 + w, y - 3), "l", UI.GOLD, 3)
func title_opts() -> Array:
	return ["Weiterspielen", "Neu beginnen"] if G.has_save() else ["Beginnen"]
func _vision() -> void:
	var W := size.x
	var H := size.y
	var k := clampf(t / 1.2, 0, 1)
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.07, k))
	for i in 9:
		var an := i * TAU / 9 + t * 0.1
		draw_colored_polygon(PackedVector2Array([Vector2(W / 2, H * 0.45), Vector2(W / 2, H * 0.45) + Vector2.from_angle(an) * 260, Vector2(W / 2, H * 0.45) + Vector2.from_angle(an + 0.24) * 260]), Color(0.35, 0.55, 0.75, 0.07 * k))
	for s in stars:
		var y := fposmod(s.y * H - t * (10 + s.z * 16), H)
		draw_rect(Rect2((s.x * W), y, 1 + int(s.z * 2), 1 + int(s.z * 2)), Color(0.75, 0.9, 1.0, 0.7 * k))
	var sh := Art.sheet(who.trim_suffix("_g"))
	var f := clampf((t - 5.0) / 3.0, 0, 1)
	draw_texture_rect_region(sh, Rect2(W / 2 - 48, H * 0.45 - 60 - f * 26, 96, 96), Rect2(0 if fmod(t, 1.0) < 0.5 else 224, 0, 32, 32), Color(0.75, 0.95, 1.35, (1.0 - f) * k))
	var m: String = {"ilse": "m_rabe", "bartel": "m_stein", "enno_g": "m_tiefe"}.get(who, "i_shard")
	var q := Art.rect(m).size * 3.0
	draw_circle(Vector2(W / 2, H * 0.45), 34 * f, Color(0.95, 0.85, 0.6, 0.16 * f))
	UI.icon(self, m, Vector2(W / 2, H * 0.45) - q / 2 + Vector2(0, sin(t * 2) * 2), 3.0, Color(1, 1, 1, f))
	UI.center(self, Vector2(W / 2, H - 26), line, Color(UI.BONE, clampf(sin(clampf(fmod(t, 3.2) / 3.2, 0, 1) * PI) * 2.0, 0, 1)))
func _rewind() -> void:
	var c := size / 2
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.03, minf(1.0, t * 2)))
	for i in 46:
		var an := i * 0.7 - t * (2.0 + i % 5)
		var r := fposmod(i * 31.0 - t * 130.0, 250.0)
		draw_line(c + Vector2.from_angle(an) * r, c + Vector2.from_angle(an + 0.12) * (r + 16), Color(0.45, 0.6, 0.9, 0.6), 1.0)
	draw_circle(c, 40, Color(0.03, 0.03, 0.07))
	draw_arc(c, 40, 0, TAU, 40, UI.GOLD, 2.0)
	for i in 12: draw_line(c + Vector2.from_angle(i * TAU / 12) * 33, c + Vector2.from_angle(i * TAU / 12) * 38, UI.BONE, 1.0)
	draw_line(c, c + Vector2.from_angle(-PI / 2 - t * 14) * 30, UI.BONE, 2.0)
	draw_line(c, c + Vector2.from_angle(-PI / 2 - t * 2.4) * 20, UI.RED, 2.0)
func _doom() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.01, minf(0.6, t * 0.3)))
	_sea(size.y * (1.05 - level), Color(0.03, 0.05, 0.08), 6)
	if t > 3.6: UI.center(self, size / 2, "Grauwacht ist ertrunken.", Color(0.86, 0.82, 0.7, clampf(t - 3.6, 0, 1)), 21, Art.f_big)
func _crawl() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.01, 0.02))
	if mode == "ende":
		draw_rect(Rect2(0, 0, size.x, size.y * 0.75), Color(0.35, 0.22, 0.16).lerp(Color(0.03, 0.03, 0.06), clampf(1.0 - t / 22.0, 0, 1)))
		var r := Art.rect("cathedral")
		draw_texture_rect_region(Art.atlas(), Rect2((size.x / 2 - 88), size.y * 0.75 - 170, r.size.x, r.size.y), r, Color(0.34, 0.31, 0.38))
	_sea(size.y * 0.75)
	var w := minf(size.x - 60, 300)
	var fl := UI.flow(line, w)
	var n := 1
	for e: Array in fl: n = maxi(n, e[3] + 1)
	var al := clampf(level, 0, 1)
	draw_rect(Rect2(0, size.y * 0.36 - 18, size.x, n * 14 + 22), Color(0, 0, 0.02, 0.6 * al))
	for e: Array in fl: UI.text(self, Vector2((size.x - w) / 2 + e[2], size.y * 0.36 + e[3] * 14), e[0], Color(1, 0.76, 0.42, al) if e[1] else Color(UI.BONE, al))
