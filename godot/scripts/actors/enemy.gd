class_name Enemy extends Node2D
## Alle normalen Gegner; Verhalten je Art in „ai“.
const T := {
	"ghul": {"hp": 4, "dmg": 1, "spd": 24, "ai": "lunge", "sheet": "ghul", "undead": 1, "see": 92},
	"skelett": {"hp": 4, "dmg": 1, "spd": 32, "ai": "thrower", "sheet": "skelett", "undead": 1, "see": 120},
	"ertrunken": {"hp": 6, "dmg": 2, "spd": 22, "ai": "lunge", "sheet": "ertrunken", "undead": 1, "see": 100, "wet": 1},
	"ritter": {"hp": 16, "dmg": 2, "spd": 26, "ai": "charge", "sheet": "ritter", "see": 130, "rad": 10},
	"kultist": {"hp": 5, "dmg": 1, "spd": 20, "ai": "caster", "sheet": "kultist", "see": 130},
	"sackmann": {"hp": 14, "dmg": 2, "spd": 38, "ai": "sack", "sheet": "sackmann", "see": 80, "rad": 10},
	"kraehe": {"hp": 2, "dmg": 1, "spd": 95, "ai": "swoop", "spr": "e_kraehe", "fly": 1, "see": 96},
	"hand": {"hp": 4, "dmg": 1, "spd": 0, "ai": "burrow", "spr": "e_hand", "see": 78},
	"speier": {"hp": 3, "dmg": 1, "spd": 0, "ai": "spit", "spr": "e_speier", "see": 125, "rad": 9},
	"motte": {"hp": 1, "dmg": 1, "spd": 46, "ai": "flutter", "spr": "e_motte", "fly": 1, "see": 90},
	"mahr": {"hp": 6, "dmg": 2, "spd": 26, "ai": "phase", "spr": "e_mahr", "fly": 1, "see": 130, "rad": 10},
	"qualle": {"hp": 3, "dmg": 1, "spd": 22, "ai": "drift", "spr": "e_qualle", "wet": 1, "fly": 1, "see": 100},
	"ratte": {"hp": 1, "dmg": 1, "spd": 60, "ai": "scurry", "spr": "e_ratte", "see": 60}}
var type := "ghul"
var d := {}
var q := {}
var hp := 3
var rad := 7.0
var st := "wait"
var t := 0.0
var cd := 1.0
var face := Vector2.DOWN
var vel := Vector2.ZERO
var kb := Vector2.ZERO
var s: Sprite2D
var home := Vector2.ZERO
var blink := 0.0
var z := 0.0
var tele := 0.0
var walkf := 0.0
var goal := Vector2.ZERO
var alpha := 1.0

func setup() -> void:
	q = T[type]
	hp = q["hp"]
	rad = q.get("rad", 7)
	home = position
	goal = position
	cd = randf_range(0.4, 1.5)
	s = Sprite2D.new()
	s.centered = false
	if q.has("sheet"):
		s.texture = Art.sheet(q["sheet"])
		s.region_enabled = true
		s.offset = Vector2(-16, -28)
	else:
		Art.set_spr(s, q["spr"] + ("2" if type == "kraehe" else "0"))
	add_child(s)
	if type == "qualle": G.W.add_light(self, 44, Color(0.3, 0.9, 0.7), 0.7, Vector2(0, -14))
	if type == "kultist": G.W.add_light(self, 40, Color(1, 0.4, 0.2), 0.6, Vector2(0, -12))
	if type == "hand": rad = 8

func fooled() -> bool: return q.has("undead") and G.form == "toten"

