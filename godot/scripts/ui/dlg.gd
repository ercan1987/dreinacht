class_name Dlg extends Control
## Dialogfeld mit Schreibmaschine, Porträt und Auswahl
signal done(r: int)
var on := false
var nm := ""
var who := ""
var words: Array = []
var total := 0
var shown := 0.0
var opts: Array = []
var sel := 0
var gift_icon := ""
var t := 0.0
var lock := 0.0
var top := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func say(n: String, id: String, tx: String, o: Array = []) -> int:
	nm = n
	who = id if ResourceLoader.exists("res://assets/sprites/%s.png" % _sheet(id)) and id != "" else ""
	gift_icon = ""
	return await _open(tx, o)

func _sheet(id: String) -> String: return id.trim_suffix("_g")

func gift(ic: String, title: String, tx: String) -> void:
	nm = title
	who = ""
	gift_icon = ic
	await _open(tx, [])

func _w() -> float: return minf(size.x - 24.0, 330.0)

const TOUCH := {"*J* oder *Leertaste*": "Die *Schwert-Taste*", "Mit *B* läutest": "Mit der *Glocken-Taste* läutest", "mit *K*, wechseln mit *R*": "über die *obere Taste rechts*, wechseln mit *R*", "Benutzen mit *K*": "Benutzen über die *obere Taste rechts*", "benutzen mit *K*": "benutzen über die *obere Taste rechts*", "Fähigkeit (L)": "Fähigkeit (Pfeil-Taste)", "Aufsetzen mit": "Aufsetzen im *Menü*, Platz"}
func _open(tx: String, o: Array) -> int:
	if Inp.touch:
		for k: String in TOUCH: tx = tx.replace(k, TOUCH[k])
	opts = o
	sel = 0
	var tw := _w() - 20.0 - (42.0 if who != "" or gift_icon != "" else 0.0)
	words = UI.flow(tx, tw)
	total = 0
	for e: Array in words: total += (e[0] as String).length()
	shown = 0.0
	t = 0.0
	lock = 0.12
	on = true
	top = G.W != null and G.W.pl != null and G.W.pl.position.y - G.W.cam.position.y > size.y * 0.62
	if G.auto:
		await get_tree().process_frame
		on = false
		queue_redraw()
		return G.M.bot_choice(tx, o)
	var r: int = await done
	on = false
	queue_redraw()
	return r

func _process(d: float) -> void:
	if not on: return
	t += d
	lock -= d
	queue_redraw()
	if shown < total:
		var b := int(shown)
		shown = minf(total, shown + d * 52.0)
		if int(shown) / 3 != b / 3: Snd.sfx("text", -9, 0.12 if who != "" else 0.02)
		if lock <= 0 and Inp.confirm(): shown = total; lock = 0.1
		return
	if lock > 0: return
	if not opts.is_empty():
		if Inp.just("up"): sel = (sel + opts.size() - 1) % opts.size(); Snd.sfx("wahl", -6)
		if Inp.just("down"): sel = (sel + 1) % opts.size(); Snd.sfx("wahl", -6)
		if Inp.just("menu"): Snd.sfx("zurueck"); done.emit(opts.size() - 1); return
	if Inp.confirm():
		Snd.sfx("ok" if not opts.is_empty() else "wahl", -6)
		done.emit(sel)

func _input(e: InputEvent) -> void:
	if on and shown >= total and not opts.is_empty() and lock <= 0 and e is InputEventMouseButton and e.pressed:
		var p: Vector2 = get_global_transform().affine_inverse() * e.position
		var r := _optrect()
		if r.has_point(p):
			sel = clampi(int((p.y - r.position.y - 6) / 13.0), 0, opts.size() - 1)
			Snd.sfx("ok", -6)
			get_viewport().set_input_as_handled()
			done.emit(sel)

func _box() -> Rect2:
	var lines := 1
	for e: Array in words: lines = maxi(lines, (e[3] as int) + 1)
	var h := maxf(24.0 + lines * 12.0, 52.0 if who != "" or gift_icon != "" else 34.0)
	return Rect2((size.x - _w()) / 2, 8.0 if top else size.y - h - 8.0, _w(), h).abs()

func _optrect() -> Rect2:
	var w := 40.0
	for o: String in opts: w = maxf(w, UI.width(o) + 28)
	var h := opts.size() * 13.0 + 12.0
	var b := _box()
	return Rect2(b.end.x - w, b.end.y + 3 if top else b.position.y - h - 3, w, h)

func _draw() -> void:
	if not on: return
	var b := _box()
	b.position = b.position.round()
	UI.panel(self, b)
	var x := b.position.x + 10
	if who != "":
		draw_rect(Rect2(b.position + Vector2(7, 7), Vector2(38, 38)), Color(0.09, 0.09, 0.13))
		var tex := Art.sheet(_sheet(who))
		var talk := shown < total and fmod(t, 0.2) < 0.1
		draw_texture_rect_region(tex, Rect2(b.position + Vector2(8, 8 + (1 if talk else 0)), Vector2(36, 36)), Rect2(7, 0 if who in ["kuester", "sackmann", "doktor", "ruprecht"] else 4, 18, 18), Color(0.7, 0.9, 1.3) if who in ["ilse", "bartel", "enno_g", "braut"] else Color.WHITE)
		draw_rect(Rect2(b.position + Vector2(6.5, 6.5), Vector2(39, 39)), Color(0.53, 0.38, 0.2), false, 1.0)
		x += 42
	elif gift_icon != "":
		var r := Art.rect(gift_icon)
		UI.icon(self, gift_icon, b.position + Vector2(10 + (32 - r.size.x * 2) / 2 , 10 + sin(t * 3.0) * 1.5), 2.0)
		x += 42
	var y := b.position.y + 14
	if nm != "":
		UI.text(self, Vector2(x, y), nm, UI.GOLD)
		y += 13
	elif who == "" and gift_icon == "": y += 1
	var left := int(shown)
	for e: Array in words:
		if left <= 0: break
		var s: String = (e[0] as String).substr(0, left)
		left -= (e[0] as String).length()
		UI.text(self, Vector2(x + (e[2] as float), y + (e[3] as int) * 12), s, Color(1.0, 0.76, 0.42) if e[1] else UI.BONE)
	if shown >= total and opts.is_empty() and fmod(t, 0.8) < 0.5:
		UI.arrow(self, b.end - Vector2(11, 9), "d", UI.GOLD, 3)
	if shown >= total and not opts.is_empty():
		var r := _optrect()
		UI.panel(self, r)
		for i in opts.size():
			UI.text(self, r.position + Vector2(18, 15 + i * 13), opts[i], UI.BONE if i == sel else UI.DIM)
			if i == sel: UI.arrow(self, r.position + Vector2(11, 12 + i * 13), "r", UI.GOLD, 3)
