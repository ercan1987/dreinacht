class_name Boss extends Node2D
## Die drei Glockenwächter und die Flutmutter.
var type := "rabe"
var hp := 20
var maxhp := 20
var st := "sleep"
var t := 0.0
var cd := 2.0
var awake := false
var dead := false
var s: Sprite2D
var sh: Sprite2D
var home := Vector2.ZERO
var vel := Vector2.ZERO
var z := 0.0
var blink := 0.0
var n := 0
var armor := 3
var phase := 1
var face := 1.0
var hands: Array[Sprite2D] = []
var hpos: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var hst := 0
var lure: Dictionary
const NAME := {"rabe": "Die Galgenkönigin", "knochen": "Der Beinwärter", "tiefe": "Lampreta, das lange Licht", "mutter": "Die Flutmutter"}
const SPR := {"rabe": "b_koenigin", "knochen": "b_waerter", "tiefe": "b_lampreta", "mutter": "b_mutter"}

func setup() -> void:
	home = position
	hp = {"rabe": 30, "knochen": 34, "tiefe": 48, "mutter": 90}[type]
	maxhp = hp
	sh = Sprite2D.new()
	sh.texture = Art.get_tex("hatch")
	sh.modulate = Color(0, 0, 0, 0.45)
	sh.scale = Vector2(1.6, 0.7)
	add_child(sh)
	s = Art.spr(SPR[type] + "0")
	add_child(s)
	match type:
		"tiefe": lure = G.W.add_light(self, 70, Color(1, 0.75, 0.35), 1.2, Vector2(50, -52))
		"knochen": G.W.add_light(self, 60, Color(1, 0.45, 0.15), 0.8, Vector2(0, -52))
		"rabe": G.W.add_light(self, 70, Color(0.7, 0.4, 0.5), 0.6, Vector2(0, -50))
		"mutter":
			G.W.add_light(self, 170, Color(0.45, 0.75, 0.8), 0.9, Vector2(0, -70))
			sh.visible = false
			z_index = -6
			for i in 2:
				var h := Art.spr("b_hand0")
				h.flip_h = i == 1
				G.W.ents.add_child(h)
				hands.append(h)
				hpos[i] = home + Vector2(-110 + i * 220, 40)
				h.position = hpos[i]

func center() -> Vector2:
	return position + Vector2(0, -34 if type != "mutter" else -60) + Vector2(0, z)

func wake() -> void:
	if awake: return
	awake = true
	st = "idle"
	t = 0.0
	cd = 1.6
	G.W._music()
	Snd.sfx("schrei" if type == "rabe" else "bruell")
	G.W.shake = 6.0
	get_tree().call_group("hud", "bossbar", self)

func _process(delta: float) -> void:
	var w: World = G.W
	if dead or w.frozen() or w.busy_warp: return
	var d := minf(delta, 0.05)
	if not awake:
		if w.room.has_point(w.pl.position) and w.room.has_point(home) and w.pl.position.distance_to(home) < 190.0:
			w.story.boss_intro(self)
		return
	t += d
	cd -= d
	blink = maxf(0.0, blink - d)
	var pp := w.pl.position
	match type:
		"rabe": _rabe(d, pp)
		"knochen": _knochen(d, pp)
		"tiefe": _tiefe(d, pp)
		"mutter": _mutter(d, pp)
	s.position.y = z
	sh.position.y = -4
	s.modulate = Color(2.6, 2.6, 2.6) if blink > 0.0 else Color.WHITE

func _touch(r: float, dm: int, off := Vector2(0, -8)) -> void:
	if (G.W.pl.position + Vector2(0, -6)).distance_to(position + off) < r: G.W.pl.hurt(dm, position)

