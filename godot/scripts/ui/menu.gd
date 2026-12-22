class_name MenuUI extends Control
## Masken & Gegenstände, Totenbuch, Karte, Einstellungen
var on := false
var tab := 0
var cur := 0
var t := 0.0
const TABS := ["Masken", "Totenbuch", "Karte", "System"]
var hot: Array = []          ## [Rect2, Callable] für Maus/Touch
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func open() -> void:
	on = true
	t = 0.0
	cur = 0
	G.frozen += 1
	Snd.sfx("ok", -4)
func close() -> void:
	if not on: return
	on = false
	queue_redraw()
	Snd.sfx("zurueck", -4)
	await get_tree().process_frame
	G.frozen -= 1
func _set_tab(i: int) -> void:
	tab = (i + 4) % 4
	cur = 0
	Snd.sfx("wahl", -6)
func _process(d: float) -> void:
	if not on: return
	t += d
	queue_redraw()
	if t < 0.1: return
	if Inp.just("menu") or Inp.just("bell"): close(); return
	if Inp.just("cyc"): _set_tab(tab + 1)
	if tab == 0:
		if Inp.just("left"): cur = (cur + 9) % 10; Snd.sfx("wahl", -8)
		if Inp.just("right"): cur = (cur + 1) % 10; Snd.sfx("wahl", -8)
		if Inp.just("down"):
			cur = cur + 4 if cur < 3 else (7 + mini(2, cur - 3) if cur < 7 else cur)
			if cur > 9: cur = 9
			Snd.sfx("wahl", -8)
		if Inp.just("up"): 
			if cur < 4: _set_tab(tab + 1)
			else: cur = cur - 4 if cur < 7 else cur - 3
	elif tab == 1:
		if Inp.just("down"): cur = (cur + 1) % 9; Snd.sfx("wahl", -8)
		if Inp.just("up"): cur = (cur + 8) % 9; Snd.sfx("wahl", -8)
		if Inp.just("left"): _set_tab(tab - 1)
		if Inp.just("right"): _set_tab(tab + 1)
	elif tab == 3:
		if Inp.just("down"): cur = (cur + 1) % 6; Snd.sfx("wahl", -8)
		if Inp.just("up"): cur = (cur + 5) % 6; Snd.sfx("wahl", -8)
		if Inp.just("left"): _sys(cur, -1)
		if Inp.just("right"): _sys(cur, 1)
	else:
		if Inp.just("left"): _set_tab(tab - 1)
		if Inp.just("right"): _set_tab(tab + 1)
	if Inp.just("act") or Inp.just("atk"): _pick()
func _pick() -> void:
	if tab == 0:
		if cur < 7:
			if G.mask(G.MASKS[cur]):
				var m: String = G.MASKS[cur]
				await close()
				G.W.pl.set_form(m)
		else:
			var k: String = ["bow", "bomb", "potion"][cur - 7]
			if (k == "potion" and G.c["potion"] > 0) or G.has(k):
				G.c["sel"] = k
				Snd.sfx("ok")
	elif tab == 1:
		var e: Array = _book()[cur]
		if e[2] and e[0] != "": Snd.sfx("nein"); return
		G.p["track"] = e[0]
		G.W.goal_t = 0
		Snd.sfx("glocke_u", -6)
	elif tab == 2: world_view = not world_view
	elif tab == 3: _sys(cur, 0)
func _sys(i: int, dir: int) -> void:
	match i:
		0: Snd.vol_m = clampf(Snd.vol_m + (0.1 if dir >= 0 else -0.1), 0, 1) if dir != 0 or Snd.vol_m < 1 else 0.0
		1: Snd.vol_s = clampf(Snd.vol_s + (0.1 if dir >= 0 else -0.1), 0, 1) if dir != 0 or Snd.vol_s < 1 else 0.0
		2: if dir == 0: Inp.toggle_full()
		3:
			if dir == 0:
				await close()
				G.W.story.play_song("umkehr") if G.song("umkehr") else G.W.story.toast("Du kennst das Lied noch nicht.")
				return
		5: G.p["guide"] = not G.p.get("guide", true)
		4:
			if dir == 0:
				G.save()
				await close()
				G.M.to_title()
				return
	Snd.sfx("wahl", -4)
func _input(e: InputEvent) -> void:
	if not on or not (e is InputEventMouseButton) or not e.pressed or t < 0.1: return
	var p: Vector2 = e.position
	get_viewport().set_input_as_handled()
	for h: Array in hot:
		if (h[0] as Rect2).has_point(p):
			(h[1] as Callable).call()
			return
