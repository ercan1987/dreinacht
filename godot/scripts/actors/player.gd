class_name Player extends Node2D
## Die Spielfigur mit allen Maskenformen.
var st := "idle"            ## idle, atk, roll, glide, stomp, cast, fall, hurt, dash, dead, get
var face := Vector2.DOWN
var t := 0.0
var inv := 0.0
var combo := 0
var queued := false
var moving := false
var step_t := 0.0
var safe := Vector2.ZERO
var safe_t := 0.0
var s: Sprite2D
var sh: Polygon2D
var slash: Sprite2D
var vel := Vector2.ZERO
var z := 0.0
var glide_left := 0.0
var charge := 0.0
var push_t := 0.0
var light: Dictionary
var swim := false
var trail_t := 0.0
var regen := 0.0
var hint: Node = null
const SHEET := {"": "hero", "kerze": "h_kerze", "hetz": "h_hetz", "toten": "h_toten", "rabe": "rabe", "stein": "stein", "tiefe": "tiefe", "zwoelf": "zwoelf"}

func setup() -> void:
	sh = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10: pts.append(Vector2(cos(i * TAU / 10) * 6.0, sin(i * TAU / 10) * 2.4))
	sh.polygon = pts
	sh.color = Color(0, 0, 0.03, 0.5)
	sh.position.y = -1
	add_child(sh)
	s = Sprite2D.new()
	s.region_enabled = true
	s.centered = false
	s.offset = Vector2(-16, -28)
	add_child(s)
	slash = Sprite2D.new()
	slash.visible = false
	slash.position = Vector2(0, -9)
	add_child(slash)
	light = G.W.add_light(self, 74, Color(1.0, 0.72, 0.42), 0.95, Vector2(0, -8))
	look()

func look() -> void:
	s.texture = Art.sheet(SHEET[G.form])
	match G.form:
		"kerze": light["r"] = 150.0; light["c"] = Color(1.0, 0.8, 0.5)
		"rabe": light["r"] = 82.0; light["c"] = Color(0.75, 0.6, 0.9)
		"stein": light["r"] = 82.0; light["c"] = Color(1.0, 0.6, 0.3)
		"tiefe": light["r"] = 84.0; light["c"] = Color(0.45, 0.95, 0.8)
		"zwoelf": light["r"] = 120.0; light["c"] = Color(1.0, 0.92, 0.7)
		_: light["r"] = 92.0; light["c"] = Color(1.0, 0.72, 0.42)

func human() -> bool: return G.form not in G.FORMS
func air() -> bool: return st == "glide" or z < -2.0
func center() -> Vector2: return position + Vector2(0, -8)

func set_form(f: String, quiet := false) -> void:
	if f != "" and not G.mask(f): return
	if st in ["fall", "dead", "glide"]: return
	if f == "zwoelf" and not (G.W.boss and is_instance_valid(G.W.boss)):
		Snd.sfx("nein")
		get_tree().call_group("hud", "toast", "Die Maske schweigt. Kein Wächter ist nah.")
		return
	if f == G.form: f = ""
	if swim and f != "tiefe":
		Snd.sfx("nein")
		get_tree().call_group("hud", "toast", "Nicht im Wasser.")
		return
	var big := f in G.FORMS or G.form in G.FORMS
	G.form = f
	if not quiet:
		G.W.fx("fx_puff", position + Vector2(0, -8), 4)
		if big:
			Snd.sfx("maske", -3)
			G.W.shake = 2.0
			G.W.flash = 0.25
		else: Snd.sfx("ok")
	st = "idle"
	look()
	G.changed.emit()

func speed() -> float:
	var v := 78.0
	match G.form:
		"rabe": v = 86.0
		"stein": v = 58.0
		"tiefe": v = 112.0 if swim else 74.0
		"hetz": v = 122.0
		"zwoelf": v = 90.0
	return v

func _process(delta: float) -> void:
	var w: World = G.W
	var d := minf(delta, 0.05)
	if w.frozen() or w.busy_warp:
		moving = false
		_frame(d)
		return
	t += d
	inv = maxf(0.0, inv - d)
	match st:
		"idle": _idle(d)
		"atk": _atk(d)
		"roll", "dash":
			w.move(self, vel * d, 10, 7, false, true)
			if t > (0.32 if st == "roll" else 0.36): st = "idle"
			_hazard(d)
			if st == "dash":
				trail_t -= d
				if trail_t < 0:
					trail_t = 0.07
					w.fx("fx_splash", position, 3)
					w.strike(position + Vector2(0, -6) + vel.normalized() * 8, 9, 2, "claw", position)
		"glide": _glide(d)
		"stomp": _stomp(d)
		"hurt":
			w.move(self, vel * d, 10, 7, false, true)
			vel *= pow(0.01, d)
			if t > 0.22: st = "idle"
			_hazard(d)
		"fall":
			s.scale = Vector2.ONE * maxf(0.05, 1.0 - t * 1.7)
			if t > 0.6: _back()
	if not w.frozen(): _hint()
	_frame(d)