# --- Galgenkönigin: kreist, wirft Federn, stürzt herab. Prallt sie gegen eine Säule, liegt sie am Boden.
func _rabe(d: float, pp: Vector2) -> void:
	var fr := int(t * 5.0) % 2
	match st:
		"idle":
			z = move_toward(z, -34.0, d * 50.0)
			var o := G.W.room.get_center() + Vector2(cos(t * 0.9) * 110.0, sin(t * 1.8) * 38.0 - 8.0)
			position += (o - position).limit_length(95.0 * d)
			if cd < 0.0:
				n += 1
				t = 0.0
				if n % 3 == 0: st = "feathers"
				else: st = "aim"; Snd.sfx("kraehe")
		"feathers":
			fr = 0
			if fmod(t, 0.38) < d:
				var a := (pp - position).angle()
				var c := 3 if hp > 15 else 5
				for i in c: G.W.shot("orb" if false else "feather", position + Vector2(0, -10), Vector2.from_angle(a + (i - (c - 1) / 2.0) * 0.32) * 130.0, 1, false)
				Snd.sfx("pfeil")
			if t > 1.3: st = "idle"; cd = 1.4; t = 0.0
		"aim":
			fr = 0
			z = move_toward(z, -44.0, d * 40.0)
			position.x = move_toward(position.x, pp.x, 60 * d) if absf(pp.y - position.y) > 60 else position.x
			if t > 0.8:
				st = "dive"; t = 0.0
				vel = (pp - position).normalized() * (215.0 if hp > 15 else 255.0)
				Snd.sfx("schrei", -4)
		"dive":
			fr = 2
			z = move_toward(z, -6.0, d * 160.0)
			position += vel * d
			_touch(22.0, 2)
			var bx := Rect2(position.x - 13, position.y - 12, 26, 14)
			if z > -20.0 and _hit_pillar(bx):
				_stun()
			elif t > 1.5 or not G.W.room.grow(-10).has_point(position):
				st = "idle"; cd = 1.1; t = 0.0
				position = position.clamp(G.W.room.position + Vector2(24, 40), G.W.room.end - Vector2(24, 16))
		"stun":
			fr = 3
			z = move_toward(z, 0.0, d * 80.0)
			s.position.x = sin(t * 18.0) * (1.0 if t > 2.6 else 0.0)
			if t > 3.6: st = "idle"; cd = 0.8; t = 0.0; Snd.sfx("kraehe")
	Art.set_spr(s, "b_koenigin%d" % fr)

func _hit_pillar(r: Rect2) -> bool:
	for q in G.W.props:
		if is_instance_valid(q) and q.obj.begins_with("pillar") and q.srect.grow(9).intersects(r): return true
	return false

func _stun() -> void:
	st = "stun"
	t = 0.0
	G.W.shake = 6.0
	Snd.sfx("stampf")
	G.W.bits(position + Vector2(0, -20), Color(0.2, 0.2, 0.32), 20, 120)

# --- Beinwärter: Rippenpanzer schützt das Herz. Stampfen, Fäuste oder Bomben brechen ihn.
func _knochen(d: float, pp: Vector2) -> void:
	var fr := 0
	match st:
		"idle":
			var v := (pp - position)
			if v.length() > 30: G.W.move(self, v.normalized() * (26.0 if hp > maxhp / 2 else 36.0) * d, 30, 14, true)
			s.position.x = sin(t * 5.0)
			_touch(24.0, 2, Vector2(0, -12))
			if cd < 0.0: st = "raise"; t = 0.0; n += 1
		"raise":
			fr = 1
			if t > (0.75 if hp > maxhp / 2 else 0.55):
				Snd.sfx("stampf", 2)
				G.W.shake = 7.0
				if position.distance_to(pp) < 58.0 and not G.W.pl.air(): G.W.pl.hurt(2, position)
				G.W.fx("fx_puff", position + Vector2(30, 0), 4)
				var c := 8 if n % 2 == 0 else 5
				for i in c:
					var a := (pp - position).angle() + (i - (c - 1) / 2.0) * (TAU / c if c == 8 else 0.3)
					G.W.shot("bone", position + Vector2.from_angle(a) * 20, Vector2.from_angle(a) * 105.0, 1, false)
				st = "rest"; t = 0.0
		"rest":
			_touch(24.0, 1, Vector2(0, -12))
			if t > 1.1: 
				st = "idle"; cd = randf_range(1.0, 1.8); t = 0.0
				if n % 3 == 0 and G.W.enemies.size() < 3:
					for i in 2: 
						var e := G.W.spawn_enemy("skelett", G.W.room.get_center() + Vector2(-110 + i * 220, 40), {"drop": "heart"})
						G.W.fx("fx_puff", e.position, 4)
		"open":
			fr = 2
			s.position.x = sin(t * 20.0) * (1.0 if t > 3.0 else 0.0)
			if t > 4.0: st = "idle"; armor = 3; cd = 1.0; t = 0.0; Snd.sfx("truhe")
	Art.set_spr(s, "b_waerter%d" % fr)

