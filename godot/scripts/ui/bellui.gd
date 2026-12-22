class_name BellUI extends Control
## Glocke läuten: vier Töne, Lieder werden erkannt
signal closed(song: String)
var on := false
var notes := ""
var t := 0.0
var res := ""
var rt := 0.0
const FREQ := {"u": 0, "r": 1, "l": 2, "d": 3}
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func open() -> void:
	on = true
	notes = ""
	res = ""
	t = 0.0
func press(ch: String) -> void:
	if res != "" or not on: return
	notes += ch
	if notes.length() > 9: notes = notes.right(9)
	Snd.sfx("glocke_" + ch, 0, 0.0)
	for k: String in G.SONGS:
		var sq: String = G.SONGS[k][1]
		if notes.ends_with(sq) and (G.song(k) or k == "zaeh"):
			res = k
			rt = 0.9 if not G.auto else 0.02
			return
func _process(d: float) -> void:
	if not on: return
	t += d
	queue_redraw()
	if res != "":
		rt -= d
		if rt <= 0:
			on = false
			queue_redraw()
			closed.emit(res)
		return
	if t < 0.12: return
	for e: Array in [["up", "u"], ["down", "d"], ["left", "l"], ["right", "r"]]:
		if Inp.just(e[0]): press(e[1])
	if Inp.just("bell") or Inp.just("menu") or Inp.just("abil"):
		on = false
		queue_redraw()
		Snd.sfx("zurueck")
		closed.emit("")
func _input(e: InputEvent) -> void:
	if not on or not (e is InputEventMouseButton) or not e.pressed or t < 0.12: return
	var p: Vector2 = e.position
	get_viewport().set_input_as_handled()
	for q: Array in _pads():
		if p.distance_to(q[0]) < 17: press(q[1]); return
	if p.y < size.y * 0.35 and p.x > size.x - 60:
		on = false
		queue_redraw()
		closed.emit("")
func _pads() -> Array:
	var c := Vector2(size.x - 56, size.y - 62)
	return [[c + Vector2(0, -28), "u"], [c + Vector2(0, 28), "d"], [c + Vector2(-28, 0), "l"], [c + Vector2(28, 0), "r"]]
func _draw() -> void:
	if not on: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0.03, 0.45))
	var r := Rect2(14, size.y - 100, size.x - 140, 88)
	UI.panel(self, r)
	for i in 4: draw_line(Vector2(r.position.x + 12, r.position.y + 20 + i * 16), Vector2(r.end.x - 12, r.position.y + 20 + i * 16), Color(0.35, 0.3, 0.25), 1.0)
	for i in notes.length():
		var ch := notes[i]
		var p := Vector2(r.position.x + 26 + i * 21, r.position.y + 20 + FREQ[ch] * 16)
		var gl := res != "" and i >= notes.length() - (G.SONGS[res][1] as String).length()
		draw_circle(p, 7, Color(0.2, 0.13, 0.05))
		draw_circle(p, 6, Color(1.0, 0.85, 0.45) if gl else Color(0.74, 0.5, 0.2))
		UI.arrow(self, p, ch, Color(0.1, 0.07, 0.04), 3.4)
	if res != "": UI.center(self, Vector2(size.x / 2, size.y - 112), G.SONGS[res][0], UI.GOLD, 21, Art.f_big)
	var want: String = G.W.goal.get("song", "")
	var y := 18.0
	UI.text(self, Vector2(16, y), "Deine Lieder", UI.GOLD)
	for k: String in G.SONGS:
		if not G.song(k): continue
		y += 13
		if k == want:
			draw_rect(Rect2(10, y - 10, 214, 13), Color(0.2, 0.45, 0.65, 0.4 + 0.2 * sin(t * 5)))
		UI.text(self, Vector2(16, y), G.SONGS[k][0], UI.BONE)
		var sq: String = G.SONGS[k][1]
		for i in sq.length(): UI.arrow(self, Vector2(150 + i * 12, y - 4), sq[i], UI.GOLD, 3.4)
	# nächster Ton des gesuchten Liedes leuchtet
	var nxt := ""
	if want != "" and G.song(want):
		var sq: String = G.SONGS[want][1]
		nxt = sq[0]
		for n in range(sq.length() - 1, 0, -1):
			if notes.ends_with(sq.substr(0, n)):
				nxt = sq[n]
				break
	for q: Array in _pads():
		draw_circle(q[0], 13, Color(0.03, 0.03, 0.06, 0.85))
		if q[1] == nxt and res == "": draw_circle(q[0], 13, Color(0.35, 0.7, 1.0, 0.35 + 0.25 * sin(t * 6)))
		draw_arc(q[0], 13, 0, TAU, 24, Color(0.55, 0.38, 0.18), 1.0)
		UI.arrow(self, q[0], q[1], UI.GOLD, 5)
	UI.text(self, Vector2(size.x - 52, 18), "Schließen" if Inp.touch else "B schließt", UI.DIM)