func _draw() -> void:
	if not on: return
	hot.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0.02, 0.62))
	var W := minf(size.x - 16, 372.0)
	var o := Vector2(((size.x - W) / 2), (size.y - 200) / 2).round()
	UI.panel(self, Rect2(o, Vector2(W, 200)))
	var x := o.x + 14
	for i in 4:
		var w := UI.width(TABS[i])
		UI.text(self, Vector2(x, o.y + 17), TABS[i], UI.GOLD if i == tab else UI.DIM)
		if i == tab: draw_rect(Rect2(x, o.y + 20, w, 1), UI.GOLD)
		var j := i
		hot.append([Rect2(x - 5, o.y + 3, w + 10, 20), func() -> void: _set_tab(j)])
		x += w + 20
	hot.append([Rect2(o.x + W - 28, o.y + 2, 26, 22), func() -> void: close()])
	UI.text(self, Vector2(o.x + W - 18, o.y + 17), "x", UI.BONE)
	draw_rect(Rect2(o.x + 8, o.y + 25, W - 16, 1), Color(0.3, 0.25, 0.2))
	match tab:
		0: _t_masks(o, W)
		1: _t_book(o, W)
		2: _t_map(o, W)
		3: _t_sys(o)
func _cell(p: Vector2, i: int, ic: String, have: bool, sc := 1.5) -> void:
	var r := Rect2(p, Vector2(36, 36))
	draw_rect(r, Color(0.06, 0.06, 0.1))
	draw_rect(Rect2(p + Vector2(0.5, 0.5), Vector2(35, 35)), UI.GOLD if cur == i else Color(0.26, 0.23, 0.22), false, 1.0)
	var q := Art.rect(ic).size * sc
	UI.icon(self, ic, p + (Vector2(36, 36) - q) / 2, sc, Color.WHITE if have else Color(0.05, 0.05, 0.08))
	hot.append([r, func() -> void:
		if cur == i: _pick()
		else: cur = i; Snd.sfx("wahl", -8)])
func _t_masks(o: Vector2, W: float) -> void:
	for i in 7:
		var p := o + Vector2(12 + (i % 4) * 40, 32 + (i / 4) * 40)
		_cell(p, i, "m_" + G.MASKS[i], G.mask(G.MASKS[i]))
		if G.mask(G.MASKS[i]): UI.text(self, p + Vector2(3, 9), str(i + 1), UI.GOLD, 8, Art.f_small)
		if G.form == G.MASKS[i]: draw_rect(Rect2(p + Vector2(2, 32), Vector2(32, 2)), UI.RED)
	for i in 3:
		var k: String = ["bow", "bomb", "potion"][i]
		var p := o + Vector2(12 + i * 40, 114)
		_cell(p, 7 + i, "i_" + k, G.has(k) if k != "potion" else G.c["potion"] > 0)
		if G.c["sel"] == k: draw_rect(Rect2(p + Vector2(2, 32), Vector2(32, 2)), UI.RED)
	var yy := o.y + 160
	var xx := o.x + 14
	for e: Array in [["i_sword2" if G.has("sword2") else "i_sword", G.has("sword")], ["i_bell", G.has("bell")], ["i_root", G.cf("root")], ["i_letter", G.cf("letter")]]:
		if e[1]:
			UI.icon(self, e[0], Vector2(xx, yy))
			xx += 20
	UI.icon(self, "i_shard", Vector2(xx + 4, yy))
	UI.text(self, Vector2(xx + 20, yy + 12), "%d/4" % G.p["shards"])
	for i in 3: UI.icon(self, "i_bell", Vector2(xx + 46 + i * 15, yy), 1.0, Color.WHITE if G.bell(["rabe", "knochen", "tiefe"][i]) else Color(0.1, 0.1, 0.15))
	var tx := "???"
	var ti := "Noch nicht gefunden"
	if cur < 7:
		var k: String = G.MASKS[cur]
		if G.mask(k): ti = G.MASK_NAME[k]; tx = G.MASK_TXT[k]
	else:
		var k: String = ["bow", "bomb", "potion"][cur - 7]
		var g: Array = Story.GIFT[k]
		if G.has(k) or (k == "potion" and G.c["potion"] > 0): ti = g[1]; tx = g[2]
	var px := o.x + 182
	UI.text(self, Vector2(px, o.y + 44), ti, UI.GOLD)
	for e: Array in UI.flow(tx, W - 196): UI.text(self, Vector2(px + e[2], o.y + 60 + e[3] * 12), e[0], Color(1, 0.76, 0.42) if e[1] else UI.BONE)
	if cur < 7 and G.mask(G.MASKS[cur]): UI.text(self, Vector2(px, o.y + 186), "Aktion: auf- und absetzen", UI.DIM)
