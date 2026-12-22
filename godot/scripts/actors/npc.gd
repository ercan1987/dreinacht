class_name Npc extends Node2D
## Figur mit festem Tagesablauf: d.route = [[Minute seit Spielbeginn, x, y], …] – die Position folgt allein der Uhr.
var id := ""
var d := {}
var s: Sprite2D
var face := Vector2.DOWN
var walk := false
var here := true
var t := 0.0
var turn := 0.0
var ghost := false
const FR := {"d": 0, "u": 1, "s": 2}

func setup() -> void:
	s = Sprite2D.new()
	s.texture = Art.sheet(d.get("sheet", id))
	s.region_enabled = true
	s.centered = false
	s.offset = Vector2(-16, -28)
	add_child(s)
	ghost = d.get("ghost", false)
	if ghost: G.W.add_light(self, 46, Color(0.35, 0.6, 0.85), 0.8, Vector2(0, -12))
	if d.get("lamp", false): G.W.add_light(self, 64, Color(1, 0.65, 0.3), 1.0, Vector2(6, -10))
	_place()
	_frame()

func center() -> Vector2: return position + Vector2(0, -6)

func _place() -> void:
	if d.has("cond") and not G.cond(d["cond"]):
		here = false
	elif d.has("route"):
		var r: Array = d["route"]
		var tm := G.t()
		here = tm >= r[0][0] and tm <= r[r.size() - 1][0]
		walk = false
		if here:
			for i in r.size() - 1:
				if tm >= r[i][0] and tm <= r[i + 1][0]:
					var a := Vector2(r[i][1], r[i][2])
					var b := Vector2(r[i + 1][1], r[i + 1][2])
					var span: float = maxf(0.001, r[i + 1][0] - r[i][0])
					position = a.lerp(b, (tm - r[i][0]) / span)
					walk = a.distance_to(b) > 4.0
					if walk and turn <= 0.0: face = (b - a).normalized()
					break
	else: here = true
	visible = here

func _process(dt: float) -> void:
	if G.W.busy_warp: return
	turn = maxf(0.0, turn - dt)
	t += dt
	if not G.W.frozen(): _place()
	if ghost:
		s.modulate = Color(0.62, 0.85, 1.25, 0.55 + 0.12 * sin(t * 2.3))
		s.position.y = sin(t * 1.7) * 2.0 - 3.0
	_frame()

func _frame() -> void:
	var k := "s" if absf(face.x) > absf(face.y) else ("u" if face.y < 0 else "d")
	var f := 0
	if walk and not G.W.frozen(): f = int(t * 6.0) % 4
	elif fmod(t + position.x, 2.6) > 2.3 and not ghost: f = 0
	s.region_rect = Rect2(f * 32, FR[k] * 32, 32, 32)
	s.flip_h = k == "s" and face.x < 0

func can_act() -> bool: return here
func act() -> void:
	face = (G.W.pl.position - position).normalized()
	turn = 3.0
	_frame()
	G.W.story.talk(id, self)
