class_name Hud extends Control
## Herzen, Groschen, Gegenstand, Masken, Uhr der drei Tage, Hinweise, Tageskarte, Wächterbalken
var toast_t := 0.0
var toast_s := ""
var place_t := 0.0
var place_s := ""
var card_t := 0.0
var bc_t := 0.0
var bc_s := ""
var boss: Boss
var bshow := 0.0

func _ready() -> void:
	add_to_group("hud")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

var ng_t := 0.0
func new_goal() -> void:
	ng_t = 3.5
	if G.pf("start") or G.has("bell"): Snd.sfx("glocke_u", -9)
func toast(s: String) -> void:
	toast_s = s
	toast_t = 3.6
func place(s: String) -> void:
	if s == place_s and place_t > 0: return
	place_s = s
	place_t = 3.0
func card() -> void: card_t = 4.2
func bosscard(s: String) -> void:
	bc_s = s
	bc_t = 3.0
func bossbar(b: Boss) -> void: boss = b

func _process(d: float) -> void:
	toast_t = maxf(0, toast_t - d)
	place_t = maxf(0, place_t - d)
	card_t = maxf(0, card_t - d)
	bc_t = maxf(0, bc_t - d)
	if card_t <= 0 and not G.M.modal(): ng_t = maxf(0, ng_t - d)
	visible = G.W != null and G.W.map != null and not G.M.in_title
	queue_redraw()

func _draw() -> void:
	if G.W == null or G.W.pl == null: return
	var W := size.x
	var H := size.y
	# Herzen
	for i in int(G.p["maxhp"] / 2.0):
		var v := G.hp - i * 2
		var p := Vector2(6 + (i % 10) * 13, 5 + (i / 10) * 12)
		UI.icon(self, "i_heart", p, 1.0, Color(0.16, 0.14, 0.18))
		if v >= 2: UI.icon(self, "i_heart", p, 1.0, Color.WHITE if G.hp > 2 or fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3 else Color(1.6, 0.8, 0.8))
		elif v == 1:
			var r := Art.rect("i_heart")
			draw_texture_rect_region(Art.atlas(), Rect2(p, Vector2(8, 16)), Rect2(r.position, Vector2(8, 16)))
	var y := 20.0 if G.p["maxhp"] <= 20 else 32.0
	UI.icon(self, "i_coin", Vector2(5, y))
	UI.text(self, Vector2(21, y + 12), str(G.c["coins"]))
	var kd: String = G.W.map.dungeon
	if kd != "" and G.c["keys"].get(kd, 0) > 0:
		UI.icon(self, "i_key", Vector2(42, y))
		UI.text(self, Vector2(58, y + 12), str(G.c["keys"][kd]))
	if kd != "" and G.cf(kd + "_bkey"): UI.icon(self, "i_bkey", Vector2(68, y))
	# Gegenstand & Maske rechts oben
	var x := W - 26
	_slot(Vector2(x, 5), G.form != "")
	if G.form != "": UI.icon(self, "m_" + G.form, Vector2(x + 1, 6))
	if G.c["sel"] != "":
		_slot(Vector2(x - 25, 5), G.W.pl.human())
		var n: String = G.c["sel"]
		UI.icon(self, {"bow": "i_bow", "bomb": "i_bomb", "potion": "i_potion"}[n], Vector2(x - 22, 8), 1.0, Color.WHITE if G.W.pl.human() else Color(0.4, 0.4, 0.45))
		var c: int = G.c[{"bow": "arrows", "bomb": "bombs", "potion": "potion"}[n]]
		UI.text(self, Vector2(x - 25 + 21 - UI.width(str(c), 8, Art.f_small), 27), str(c), UI.BONE, 8, Art.f_small)
	_clock(W, H)
	# Aktionshinweis
	var pl := G.W.pl
	if pl.hint and is_instance_valid(pl.hint) and not G.W.frozen():
		var q: Vector2 = pl.hint.center() - G.W.cam.position + Vector2(0, -26 if pl.hint is Npc else -20)
		q.y += sin(Time.get_ticks_msec() / 200.0) * 1.5
		draw_circle(q.round(), 6.0, Color(0.04, 0.04, 0.07, 0.9))
		if Inp.touch: draw_circle(q.round(), 2.5, UI.GOLD)
		else: UI.center(self, q + Vector2(0, 3), "E", UI.GOLD, 10)
	_goal(W)
	_labels()
	if toast_t > 0:
		var a := clampf(toast_t, 0, 1)
		var w := UI.width(toast_s) + 20
		var r := Rect2(((W - w) / 2), 34, w, 18)
		draw_rect(r, Color(0.02, 0.02, 0.05, 0.8 * a))
		draw_rect(r, Color(0.5, 0.36, 0.2, a), false, 1.0)
		UI.center(self, Vector2(W / 2, 46), toast_s, Color(UI.BONE, a))
	if place_t > 0 and card_t <= 0 and bc_t <= 0 and toast_t <= 0:
		var a := clampf(minf(place_t, (3.0 - place_t) * 3.0), 0, 1)
		UI.center(self, Vector2(W / 2, 62), place_s, Color(UI.BONE, a), 21, Art.f_big)
		var w := UI.width(place_s, 21, Art.f_big) * 0.6
		draw_line(Vector2(W / 2 - w * a, 69), Vector2(W / 2 + w * a, 69), Color(0.55, 0.36, 0.18, a), 1.0)
	if card_t > 0: _card(W, H)
	if bc_t > 0:
		var a := clampf(minf(bc_t, (3.0 - bc_t) * 4.0), 0, 1)
		draw_rect(Rect2(0, H * 0.62 - 20, W, 36), Color(0, 0, 0.02, 0.75 * a))
		UI.center(self, Vector2(W / 2, H * 0.62 + 6), bc_s, Color(0.9, 0.3, 0.22, a), 21, Art.f_big)
	if boss and is_instance_valid(boss) and boss.awake:
		bshow = move_toward(bshow, float(boss.hp) / boss.maxhp, 0.01)
		var w := 180.0
		var r := Rect2((W - w) / 2, H - 34, w, 6)
		UI.center(self, Vector2(W / 2, H - 38), Boss.NAME[boss.type], UI.BONE)
		draw_rect(r.grow(2), Color(0.02, 0.02, 0.04, 0.95))
		draw_rect(r.grow(1), Color(0.45, 0.34, 0.2), false, 1.0)
		draw_rect(Rect2(r.position, Vector2(w * bshow, 6)), Color(0.35, 0.08, 0.1))
		draw_rect(Rect2(r.position, Vector2(w * boss.hp / boss.maxhp, 6)), Color(0.72, 0.18, 0.16))
		draw_rect(Rect2(r.position, Vector2(w * boss.hp / boss.maxhp, 2)), Color(0.93, 0.45, 0.32))
	else: bshow = 0