func _book() -> Array:
	var L := [["", "Hauptweg: die drei Glocken", G.bells() >= 3 and G.p["won"], "%d von 3 Glocken frei" % G.bells()]]
	var N := {"kerze": ["Agnes und Till", "Nacht 1, 22 Uhr, Hafen"], "hetz": ["Konrad und Marthe", "Ein Brief, der liegen blieb"], "toten": ["Meister Veit", "Verkauft sein Gesicht"], "doktor": ["Doktor Wermut", "Braucht eine Moorwurzel"], "sprung": ["Ruprecht", "Nachts auf dem Domplatz"], "braut": ["Die Braut", "Wartet am Steg"], "bank": ["Schuldbuch", "200 Groschen anvertrauen"], "zwoelf": ["Der Küster", "Weiß vom siebten Gesicht"]}
	for id: String in Quest.SIDES: L.append([id, N[id][0], Quest.side(id).is_empty(), N[id][1]])
	return L
func _t_book(o: Vector2, _W: float) -> void:
	var L := _book()
	UI.text(self, Vector2(o.x + 14, o.y + 40), "Wähle, wohin dich das Irrlicht führt:", UI.DIM)
	for i in L.size():
		var y := o.y + 57 + i * 14
		var tr: bool = G.p.get("track", "") == L[i][0]
		if i == cur: draw_rect(Rect2(o.x + 10, y - 10, 350, 13), Color(0.2, 0.3, 0.42, 0.5))
		draw_rect(Rect2(o.x + 14, y - 7, 7, 7), Color(0.4, 0.3, 0.2), false, 1.0)
		if L[i][2]: draw_rect(Rect2(o.x + 16, y - 5, 4, 4), UI.RED)
		if tr: draw_circle(Vector2(o.x + 31, y - 3), 3, Color(0.55, 0.88, 1.0))
		UI.text(self, Vector2(o.x + 40, y), L[i][1], UI.DIM if L[i][2] else UI.BONE)
		UI.text(self, Vector2(o.x + 210, y), "erledigt" if L[i][2] else L[i][3], UI.DIM)
		var j := i
		hot.append([Rect2(o.x + 10, y - 11, 350, 14), func() -> void:
			cur = j
			_pick()])
	UI.text(self, Vector2(o.x + 14, o.y + 188), "Blauer Punkt: wird gerade verfolgt.  Aktion: verfolgen", UI.DIM)
var world_view := false
func _t_map(o: Vector2, W: float) -> void:
	hot.append([Rect2(o.x + W - 92, o.y + 180, 88, 16), func() -> void:
		world_view = not world_view
		Snd.sfx("wahl", -6)])
	UI.text(self, Vector2(o.x + W - 86, o.y + 192), "> Weltkarte" if not world_view else "> Gebiet", UI.GOLD)
	if world_view or G.W.minimap == null: _t_world(o, W); return
	var mm := G.W.minimap.get_size()
	var sc := minf((W - 24) / mm.x, 150.0 / mm.y)
	if sc > 1: sc = floorf(sc * 2) / 2
	var p := o + Vector2((W - mm.x * sc) / 2, 29 + (150 - mm.y * sc) / 2)
	p = p.round()
	draw_texture_rect(G.W.minimap, Rect2(p, mm * sc), false)
	draw_rect(Rect2(p, mm * sc).grow(1), Color(0.4, 0.3, 0.2), false, 1.0)
	var q := sc / 16.0
	var at: Vector2 = G.W.goal_at
	for e in G.W.props:
		if is_instance_valid(e) and e.kind == "shrine": draw_rect(Rect2(p + e.position * q - Vector2(1.5, 3), Vector2(3, 4)), Color(1, 0.8, 0.45))
	var used: Array[Rect2] = []
	const SHORT := {"schuld": "Bank", "henker": "Veit", "laden": "Laden", "pest": "Arzt", "turm": "Turm"}
	for e in G.W.props:
		if not is_instance_valid(e) or e.kind != "warp": continue
		var c: Vector2 = p + (e.position + Vector2(0, -(e.d.get("h", 10) as float) / 2)) * q
		c = c.clamp(p + Vector2(2, 2), p + mm * sc - Vector2(2, 2))
		draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), UI.GOLD)
		var s: String = SHORT.get(e.d["to"], Quest.NAMES.get(e.d["to"], ""))
		var w := UI.width(s, 8, Art.f_small)
		var tp := c + Vector2(-w / 2, 9)
		tp.x = clampf(tp.x, p.x + 2, p.x + mm.x * sc - w - 2)
		tp.y = clampf(tp.y, p.y + 7, p.y + mm.y * sc - 3)
		for step: float in [0.0, -14.0, 9.0, -23.0]:
			var rr := Rect2(tp + Vector2(-1, -6 + step), Vector2(w + 2, 8))
			if not used.any(func(z: Rect2) -> bool: return z.intersects(rr)):
				tp.y += step
				break
		used.append(Rect2(tp + Vector2(-1, -6), Vector2(w + 2, 8)))
		draw_rect(Rect2(tp + Vector2(-1, -6), Vector2(w + 2, 8)), Color(0.02, 0.02, 0.05, 0.75))
		UI.text(self, tp, s, UI.BONE, 8, Art.f_small)
	if at != Vector2.INF:
		var c := p + at * q
		draw_circle(c, 5 + sin(t * 5) * 1.5, Color(0.35, 0.75, 1.0, 0.45))
		draw_circle(c, 2.5, Color(0.7, 0.95, 1.0))
	var me := p + G.W.pl.position * q
	draw_circle(me, 3.5, Color(0.03, 0.03, 0.05))
	draw_circle(me, 2.5, UI.RED if fmod(t, 0.6) < 0.4 else Color(1, 0.7, 0.6))
	UI.text(self, Vector2(o.x + 14, o.y + 192), "Rot: du    Blau: Ziel    " + G.W.map.title, UI.DIM)