func _idle(d: float) -> void:
	var w: World = G.W
	var v := Inp.dir()
	moving = v.length() > 0.15
	if moving:
		if absf(v.x) > absf(v.y) * 1.05: face = Vector2(signf(v.x), 0)
		elif absf(v.y) > absf(v.x) * 1.05: face = Vector2(0, signf(v.y))
		var hit := w.move(self, v * speed() * d, 12.0 if G.form == "stein" else 10.0, 7, false, true, true)
		_push(hit, v, d)
		step_t += d * speed() / 78.0
	else:
		push_t = 0.0
		step_t = 0.0
	_hazard(d)
	if st != "idle": return
	if Inp.just("tapa"):
		if hint: _interact()
		else: _start_atk()
	elif Inp.just("act") and hint: _interact()
	elif Inp.just("atk"): _start_atk()
	elif Inp.just("abil"): _ability()
	elif Inp.just("item"): _item()
	elif Inp.just("cyc"): _cycle()
	elif Inp.just("bell") and G.has("bell"): G.M.open_bell()
	else:
		for i in 7:
			if Inp.just("m%d" % (i + 1)): set_form(G.MASKS[i])
	if human() and Inp.held("atk") and G.has("sword"):
		charge += d
		if charge > 0.7 and fmod(charge, 0.12) < d: w.bits(position + Vector2(0, -8), Color(1, 0.9, 0.6), 1, 30)
	else:
		if charge > 0.7: _spin()
		charge = 0.0

func _push(hit: bool, v: Vector2, d: float) -> void:
	if not hit or v.length() < 0.5 or (absf(v.x) > 0.3 and absf(v.y) > 0.3):
		push_t = 0.0
		return
	push_t += d
	if push_t > (0.12 if G.form == "stein" else 0.28):
		push_t = 0.0
		if G.form in ["rabe"]: return
		var r := G.W.box(position + face * 5.0)
		for q in G.W.dyn:
			if is_instance_valid(q) and q.srect.intersects(r): q.push(face)

func _hazard(d: float) -> void:
	var w: World = G.W
	if air(): return
	var g := w.ground(position + Vector2(0, -3))
	var was := swim
	swim = g == 3 and G.form == "tiefe"
	if swim != was:
		Snd.sfx("platsch", -4)
		w.fx("fx_splash", position, 3)
	if g == 2 or (g == 3 and not swim):
		if st in ["roll"] and t < 0.3 and g == 2: return
		st = "fall"
		t = 0.0
		if g == 3:
			Snd.sfx("platsch")
			w.fx("fx_splash", position, 3)
		else: Snd.sfx("gleiten")
		return
	if g == 0 and st == "idle":
		safe_t += d
		if safe_t > 0.25:
			var ok := true
			for q: Vector2 in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 7), Vector2(0, -12)]:
				if w.ground(position + q) in [2, 3]: ok = false
			if ok and not w.hits_solid(w.box(position)):
				safe = position
				safe_t = 0.0

func _back() -> void:
	s.scale = Vector2.ONE
	st = "idle"
	position = safe
	if G.W.ground(safe) == 3 and G.form != "tiefe":
		_strand()
	inv = 1.2
	if not G.W.room.has_point(position): G.W.room = G.W._room_at(position)
	_lose(1)

## Die Flut hat den letzten sicheren Ort verschluckt: nächste trockene Stelle suchen
func _strand() -> void:
	for r in range(1, 40):
		for a in 24:
			var q := safe + Vector2.from_angle(a * TAU / 24) * r * 12.0
			if G.W.ground(q) == 0 and G.W.ground(q + Vector2(0, -8)) == 0 and not G.W.blocked(G.W.box(q), true):
				position = q
				safe = q
				return