func goal_rect() -> Rect2:
	var W := size.x
	return Rect2(144, 4, W - 144 - 58, 30)

func _goal(_W: float) -> void:
	var g: Dictionary = G.W.goal
	if g.is_empty() or not G.p.get("guide", true) or G.M.dlg.on or G.M.bell.on: return
	var r := goal_rect()
	var fl := UI.flow(g["t"], r.size.x - 26)
	var n := 1
	for e: Array in fl: n = maxi(n, e[3] + 1)
	r.size.y = 8 + n * 11
	var hot := ng_t > 0 and fmod(ng_t, 0.5) > 0.25
	draw_rect(r, Color(0.02, 0.03, 0.06, 0.8))
	draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), UI.GOLD if hot else Color(0.24, 0.42, 0.55), false, 1.0)
	draw_circle(r.position + Vector2(9, r.size.y / 2), 3.0, Color(0.6, 0.9, 1.0))
	draw_circle(r.position + Vector2(9, r.size.y / 2), 5.0, Color(0.35, 0.7, 1.0, 0.35))
	for e: Array in fl: UI.text(self, r.position + Vector2(18 + e[2], 12 + e[3] * 11), e[0], UI.GOLD if hot else UI.BONE)
	UI.text(self, Vector2(r.end.x - (28 if not Inp.touch else 34), r.end.y + 8), "H: Hilfe" if not Inp.touch else "antippen", UI.DIM, 8, Art.f_small)
	# Zielmarke über dem Ziel
	var at := G.W.goal_at
	if at != Vector2.INF and not G.W.frozen():
		var p := at - G.W.cam.position + Vector2(0, -34 + sin(Time.get_ticks_msec() / 180.0) * 2.0)
		if p.x > 8 and p.y > 44 and p.x < size.x - 8 and p.y < size.y - 22:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, 7), p + Vector2(-6, -2), p + Vector2(6, -2)]), Color(0.05, 0.08, 0.14))
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, 5), p + Vector2(-4, -1), p + Vector2(4, -1)]), Color(0.55, 0.88, 1.0))
	# Lied-Hilfe neben einem Geist oder am Altar
	var sg: String = g.get("song", "")
	if sg != "" and G.song(sg) and not G.W.frozen() and (at == Vector2.INF or (g["map"] == G.W.map_id and at.distance_to(G.W.pl.position) < 72)):
		var sq: String = G.SONGS[sg][1]
		var w := 34.0 + sq.length() * 15
		var o := Vector2((size.x - w) / 2, size.y - 44)
		UI.panel(self, Rect2(o, Vector2(w, 20)))
		UI.icon(self, "i_bell", o + Vector2(5, 2))
		if not Inp.touch: UI.text(self, o + Vector2(20, 14), "B", UI.GOLD)
		for i in sq.length(): UI.arrow(self, o + Vector2(38 + i * 15, 10), sq[i], Color(0.6, 0.9, 1.0), 4)

