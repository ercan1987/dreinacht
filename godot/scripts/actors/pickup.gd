class_name Pickup extends Node2D
var k := "coin"
var t := 0.0
var s: Sprite2D
var vy := -70.0
var z := 0.0
func _ready() -> void:
	s = Art.spr("i_" + k)
	add_child(s)
func _process(d: float) -> void:
	if G.W.frozen(): return
	t += d
	vy += 260.0 * d
	z = minf(0.0, z + vy * d)
	s.position.y = z + (-1.0 if fmod(t, 0.8) < 0.4 else 0.0)
	if t > 9.0: visible = fmod(t, 0.16) < 0.08
	if t > 11.0: queue_free()
	if t > 0.25 and G.W.pl.position.distance_to(position) < 13.0: take()
func take() -> void:
	match k:
		"coin": G.coins(1); Snd.sfx("muenze", -3)
		"coin5": G.coins(5); Snd.sfx("muenze", -2)
		"coin20": G.coins(20); Snd.sfx("muenze", 0)
		"heart": G.heal(2); Snd.sfx("herz")
		"arrow": G.c["arrows"] = mini(30, G.c["arrows"] + 5); Snd.sfx("herz")
		"bomb": G.c["bombs"] = mini(20, G.c["bombs"] + 3); Snd.sfx("herz")
	queue_free()
