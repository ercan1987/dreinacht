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
	elif tab == 3:
		if Inp.just("down"): cur = (cur + 1) % 5; Snd.sfx("wahl", -8)
		if Inp.just("up"): cur = (cur + 4) % 5; Snd.sfx("wahl", -8)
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
func _t_book(o: Vector2, W: float) -> void:
	var L := [
		["Ilse, die Botin", G.mask("rabe"), "Moor, am Galgen. Geleit läuten."], ["Bartel, der Gräber", G.mask("stein"), "Gottesacker im Osten. Nur nachts."], ["Enno, der Fischer", G.mask("tiefe"), "Fährt in Nacht I hinaus. Ab Tag II am Strand."],
		["Agnes und Till", G.mask("kerze"), "Nacht I, 22 Uhr: Hafen. Der Sackmann."], ["Konrad und Marthe", G.mask("hetz"), "Brief vom Osttor zum roten Marktstand."], ["Meister Veit", G.mask("toten"), "Verkauft sein Gesicht für 80 Groschen."],
		["Doktor Wermut", G.pf("doktor_ok"), "Sucht eine Moorwurzel."], ["Ruprecht", G.song("sprung"), "Nachts auf dem Domplatz."], ["Die Braut", G.pf("braut"), "Wartet am Steg an der Küste."], ["Schuldbuch", G.pf("bank200"), "200 Groschen anvertrauen."], ["Der Küster", G.mask("zwoelf"), "Weiß, wer die Tür schloss. Sechs Masken."]]
	for i in L.size():
		var y := o.y + 41 + i * 14
		draw_rect(Rect2(o.x + 14, y - 7, 7, 7), Color(0.4, 0.3, 0.2), false, 1.0)
		if L[i][1]: draw_rect(Rect2(o.x + 16, y - 5, 4, 4), UI.RED)
		UI.text(self, Vector2(o.x + 28, y), L[i][0], UI.BONE if not L[i][1] else UI.DIM)
		UI.text(self, Vector2(o.x + 134, y), L[i][2], UI.DIM)
func _t_map(o: Vector2, W: float) -> void:
	var c := o + Vector2(W / 2, 96)
	var P := {"stadt": [c, "Grauwacht"], "moor": [c + Vector2(-112, 0), "Galgenmoor"], "bruch": [c + Vector2(112, 0), "Gottesacker"], "kueste": [c + Vector2(0, 62), "Küste"], "hort": [c + Vector2(-112, -44), "Rabenhorst"], "beinhaus": [c + Vector2(112, -44), "Beinhaus"], "kapelle": [c + Vector2(-96, 72), "Versunkene Kapelle"], "dom": [c + Vector2(0, -44), "Dom"]}
	for e: Array in [["stadt", "moor"], ["stadt", "bruch"], ["stadt", "kueste"], ["moor", "hort"], ["bruch", "beinhaus"], ["kueste", "kapelle"], ["stadt", "dom"]]:
		draw_dashed_line(P[e[0]][0], P[e[1]][0], Color(0.4, 0.32, 0.24), 1.0, 4.0)
	var here: String = G.W.map_id
	if not P.has(here): here = "stadt" if here != "schlund" else "dom"
	for k: String in P:
		var p: Vector2 = P[k][0]
		draw_circle(p, 9, Color(0.05, 0.05, 0.09))
		draw_arc(p, 9, 0, TAU, 20, UI.GOLD if k == here else Color(0.4, 0.32, 0.24), 1.0)
		var b: String = {"hort": "rabe", "beinhaus": "knochen", "kapelle": "tiefe"}.get(k, "")
		if b != "": UI.icon(self, "i_bell", p - Vector2(8, 8), 1.0, Color.WHITE if G.bell(b) else Color(0.22, 0.2, 0.24))
		elif k == here: draw_circle(p, 3 + sin(t * 5), UI.RED)
		UI.center(self, p + Vector2(0, 19), P[k][1], UI.BONE if k == here else UI.DIM)
func _t_sys(o: Vector2) -> void:
	var L := ["Musik", "Geräusche", "Vollbild (F)", "Umkehr: zurück zum ersten Tag", "Speichern und zum Titel"]
	for i in 5:
		var y := o.y + 46 + i * 18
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
	UI.text(self, Vector2(o.x + 14, o.y + 161), "E Reden/Öffnen   B Glocke   1–7 Masken   R Gegenstand wechseln", UI.DIM)
	UI.text(self, Vector2(o.x + 14, o.y + 180), "Umläufe: %d    Bank: %d Groschen" % [G.p["loops"], G.p["bank"]], UI.BONE)