# --- Lampreta: schwimmt durch schwarzes Wasser. Trifft man die Laterne, erlischt sie und liegt still.
func _tiefe(d: float, pp: Vector2) -> void:
	var fr := 0
	lure["o"] = Vector2(50 * face, -52 + z)
	lure["off"] = st == "stun"
	match st:
		"idle":
			var o := G.W.room.get_center() + Vector2(cos(t * 0.7) * 120.0, sin(t * 1.4) * 44.0 + 14)
			var v := (o - position).limit_length(70.0 * d)
			position += v
			if absf(v.x) > 0.05: face = signf(v.x)
			z = sin(t * 2.0) * 3.0
			_touch(26.0, 1, Vector2(0, -24))
			if cd < 0.0:
				n += 1
				t = 0.0
				if n % 3 == 0: st = "rain"
				else: st = "aim"; Snd.sfx("bruell", -4)
		"rain":
			if fmod(t, 0.3) < d:
				for i in (3 if hp > maxhp / 2 else 4):
					var a := randf() * TAU
					G.W.shot("drop", position + Vector2(45 * face, -30), Vector2.from_angle(a) * 90.0, 1, false)
				Snd.sfx("spucken")
			if t > 1.6: st = "idle"; cd = 1.3; t = 0.0
		"aim":
			fr = 1
			face = signf(pp.x - position.x)
			s.position.x = sin(t * 50.0)
			if t > 0.75:
				st = "bite"; t = 0.0
				vel = (pp + Vector2(0, 18) - position).normalized() * (230.0 if hp > maxhp / 2 else 275.0)
				Snd.sfx("platsch")
		"bite":
			fr = 1
			position += vel * d
			_touch(27.0, 2, Vector2(22 * face, -20))
			if fmod(t, 0.1) < d: G.W.fx("fx_splash", position, 3)
			if t > 0.95 or not G.W.room.grow(-22).has_point(position):
				position = position.clamp(G.W.room.position + Vector2(40, 60), G.W.room.end - Vector2(40, 12))
				st = "idle"; cd = 1.5; t = 0.0
		"stun":
			fr = 2
			z = move_toward(z, 6.0, d * 10.0)
			if t > 4.0: st = "idle"; cd = 0.7; t = 0.0; Snd.sfx("bruell")
	Art.set_spr(s, "b_lampreta%d" % fr)
	s.flip_h = face < 0
	s.offset.x = -56 if face > 0 else -64

# --- Flutmutter: Hände greifen, das Maul öffnet sich. Erst die Hände, dann die Glocke in ihrem Rachen.
func _mutter(d: float, pp: Vector2) -> void:
	var fr := 0
	phase = 1 if hp > 60 else (2 if hp > 30 else 3)
	z = sin(Time.get_ticks_msec() / 700.0) * 3.0
	match st:
		"idle":
			for i in 2:
				var o := home + Vector2(-112 + i * 224, 50 + sin(t * 2.0 + i * 3) * 8)
				hpos[i] = hpos[i].move_toward(o, 160 * d)
			if cd < 0.0:
				n += 1
				t = 0.0
				if n % 4 == 0 or armor <= 0: st = "scream"; Snd.sfx("schrei")
				elif n % 4 == 2: st = "rain"
				else: st = "grab"; hst = 0 if pp.x < home.x else 1
		"grab":
			var tgt := pp if t < 0.7 else hpos[hst]
			if t < 0.7: hpos[hst] = hpos[hst].lerp(tgt + Vector2(0, -52), 1.0 - pow(0.004, d))
			elif t < 0.95: pass
			elif t < 1.1:
				hpos[hst].y += 380.0 * d
				if (hpos[hst] + Vector2(0, -14)).distance_to(pp + Vector2(0, -6)) < 24.0 and not G.W.pl.air(): G.W.pl.hurt(2, hpos[hst])
				if t + d >= 1.1:
					G.W.shake = 5.0
					Snd.sfx("stampf")
					G.W.fx("fx_puff", hpos[hst], 4)
					if phase >= 2:
						for i in 6: G.W.shot("drop", hpos[hst], Vector2.from_angle(i * TAU / 6) * 80.0, 1, false)
			elif t > 2.3 + (0.0 if phase == 1 else -0.5): st = "idle"; cd = 0.9 if phase < 3 else 0.4; t = 0.0
		"rain":
			fr = 1
			if fmod(t, 0.42 if phase == 1 else 0.3) < d:
				var a0 := (pp - (home + Vector2(0, -20))).angle()
				for i in range(-2, 3): G.W.shot("drop", home + Vector2(0, -14), Vector2.from_angle(a0 + i * 0.36 + randf_range(-0.1, 0.1)) * (95.0 + phase * 12), 1, false)
				Snd.sfx("spucken")
			if t > 1.8: st = "idle"; cd = 1.0; t = 0.0
		"scream":
			fr = 1
			if t < 1.0: G.W.shake = 3.0
			if t > 0.8 and t - d <= 0.8 and phase >= 2 and G.W.enemies.size() < 3:
				for i in phase - 1: G.W.spawn_enemy("ertrunken", home + Vector2(-60 + i * 120, 90), {"drop": "heart"})
			if t > 4.6: st = "idle"; cd = 0.8; armor = 4; t = 0.0
		"stun":
			fr = 2
			if t > 1.0: st = "scream"; t = 1.2
	for i in 2:
		hands[i].position = hpos[i].round()
		Art.set_spr(hands[i], "b_hand1" if st == "grab" and i == hst and t > 0.95 else "b_hand0")
		hands[i].flip_h = i == 1
		hands[i].modulate = Color(2, 2, 2) if blink > 0 and st != "scream" and i == hst else Color.WHITE
	Art.set_spr(s, "b_mutter%d" % fr)