func _ability() -> void:
	var v := Inp.dir()
	var dd := v.normalized() if v.length() > 0.2 else face
	match G.form:
		"rabe":
			st = "glide"
			t = 0.0
			glide_left = 1.25
			vel = dd * 122.0
			Snd.sfx("gleiten")
		"stein":
			st = "stomp"
			t = 0.0
		"tiefe":
			st = "dash" if swim else "roll"
			t = 0.0
			vel = dd * (235.0 if swim else 170.0)
			Snd.sfx("platsch" if swim else "rolle", -4)
			inv = 0.25
		_:
			st = "roll"
			t = 0.0
			vel = dd * (215.0 if G.form == "hetz" else 175.0)
			inv = 0.28
			Snd.sfx("rolle", -4)
	if absf(dd.x) > absf(dd.y): face = Vector2(signf(dd.x), 0)
	else: face = Vector2(0, signf(dd.y))

func _glide(d: float) -> void:
	var v := Inp.dir()
	if v.length() > 0.2: vel = vel.lerp(v.normalized() * 122.0, 1.0 - pow(0.02, d))
	G.W.move(self, vel * d, 8, 6, false, true)
	glide_left -= d
	z = lerpf(z, -11.0, 1.0 - pow(0.001, d))
	if randf() < d * 14.0: G.W.bits(position + Vector2(0, -14), Color(0.15, 0.16, 0.26), 1, 20)
	if glide_left <= 0.0 or (not Inp.held("abil") and t > 0.25):
		st = "idle"
		z = 0.0
		Snd.sfx("busch", -8)

func _stomp(d: float) -> void:
	z = -sin(minf(1.0, t / 0.3) * PI) * 12.0
	if t > 0.3 and z > -1.0 and t < 0.4 + d and combo != 99:
		combo = 99
		z = 0.0
		Snd.sfx("stampf")
		G.W.shake = 5.0
		G.W.fx("fx_puff", position, 4)
		G.W.bits(position, Color(0.5, 0.45, 0.42), 16, 120)
		G.W.strike(position + Vector2(0, -6), 30.0, 3, "stomp", position)
	if t > 0.55:
		st = "idle"
		combo = 0
		z = 0.0

func _start_atk() -> void:
	var w: World = G.W
	var dm := G.dmg()
	if human() and not G.has("sword"): return
	st = "atk"
	t = 0.0
	queued = false
	match G.form:
		"rabe":
			Snd.sfx("pfeil")
			w.shot("feather", position + face * 8, face * 230, 1 + int(G.has("sword2")), true)
		"stein":
			Snd.sfx("hieb2", 1)
			w.strike(center() + face * 14, 13.0, 2 * dm, "fist", position)
		"tiefe":
			Snd.sfx("hieb")
			w.strike(center() + face * 11, 11.0, dm, "claw", position)
		"zwoelf":
			Snd.sfx("hieb2")
			w.strike(center() + face * 16, 18.0, 4 * dm, "sword", position)
			w.shot("orb", position + face * 10, face * 260, 3, true)
		_:
			Snd.sfx("hieb" if combo % 2 == 0 else "hieb2")
			w.strike(center() + face * 13, 13.5, dm * (2 if combo == 2 else 1), "sword", position)
	_show_slash()

func _spin() -> void:
	st = "atk"
	t = 0.0
	combo = 3
	Snd.sfx("hieb2", 3)
	G.W.strike(center(), 27.0, 2 * G.dmg(), "sword", position)
	G.W.shake = 2.0

func _show_slash() -> void:
	if G.form == "rabe": return
	slash.visible = true
	slash.rotation = face.angle()
	slash.flip_v = combo % 2 == 1
	slash.z_index = 2 if face.y >= 0 else -1
	slash.modulate = {"stein": Color(0.7, 0.65, 0.6), "tiefe": Color(0.5, 1.0, 0.85), "zwoelf": Color(1.4, 1.2, 0.7)}.get(G.form, Color(1.1, 1.15, 1.25) if not G.has("sword2") else Color(0.6, 1.2, 1.1))

func _atk(d: float) -> void:
	var L := 0.24 if G.form != "stein" else 0.36
	if combo == 3:
		slash.visible = true
		slash.texture = Art.get_tex("fx_slash1")
		slash.rotation = t / 0.36 * TAU + face.angle()
		L = 0.36
	else:
		slash.texture = Art.get_tex("fx_slash%d" % mini(2, int(t / (L * 0.72) * 3.0)))
		if t > L * 0.72: slash.visible = false
	if t < 0.1: G.W.move(self, face * 60.0 * d, 10, 7, true, true)
	if t > 0.08 and (Inp.just("atk") or Inp.just("tapa")): queued = true
	if t > L:
		slash.visible = false
		st = "idle"
		if human() and queued and combo < 2:
			combo += 1
			var v := Inp.dir()
			if v.length() > 0.3: face = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
			_start_atk()
		else: combo = 0

