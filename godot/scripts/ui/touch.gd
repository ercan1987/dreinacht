class_name TouchUI extends Control
## Bildschirmtasten fürs Handy (erscheinen nach der ersten Berührung)
var sid := -1
var sc := Vector2.ZERO
var sp := Vector2.ZERO
var btn := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func _defs() -> Array:
	var W := size.x
	var H := size.y
	var a := [["tapa", Vector2(W - 34, H - 34), 20.0, "atk"], ["abil", Vector2(W - 76, H - 26), 15.0, "abil"], ["item", Vector2(W - 28, H - 76), 15.0, "item"],
		["bell", Vector2(W - 66, H - 64), 12.0, "bell"], ["cyc", Vector2(W - 40, 40), 11.0, "cyc"], ["menu", Vector2(W - 16, 40), 11.0, "menu"]]
	return a.filter(func(e: Array) -> bool: return not (e[0] in ["item", "cyc"] and G.c["sel"] == "") and not (e[0] == "bell" and not G.has("bell")))
func _input(e: InputEvent) -> void:
	if not Inp.touch or G.M.in_title: return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if e.pressed:
			for d: Array in _defs():
				if p.distance_to(d[1]) < (d[2] as float) + 6 and not G.M.modal():
					btn[e.index] = d[0]
					Input.action_press(d[0])
					return
			if G.M.modal():
				if G.M.dlg.on and G.M.dlg.opts.is_empty() or (G.M.dlg.on and G.M.dlg.shown < G.M.dlg.total): Inp.tap("tapa")
				return
			if G.M.hud.goal_rect().has_point(p) and G.p.get("guide", true):
				G.M.story.hinweis()
				return
			if p.x < size.x * 0.5 and sid < 0:
				sid = e.index
				sc = p
				sp = p
		else:
			if btn.has(e.index):
				Input.action_release(btn[e.index])
				btn.erase(e.index)
			if e.index == sid:
				sid = -1
				Inp.stick = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == sid:
		sp = e.position
		if sp.distance_to(sc) > 30: sc = sp + (sc - sp).limit_length(30)
		Inp.stick = ((sp - sc) / 22.0).limit_length(1.0)
func _process(_d: float) -> void:
	visible = Inp.touch and not G.M.in_title
	if G.M.modal() and sid >= 0: Inp.stick = Vector2.ZERO
	queue_redraw()
func _draw() -> void:
	if G.M.modal(): return
	var c := sc if sid >= 0 else Vector2(46, size.y - 46)
	draw_circle(c, 24, Color(0.8, 0.75, 0.6, 0.08))
	draw_arc(c, 24, 0, TAU, 32, Color(0.85, 0.75, 0.55, 0.35), 1.0)
	draw_circle(c + (sp - c).limit_length(20) if sid >= 0 else c, 10, Color(0.85, 0.75, 0.55, 0.35))
	for d: Array in _defs():
		var dn: bool = btn.values().has(d[0])
		draw_circle(d[1], d[2], Color(0.05, 0.05, 0.09, 0.6 if not dn else 0.9))
		draw_arc(d[1], d[2], 0, TAU, 28, Color(0.8, 0.6, 0.3, 0.7), 1.0)
		var p: Vector2 = d[1]
		match d[3]:
			"atk": UI.icon(self, "i_sword" if G.W.pl.hint == null else "sign", p - (Vector2(8, 8) if G.W.pl.hint == null else Vector2(9, 11)))
			"abil": UI.arrow(self, p, "r", UI.GOLD, 5)
			"item": UI.icon(self, {"bow": "i_bow", "bomb": "i_bomb", "potion": "i_potion", "": "i_shard"}[G.c["sel"]], p - Vector2(8, 8))
			"bell": UI.icon(self, "i_bell", p - Vector2(8, 8))
			"cyc": UI.center(self, p + Vector2(0, 4), "R", UI.BONE)
			"menu":
				for i in 3: draw_rect(Rect2(p + Vector2(-4, -4 + i * 3), Vector2(8, 1)), UI.BONE)
