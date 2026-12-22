class_name Shot extends Node2D
## Pfeil, Feder, Knochen, Speichel, Tropfen, Pechbombe
const SPR := {"arrow": "p_arrow", "feather": "p_feather", "bone": "p_bone", "spit": "p_spit", "orb": "p_orb", "drop": "p_drop", "bomb": "i_bomb"}
var type := "arrow"
var vel := Vector2.ZERO
var dmg := 1
var mine := false
var t := 0.0
var s: Sprite2D
var life := 1.6
var lift := 8.0
func _ready() -> void:
	s = Sprite2D.new()
	s.texture = Art.get_tex(SPR[type])
	s.position.y = -lift
	add_child(s)
	if type in ["arrow", "feather"]: s.rotation = vel.angle()
	if type == "bomb":
		life = 1.9
		s.position.y = -6
	if type == "orb": G.W.add_light(self, 34, Color(0.6, 0.3, 0.9), 0.8, Vector2(0, -8))
	if type == "bomb": G.W.add_light(self, 26, Color(1, 0.5, 0.2), 0.7, Vector2(3, -14))
func _process(d: float) -> void:
	var w: World = G.W
	if w.frozen(): return
	t += d
	if type == "bomb":
		if vel.length() > 5.0:
			w.move(self, vel * d, 8, 6, false)
			vel *= pow(0.02, d)
		if fmod(t, 0.45) < d: Snd.sfx("lunte", -8)
		s.modulate = Color(2, 1.2, 1) if t > 1.1 and fmod(t, 0.16) < 0.08 else Color.WHITE
		if t > life:
			w.explode(position)
			queue_free()
		return
	position += vel * d
	if type == "bone": s.rotation += d * 14.0
	if t > life:
		_end()
		return
	if w.ground(position) == 1 or w.hits_solid(Rect2(position - Vector2(2, 3), Vector2(4, 4))):
		if mine: w.strike(position + Vector2(0, -6) + vel.normalized() * 6, 7.0, dmg, "arrow", position)
		_end()
		return
	if mine:
		if w.strike(position + Vector2(0, -6), 5.0, dmg, "arrow", position): _end()
	elif (w.pl.position + Vector2(0, -8)).distance_to(position + Vector2(0, -8)) < 9.0:
		if w.pl.hurt(dmg, position - vel.normalized() * 8): _end()
func _end() -> void:
	if type in ["arrow", "feather"]: Snd.sfx("pfeiltreffer", -6)
	G.W.bits(position + Vector2(0, -6), {"arrow": Color(0.6, 0.5, 0.35), "feather": Color(0.5, 0.35, 0.6), "bone": Color(0.85, 0.8, 0.65), "spit": Color(0.45, 0.7, 0.35), "orb": Color(0.6, 0.4, 0.7), "drop": Color(0.3, 0.55, 0.55)}[type], 5, 45)
	queue_free()