func _item() -> void:
	var w: World = G.W
	if not human():
		Snd.sfx("nein")
		get_tree().call_group("hud", "toast", "Nur ohne Verwandlungsmaske.")
		return
	match G.c["sel"]:
		"bow":
			if G.c["arrows"] <= 0: Snd.sfx("nein"); return
			G.c["arrows"] -= 1
			Snd.sfx("pfeil")
			w.shot("arrow", position + face * 8, face * 270, 2 * G.dmg(), true)
			st = "atk"; t = 0.1; combo = 0; slash.visible = false
		"bomb":
			if G.c["bombs"] <= 0: Snd.sfx("nein"); return
			G.c["bombs"] -= 1
			var v := Inp.dir()
			w.shot("bomb", position + face * 9, face * (150.0 if v.length() > 0.3 else 0.0), 4, true)
		"potion": 
			if G.c["potion"] <= 0: Snd.sfx("nein"); return
			G.c["potion"] -= 1
			Snd.sfx("herz")
			G.heal(99)
			w.bits(center(), Color(0.9, 0.3, 0.3), 14, 60)
	G.changed.emit()

func _cycle() -> void:
	var o: Array[String] = []
	if G.has("bow"): o.append("bow")
	if G.has("bomb"): o.append("bomb")
	if G.c["potion"] > 0: o.append("potion")
	if o.is_empty(): return
	G.c["sel"] = o[(o.find(G.c["sel"]) + 1) % o.size()]
	Snd.sfx("wahl")
	G.changed.emit()

func _hint() -> void:
	hint = null
	var best := 24.0
	var at := position + Vector2(0, -5) + face * 9.0
	for n in G.W.things:
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.can_act(): continue
		var c: Vector2 = n.center()
		var r := 0.0
		if n is Prop: r = maxf((n as Prop).srect.size.x, (n as Prop).srect.size.y) * 0.3
		var q := minf(at.distance_to(c), (position + Vector2(0, -5)).distance_to(c) + 1.0) - r
		if q < best:
			best = q
			hint = n

func _interact() -> void:
	Inp.stick = Vector2.ZERO if Inp.touch else Inp.stick
	hint.act()

func hurt(n: int, from: Vector2) -> bool:
	if inv > 0.0 or st in ["fall", "dead", "roll"] or G.W.frozen(): return false
	if G.form == "stein" and n > 1: n -= 1
	if G.form == "rabe": n += 0
	st = "hurt"
	z = 0.0
	t = 0.0
	slash.visible = false
	charge = 0.0
	combo = 0
	inv = 1.0
	vel = (position - from).normalized() * (190.0 if G.form != "stein" else 70.0)
	G.W.shake = 3.0
	Snd.sfx("autsch")
	G.W.bits(center(), Color(0.7, 0.12, 0.15), 8, 80)
	_lose(n)
	return true

func _lose(n: int) -> void:
	G.hp = maxi(0, G.hp - n)
	G.changed.emit()
	if G.hp <= 0 and st != "dead":
		st = "dead"
		t = 0.0
		G.W.story.died()

func _frame(d: float) -> void:
	if s == null: return
	var row := 2 if face.x != 0 else (1 if face.y < 0 else 0)
	var f := 0
	match st:
		"idle":
			if moving: f = int(step_t * 8.0) % 4
		"atk": f = 4 + mini(2, int(t / 0.24 * 3.0))
		"roll", "dash": f = 9 + int(t * 16.0) % 4
		"glide": f = 7
		"stomp": f = 7 if t < 0.3 else 5
		"cast": f = 7
		"hurt", "dead": f = 8
	if swim and st == "idle": f = int(Time.get_ticks_msec() / 160.0) % 4 if moving else 0
	s.region_rect = Rect2(f * 32, row * 32, 32, 32)
	s.flip_h = face.x < 0
	s.position.y = z
	if swim and st != "dash":
		s.region_rect.size.y = 20
		s.position.y = 7
		if moving and randf() < d * 5.0: G.W.fx("fx_splash", position + Vector2(0, 2), 3)
	if st == "dead": s.rotation = minf(PI / 2, t * 6.0)
	sh.visible = not swim and st != "fall"
	s.modulate.a = 0.35 if inv > 0.0 and st != "roll" and fmod(inv, 0.14) < 0.07 else 1.0