func _process(delta: float) -> void:
	var w: World = G.W
	if w.frozen() or w.busy_warp or hp <= 0: return
	var dt := minf(delta, 0.05)
	var pp := w.pl.position
	var dist := position.distance_to(pp)
	if dist > 330.0 or not w.room.grow(8).has_point(position): return
	t += dt
	cd -= dt
	blink = maxf(0.0, blink - dt)
	if kb.length() > 4.0:
		w.move(self, kb * dt, 10, 7, not q.has("fly") , q.has("wet"))
		kb *= pow(0.004, dt)
	var sees := dist < (q["see"] as float) and not fooled() and w.pl.st != "dead"
	call("_" + (q["ai"] as String), dt, pp, dist, sees)
	if _touchy() and dist < rad + 5.0 and not fooled() and absf(z) < 14.0:
		if w.pl.hurt(q["dmg"], position) and type == "motte": pass
	_frame(dt)

func _touchy() -> bool:
	match type:
		"hand": return st in ["up", "grab"]
		"kraehe": return st == "dive"
		"mahr": return alpha > 0.6
	return true

func _go(v: Vector2, dt: float) -> bool:
	if v.length() > 0.1:
		face = v.normalized()
		walkf += dt * v.length() / 9.0
	return G.W.move(self, v * dt, 10, 7, not q.has("fly"), q.has("wet"), true)

func _wander(dt: float, sp: float) -> void:
	if position.distance_to(goal) < 4.0 or t > 4.0:
		t = 0.0
		goal = home + Vector2(randf_range(-34, 34), randf_range(-26, 26))
		tele = randf_range(0.3, 1.6)
	if tele > 0.0: tele -= dt; return
	if _go((goal - position).normalized() * sp, dt): goal = position