## Namen über Türen und Ausgängen in der Nähe
func _labels() -> void:
	if G.W.frozen(): return
	for q in G.W.props:
		if not is_instance_valid(q) or q.kind != "warp": continue
		var mid := q.position + Vector2(0, -(q.d.get("h", 10) as float) / 2)
		if mid.distance_to(G.W.pl.position) > 62: continue
		var s: String = Quest.NAMES.get(q.d.get("to", ""), "")
		if s == "": continue
		var p := mid - G.W.cam.position + Vector2(0, -42 if q.d.get("h", 10) > 40 else -26)
		var w := UI.width(s)
		p.x = clampf(p.x, w / 2 + 8, size.x - w / 2 - 8)
		p.y = clampf(p.y, 52, size.y - 26)
		draw_rect(Rect2(p + Vector2(-w / 2 - 4, -9), Vector2(w + 8, 13)), Color(0.02, 0.02, 0.05, 0.72))
		UI.center(self, p, s, UI.BONE if q.d.get("to", "") != Quest.hop(G.W.map_id, G.W.goal.get("map", G.W.map_id)) else Color(0.6, 0.9, 1.0))

func _slot(p: Vector2, act: bool) -> void:
	draw_rect(Rect2(p, Vector2(22, 22)), Color(0.03, 0.03, 0.06, 0.75))
	draw_rect(Rect2(p + Vector2(0.5, 0.5), Vector2(21, 21)), Color(0.55, 0.4, 0.2) if act else Color(0.26, 0.25, 0.28), false, 1.0)

func _clock(W: float, H: float) -> void:
	if G.W.map_id == "schlund" or (boss and is_instance_valid(boss) and boss.awake): return
	var w := 132.0
	var x := (W - w) / 2
	var y := H - 15.0
	draw_rect(Rect2(x - 4, y - 3, w + 8, 14), Color(0.02, 0.02, 0.05, 0.78))
	draw_rect(Rect2(x - 3.5, y - 2.5, w + 7, 13), Color(0.38, 0.29, 0.18), false, 1.0)
	for i in 6:
		var night := i % 2 == 1
		var r := Rect2(x + i * 22, y, 21, 5)
		draw_rect(r, Color(0.10, 0.11, 0.20) if night else Color(0.30, 0.25, 0.20))
		var k := clampf((G.t() - i * 720.0) / 720.0, 0, 1)
		draw_rect(Rect2(r.position, Vector2(21 * k, 5)), Color(0.20, 0.24, 0.46) if night else [Color(0.78, 0.55, 0.26), Color(0.62, 0.46, 0.36), Color(0.72, 0.22, 0.16)][i / 2])
		if i % 2 == 0 and i > 0: draw_rect(Rect2(x + i * 22 - 1, y - 2, 1, 9), Color(0.85, 0.7, 0.4))
	var mx := x + G.t() / G.END * 131.0
	draw_colored_polygon(PackedVector2Array([Vector2(mx, y - 1), Vector2(mx - 3, y - 6), Vector2(mx + 3, y - 6)]), Color(0.95, 0.85, 0.6))
	var s := "Tag %s  %02d:%02d" % [["1", "2", "3"][G.day()], int(G.hour()), int(fmod(G.clock(), 60.0) / 10.0) * 10]
	UI.center(self, Vector2(W / 2, y + 11), s, UI.BONE if not (G.day() == 2 and G.night()) else Color(1, 0.4, 0.3), 8, Art.f_small)
	if G.c["slow"]: UI.text(self, Vector2(x + w + 8, y + 7), "zäh", Color(0.55, 0.7, 0.95), 8, Art.f_small)

func _card(W: float, H: float) -> void:
	var a := clampf(minf(card_t, (4.2 - card_t) * 2.5), 0, 1)
	draw_rect(Rect2(0, H * 0.4 - 30, W, 62), Color(0, 0, 0.02, 0.72 * a))
	draw_rect(Rect2(0, H * 0.4 - 30, W, 1), Color(0.5, 0.35, 0.2, a))
	draw_rect(Rect2(0, H * 0.4 + 31, W, 1), Color(0.5, 0.35, 0.2, a))
	var n := G.night()
	var t1: String = (["Die erste Nacht", "Die zweite Nacht", "Die dritte Nacht"] if n else ["Der erste Tag", "Der zweite Tag", "Der letzte Tag"])[G.day()]
	var t2: String = (["Im Osten rührt sich etwas in der Erde.", "Das Wasser singt.", "Um zwölf öffnet sich der Dom. Um sechs ist alles vorbei."] if n else ["Noch ist das Pflaster trocken.", "Die Flut hat den Hafen genommen.", "Die Flut steht am Markt."])[G.day()]
	UI.center(self, Vector2(W / 2, H * 0.4 + 2), t1, Color(0.93, 0.86, 0.7, a) if G.day() < 2 else Color(0.92, 0.36, 0.26, a), 43, Art.f_title)
	UI.center(self, Vector2(W / 2, H * 0.4 + 22), t2, Color(0.7, 0.68, 0.64, a))