func try_hit(at: Vector2, r: float, dm: int, how: String, _from: Vector2) -> bool:
	if dead or not awake or blink > 0.0: return false
	match type:
		"rabe":
			if st == "stun":
				if at.distance_to(position + Vector2(0, -24)) < r + 26: return _dmg(dm)
			elif at.distance_to(position + Vector2(0, -34)) < r + 22 and how == "arrow" and st != "dive": return _dmg(1)
		"knochen":
			if st == "open":
				if at.distance_to(position + Vector2(0, -28)) < r + 26: return _dmg(dm)
			elif at.distance_to(position + Vector2(0, -26)) < r + 26:
				if how in ["stomp", "fist", "bomb"]:
					armor -= 3 if how == "bomb" else (2 if how == "stomp" else 1)
					blink = 0.2
					Snd.sfx("treffer")
					G.W.bits(center(), Color(0.85, 0.8, 0.66), 12, 110)
					if armor <= 0: st = "open"; t = 0.0; Snd.sfx("bruell"); G.W.shake = 5.0
				else: Snd.sfx("eis")
				return true
		"tiefe":
			if st == "stun":
				if at.distance_to(position + Vector2(0, -24)) < r + 34: return _dmg(dm)
			elif at.distance_to(position + Vector2(50 * face, -46)) < r + 14 or (st == "bite" and at.distance_to(position + Vector2(20 * face, -24)) < r + 24):
				if how == "arrow" or how == "claw" or st == "bite" or how == "bomb" or how == "sword":
					st = "stun"; t = 0.0
					Snd.sfx("eis", 4); Snd.sfx("bruell")
					G.W.bits(position + Vector2(50 * face, -48), Color(1, 0.8, 0.4), 16, 90)
					return true
			elif at.distance_to(position + Vector2(0, -24)) < r + 26:
				Snd.sfx("eis", -4)
				return true
		"mutter":
			if st == "scream" and t > 0.3 and at.distance_to(home + Vector2(0, -34)) < r + 24: return _dmg(dm)
			if st == "grab" and t > 1.05 and at.distance_to(hpos[hst] + Vector2(0, -22)) < r + 18:
				armor -= 1
				_dmg(dm)
				if armor <= 0 and not dead: st = "scream"; t = 0.0; Snd.sfx("schrei")
				return true
			if how == "arrow" and at.distance_to(home + Vector2(0, -60)) < 50.0:
				Snd.sfx("eis", -4)
				return true
	return false

func _dmg(dm: int) -> bool:
	hp -= dm
	blink = 0.18
	Snd.sfx("treffer")
	G.W.bits(center(), Color(0.6, 0.12, 0.16), 10, 100)
	if hp <= 0:
		dead = true
		G.W.story.boss_dead(self)
	return true