func _t_world(o: Vector2, W: float) -> void:
	var c := o + Vector2(W / 2, 96)
	var P := {"stadt": [c, "Grauwacht"], "moor": [c + Vector2(-112, 0), "Galgenmoor"], "bruch": [c + Vector2(112, 0), "Gottesacker"], "kueste": [c + Vector2(0, 62), "Küste"], "hort": [c + Vector2(-112, -44), "Rabenhorst"], "beinhaus": [c + Vector2(112, -44), "Beinhaus"], "kapelle": [c + Vector2(-96, 72), "Versunkene Kapelle"], "dom": [c + Vector2(0, -44), "Dom"]}
	for e: Array in [["stadt", "moor"], ["stadt", "bruch"], ["stadt", "kueste"], ["moor", "hort"], ["bruch", "beinhaus"], ["kueste", "kapelle"], ["stadt", "dom"]]:
		draw_dashed_line(P[e[0]][0], P[e[1]][0], Color(0.4, 0.32, 0.24), 1.0, 4.0)
	var here: String = G.W.map_id
	if not P.has(here): here = "stadt" if here != "schlund" else "dom"
	for k: String in P:
		var p: Vector2 = P[k][0]
		draw_circle(p, 9, Color(0.05, 0.05, 0.09))
		if k == G.W.goal.get("map", ""): draw_circle(p, 12 + sin(t * 5) * 2, Color(0.35, 0.75, 1.0, 0.4))
		draw_arc(p, 9, 0, TAU, 20, UI.GOLD if k == here else Color(0.4, 0.32, 0.24), 1.0)
		var b: String = {"hort": "rabe", "beinhaus": "knochen", "kapelle": "tiefe"}.get(k, "")
		if b != "": UI.icon(self, "i_bell", p - Vector2(8, 8), 1.0, Color.WHITE if G.bell(b) else Color(0.22, 0.2, 0.24))
		elif k == here: draw_circle(p, 3 + sin(t * 5), UI.RED)
		UI.center(self, p + Vector2(0, 19), P[k][1], UI.BONE if k == here else UI.DIM)
func _t_sys(o: Vector2) -> void:
	var L := ["Musik", "Geräusche", "Vollbild (F)", "Umkehr: zurück zum ersten Tag", "Speichern und zum Titel", "Wegweiser: " + ("an" if G.p.get("guide", true) else "aus")]
	for i in 6:
		var y := o.y + 42 + i * 16
		UI.text(self, Vector2(o.x + 30, y), L[i], UI.BONE if cur == i else UI.DIM)
		if cur == i: UI.arrow(self, Vector2(o.x + 21, y - 3), "r", UI.GOLD, 3)
		if i < 2:
			var v := Snd.vol_m if i == 0 else Snd.vol_s
			for k in 10: draw_rect(Rect2(o.x + 100 + k * 8, y - 7, 6, 7), UI.GOLD if k < int(round(v * 10)) else Color(0.16, 0.15, 0.18))
		var j := i
		hot.append([Rect2(o.x + 14, y - 12, 220, 17), func() -> void:
			cur = j
			_sys(j, 0)])
	UI.text(self, Vector2(o.x + 14, o.y + 148), "WASD Laufen   J/Leertaste Angriff   K Gegenstand   L Rolle/Fähigkeit", UI.DIM)
	UI.text(self, Vector2(o.x + 14, o.y + 161), "E Reden/Öffnen   B Glocke   1–7 Masken   R Wechseln   H Hilfe   M Karte", UI.DIM)
	UI.text(self, Vector2(o.x + 14, o.y + 180), "Umläufe: %d    Bank: %d Groschen" % [G.p["loops"], G.p["bank"]], UI.BONE)