func _lunge(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	match st:
		"wait":
			if sees:
				_go((pp - position).normalized() * (q["spd"] as float), dt)
				if dist < 40.0 and cd < 0.0: st = "aim"; t = 0.0
			else: _wander(dt, (q["spd"] as float) * 0.5)
		"aim":
			s.position.x = sin(t * 60.0) * 1.0
			if t > 0.42:
				st = "leap"; t = 0.0; s.position.x = 0
				vel = (pp - position).normalized() * 150.0
				face = vel.normalized()
				Snd.sfx("hieb2", -6)
		"leap":
			G.W.move(self, vel * dt, 10, 7, true, q.has("wet"))
			if t > 0.3: st = "wait"; cd = randf_range(1.0, 1.9); t = 0.0

func _thrower(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	if not sees: _wander(dt, 14.0); return
	var v := (pp - position).normalized()
	if st == "aim":
		face = v
		if t > 0.4:
			G.W.shot("bone", position + v * 8, v * 125.0, 1, false)
			Snd.sfx("hieb2", -8)
			st = "wait"; cd = randf_range(1.3, 2.1)
		return
	var want := Vector2.ZERO
	if dist < 52.0: want = -v
	elif dist > 84.0: want = v
	else: want = v.orthogonal() * (1.0 if fmod(t, 3.0) < 1.5 else -1.0)
	_go(want * (q["spd"] as float), dt)
	if cd < 0.0: st = "aim"; t = 0.0

func _charge(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	match st:
		"wait":
			if not sees: _wander(dt, 12.0); return
			_go((pp - position).normalized() * (q["spd"] as float), dt)
			if cd < 0.0 and dist < 96.0: st = "aim"; t = 0.0; Snd.sfx("schalter", -4)
			elif dist < 26.0 and cd < 0.7: st = "aim2"; t = 0.0
		"aim":
			face = (pp - position).normalized()
			s.position.x = sin(t * 50.0)
			if t > 0.55: st = "run"; t = 0.0; vel = face * 185.0; s.position.x = 0; Snd.sfx("bruell", -10)
		"run":
			if G.W.move(self, vel * dt, 12, 8, true):
				st = "daze"; t = 0.0; G.W.shake = 4.0; Snd.sfx("stampf", -4)
			elif t > 0.7: st = "wait"; cd = 1.4
		"aim2":
			face = (pp - position).normalized()
			if t > 0.35:
				st = "wait"; cd = 1.6; Snd.sfx("hieb2")
				if dist < 32.0: G.W.pl.hurt(q["dmg"], position)
		"daze":
			s.position.x = sin(t * 14.0) * 1.0
			if t > 1.5: st = "wait"; cd = 1.0; s.position.x = 0

func _caster(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	face = (pp - position).normalized()
	match st:
		"wait":
			if sees and cd < 0.0: st = "aim"; t = 0.0
		"aim":
			if t > 0.6:
				for a: float in [-0.35, 0.0, 0.35]: G.W.shot("orb", position + face * 8, face.rotated(a) * 95.0, 1, false)
				Snd.sfx("geist", -8)
				st = "gone"; t = 0.0
		"gone":
			alpha = clampf(1.0 - t * 2.5, 0.0, 1.0) if t < 0.8 else clampf((t - 0.8) * 3.0, 0.0, 1.0)
			if t > 0.75 and t - dt <= 0.75:
				for i in 12:
					var n := pp + Vector2.from_angle(randf() * TAU) * randf_range(55, 90)
					if not G.W.blocked(G.W.box(n), true) and G.W.room.has_point(n): position = n; break
			if t > 1.3: st = "wait"; cd = randf_range(0.7, 1.4); alpha = 1.0

func _sack(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	if st in ["wait", "aim", "leap"]: _lunge(dt, pp, dist, sees or hp < 14)

func _swoop(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	match st:
		"wait":
			z = 0.0
			if sees: st = "rise"; t = 0.0; Snd.sfx("kraehe", -8)
		"rise":
			z = move_toward(z, -30.0, dt * 60.0)
			var o := pp + Vector2.from_angle(t * 1.8 + position.x) * 58.0
			position += (o - position).limit_length(75.0 * dt)
			face = (pp - position).normalized()
			if t > 1.6: st = "dive"; t = 0.0; vel = (pp - position).normalized() * 175.0; face = vel.normalized()
		"dive":
			z = lerpf(-30.0, -4.0, minf(1.0, t * 3.5)) if t < 0.5 else lerpf(-4.0, -30.0, (t - 0.5) * 2.0)
			position += vel * dt
			if t > 1.0: st = "rise"; t = randf_range(-0.6, 0.6)

func _burrow(_dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	match st:
		"wait":
			Art.set_spr(s, "e_hand0")
			if sees and cd < 0.0:
				if dist > 26.0:
					var n := position.move_toward(pp, 46.0)
					if not G.W.blocked(G.W.box(n), true) and n.distance_to(home) < 110.0: position = n; G.W.bits(position, Color(0.25, 0.3, 0.2), 5, 40)
					cd = 0.65
				else: st = "up"; t = 0.0; Snd.sfx("busch")
		"up":
			Art.set_spr(s, "e_hand1")
			if t > 0.35: st = "grab"; t = 0.0
		"grab":
			Art.set_spr(s, "e_hand2")
			if t > 1.1: st = "wait"; cd = 1.3

func _spit(_dt: float, pp: Vector2, _dist: float, sees: bool) -> void:
	if st == "aim":
		Art.set_spr(s, "e_speier1")
		if t > 0.35:
			var v := (pp - position).normalized()
			G.W.shot("spit", position + v * 8, v * 105.0, 1, false)
			Snd.sfx("spucken", -4)
			st = "wait"; cd = randf_range(1.2, 2.0)
	else:
		Art.set_spr(s, "e_speier0")
		if sees and cd < 0.0: st = "aim"; t = 0.0

func _flutter(dt: float, pp: Vector2, _dist: float, sees: bool) -> void:
	z = -12.0 + sin(t * 5.0) * 4.0
	var g := pp if sees else home
	var v := (g - position).normalized() + Vector2(sin(t * 4.1 + home.x), cos(t * 3.3 + home.y)) * 1.1
	position += v * (q["spd"] as float) * 0.7 * dt

func _phase(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	z = -4.0 + sin(t * 2.0) * 2.0
	var near := G.form == "kerze" or dist < 40.0
	alpha = move_toward(alpha, 0.95 if near else 0.12, dt * 2.0)
	if sees:
		face = (pp - position).normalized()
		position += face * (q["spd"] as float) * (1.5 if alpha < 0.5 else 0.9) * dt

func _drift(dt: float, pp: Vector2, dist: float, sees: bool) -> void:
	z = sin(t * 2.4) * 2.0
	if fmod(t, 1.6) < 0.6:
		var v := (pp - position).normalized() if sees else (home - position).limit_length(1.0)
		var n := position + v * 42.0 * dt
		if G.W.ground(n) != 1: position = n

func _scurry(dt: float, pp: Vector2, _dist: float, sees: bool) -> void:
	if sees and fmod(t, 2.4) < 1.2: _go((pp - position).normalized() * 62.0, dt)
	else: _wander(dt, 50.0)

func _frame(_dt: float) -> void:
	if q.has("sheet"):
		var row := 2 if absf(face.x) > absf(face.y) else (1 if face.y < 0 else 0)
		var f := int(walkf * 2.2) % 4
		match st:
			"aim", "aim2": f = 4
			"leap", "run": f = 5
			"daze": f = 6
		s.region_rect = Rect2(f * 32, row * 32, 32, 32)
		s.flip_h = row == 2 and face.x < 0
	else:
		match type:
			"kraehe": Art.set_spr(s, "e_kraehe2" if st == "wait" else "e_kraehe%d" % (absi(int(t * 9.0)) % 2))
			"motte": Art.set_spr(s, "e_motte%d" % (int(t * 12.0) % 2))
			"mahr": Art.set_spr(s, "e_mahr%d" % (int(t * 3.0) % 2))
			"qualle": Art.set_spr(s, "e_qualle%d" % (int(t * 1.25) % 2))
			"ratte": Art.set_spr(s, "e_ratte%d" % (int(walkf * 3) % 2))
		s.flip_h = face.x < 0
	s.position.y = z
	s.modulate = Color(3, 3, 3, alpha) if blink > 0.0 else Color(1, 1, 1, alpha)

func hurt(n: int, from: Vector2, how: String) -> bool:
	if hp <= 0 or blink > 0.0: return false
	if type == "hand" and st == "wait": return false
	if type == "kraehe" and z < -25.0 and how in ["sword", "fist", "claw", "stomp"]: return false
	if type == "ritter" and st != "daze" and how in ["sword", "claw", "arrow"] and (from - position).normalized().dot(face) > 0.5 and st != "aim2":
		Snd.sfx("eis")
		G.W.bits(position + Vector2(0, -10), Color(0.9, 0.9, 0.8), 4, 60)
		kb = (position - from).normalized() * 40.0
		blink = 0.12
		return true
	if type == "mahr" and alpha < 0.4: return false
	hp -= n
	blink = 0.16
	kb = (position - from).normalized() * (150.0 if (q["spd"] as float) > 0 and type != "ritter" else 0.0)
	Snd.sfx("treffer")
	G.W.bits(position + Vector2(0, -8), Color(0.55, 0.12, 0.15) if type not in ["skelett", "qualle", "mahr"] else Color(0.8, 0.78, 0.65), 6, 80)
	if st in ["aim"] and type != "ritter": st = "wait"; cd = 0.5
	if hp <= 0: _die()
	return true

func _die() -> void:
	Snd.sfx("gegnertod")
	var w: World = G.W
	w.fx("fx_puff", position + Vector2(0, -8), 4)
	w.bits(position + Vector2(0, -8), Color(0.3, 0.3, 0.38), 14, 90)
	w.drop(position, d.get("drop", ""))
	w.enemies.erase(self)
	if d.has("die"): w.story.run(d["die"])
	queue_free()
