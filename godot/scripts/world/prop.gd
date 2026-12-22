class_name Prop extends Node2D
## Alles Unbelebte: Deko, Truhen, Schalter, Türen, Kisten, Schreine, Übergänge.
var kind := "deco"
var obj := ""
var d := {}
var uid := ""
var dead := false
var on := false
var s: Sprite2D
var srect := Rect2()
var timer := 0.0
var lit: Dictionary = {}
var vis := true
var shiver := 0.0
var wait := 0.0
var LC := {"ember": Color(1.0, 0.62, 0.28), "green": Color(0.35, 0.85, 0.5), "blue": Color(0.4, 0.6, 1.0)}
const SMASH := ["pot", "bush", "tuft"]

func setup() -> void:
	match kind:
		"chest":
			on = G.pf(uid) or G.cf(uid)
			obj = ("bchest" if d.get("big", false) else "chest") + ("_open" if on else "")
			if d.has("show") and not on and not G.W.check(d["show"]):
				vis = false
		"brazier": 
			on = d.get("on", false)
			obj = "brazier" if on else "brazier_off"
		"eye": obj = "eye"
		"plate": obj = "plate"
		"gate":
			on = G.cf(uid)
			if on: 
				dead = d.get("side", false)
				obj = "door_open"
		"boulder":
			obj = "boulder"
			if G.cf(uid): dead = true
		"shrine": obj = "shrine"
		"valve": obj = "valve"
		"pickup":
			if G.cf(uid) or G.pf(uid): dead = true
		"warp", "trig": obj = d.get("spr", "")
		"bell":
			obj = "bell" if G.bell(d["bell"]) else "bell_dead"
	if dead: return
	if obj != "":
		s = Art.spr(obj)
		add_child(s)
		if d.get("flip", false): s.flip_h = true
		if d.has("tint"): s.modulate = Color(d["tint"])
	_solid()
	_light()
	if Art.meta.get(obj, {}).get("flat", false) or kind in ["plate"]: z_index = -5
	if d.get("over", false): z_index = 4
	if d.has("z"): z_index = d["z"]
	if d.get("hidden", false): vis = false
	visible = vis

func _solid() -> void:
	G.W.remove_solid(self)
	var m: Dictionary = Art.meta.get(obj, {})
	if kind == "gate":
		if on: return
		if d.get("side", false): srect = Rect2(position.x - 5, position.y - 34, 10, 34)
		else: srect = Rect2(position.x - 16, position.y - 30, 32, 30)
	elif m.has("solid") and not d.get("ghost", false):
		var bh: float = d.get("bh", m["solid"][1])
		srect = Rect2(position.x - m["solid"][0] / 2.0, position.y - bh, m["solid"][0], bh)
	else: return
	if not vis: return
	if kind == "block":
		if not G.W.dyn.has(self): G.W.dyn.append(self)
	else: G.W.add_solid(srect, self)

func _light() -> void:
	if not lit.is_empty(): lit["off"] = true
	var m: Dictionary = Art.meta.get(obj, {})
	if m.has("light"):
		var l: Array = m["light"]
		lit = G.W.add_light(self, l[0], LC[l[1]], l[2], Vector2(0, l[3] if l.size() > 3 else -6))
	elif obj.begins_with("house") or obj == "shop":
		if d.get("lit", true):
			G.W.add_light(self, 40, LC["ember"], 0.75, Vector2(-s.texture.get_width() * 0.32, -14))
			G.W.add_light(self, 40, LC["ember"], 0.75, Vector2(s.texture.get_width() * 0.32, -14))

func center() -> Vector2:
	if srect.size.x > 0: return srect.get_center()
	return position + Vector2(0, -6)
func hit_rad() -> float:
	return 6.0 if srect.size.x < 20 else 13.0

func swap(n: String) -> void:
	obj = n
	Art.set_spr(s, n)
	_solid()
	_light()

func flag() -> void:
	G.setc(uid)

func say(a: Array) -> void:
	G.W.story.lines("", a)

func _process(dt: float) -> void:
	var w: World = G.W
	if shiver > 0.0:
		shiver -= dt
		if s: s.position.x = sin(shiver * 60.0) * 1.5 if shiver > 0 else 0.0
	if w.frozen() or w.busy_warp: return
	if d.get("hidden", false):
		var see: bool = G.form == "kerze" and w.pl.position.distance_to(position) < 110.0
		if see != vis:
			vis = see
			visible = see
			_solid()
			if see and not on: Snd.sfx("geist", -10)
	match kind:
		"plate": _plate()
		"gate":
			if not on and d.has("cond"):
				wait -= dt
				if wait <= 0.0:
					wait = 0.15
					if w.check(d["cond"]): open_gate(true)
		"brazier":
			if on and d.has("time"):
				timer -= dt
				if timer <= 0.0 and not w.group_on(d["grp"]):
					on = false
					swap("brazier_off")
		"chest":
			if not vis and d.has("show"):
				wait -= dt
				if wait <= 0.0:
					wait = 0.2
					if w.check(d["show"]):
						vis = true
						visible = true
						_solid()
						w.fx("fx_puff", position + Vector2(0, -8), 4)
						Snd.jingle("j_raetsel", 1.4)
		"warp": _warp()
		"trig":
			var r := Rect2(position - Vector2(d.get("w", 32), d.get("h", 32)) / 2, Vector2(d.get("w", 32), d.get("h", 32)))
			if not on and r.has_point(w.pl.position) and G.cond(d.get("cond", "")):
				on = true
				w.story.run(d["run"])
		"timer":
			if not on and G.t() >= (d["t0"] as float) and G.t() <= (d["t1"] as float) and G.cond(d.get("cond", "")):
				on = true
				w.spawn_enemy(d["enemy"], position, {"die": d.get("die", "")})
				if d.has("run"): w.story.run(d["run"])
		"pickup":
			s.position.y = -2.0 if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5 else 0.0
			if w.pl.position.distance_to(position) < 13.0:
				dead = true
				if d.get("perm", false): G.setp(uid)
				else: G.setc(uid)
				w.story.give(d["item"])
				queue_free()
		"block":
			if srect.size.x > 0: srect.position = Vector2(position.x - 8, position.y - 14)
		"deco":
			if obj in ["bush", "bush2", "tuft", "tuft2", "reed"] and s:
				if w.pl.position.distance_to(position) < 9.0 and w.pl.moving and shiver <= 0.0: shiver = 0.2

func _plate() -> void:
	var w: World = G.W
	var heavy: bool = d.get("heavy", false)
	var r := Rect2(position.x - 9, position.y - 15, 18, 16)
	var dn := false
	if r.has_point(w.pl.position) and not w.pl.air() and not w.pl.swim and (not heavy or G.form == "stein"): dn = true
	for q in w.dyn:
		if is_instance_valid(q) and r.has_point(q.position + Vector2(0, -5)): dn = true
	if on and not d.get("hold", false): return
	if dn != on:
		on = dn
		Snd.sfx("schalter")
		s.texture = Art.get_tex("plate_on" if on else "plate")

func open_gate(jingle := false) -> void:
	if on: return
	on = true
	flag()
	Snd.sfx("tuer" if obj != "door_bars" else "schieben")
	if jingle: Snd.jingle("j_raetsel", 1.2)
	G.W.shake = 1.5
	if d.get("side", false):
		G.W.remove_solid(self)
		srect = Rect2()
		G.W.fx("fx_puff", position + Vector2(0, -14), 4)
		visible = false
	else: swap("door_open")
	srect = Rect2()

func _warp() -> void:
	var w: World = G.W
	var ww: float = d.get("w", 14)
	var hh: float = d.get("h", 10)
	var r := Rect2(position.x - ww / 2, position.y - hh, ww, hh)
	var inside := r.has_point(w.pl.position)
	if not inside:
		on = true         # erst scharf, wenn die Figur einmal draußen war
		return
	if not on or w.pl.air() or w.pl.st == "fall": return
	if d.has("need") and not G.cond(d["need"]) or not _open_now():
		on = false
		w.pl.position += Vector2(d.get("bx", 0), d.get("by", 10))
		w.story.lines("", [d.get("deny", "Verschlossen.")])
		return
	on = false
	w.warp(d["to"], Vector2(d["tx"], d["ty"]), Vector2(d.get("dx", 0), d.get("dy", 1)), d.get("snd", "tuer"))

func _open_now() -> bool:
	if not d.has("open"): return true
	var h := G.hour()
	var a: float = d["open"][0]
	var b: float = d["open"][1]
	return h >= a and h < b if a < b else (h >= a or h < b)

## Ansprechen mit der Aktionstaste
func can_act() -> bool:
	if not vis: return false
	match kind:
		"chest": return not on
		"gate": return not on and d.has("lock")
		"sign", "valve", "shrine", "bell", "look", "bett": return true
		"brazier": return not on
	return d.has("text")

func act() -> void:
	var w: World = G.W
	match kind:
		"chest":
			on = true
			var it: String = d["item"]
			if w.story.is_perm(it): G.setp(uid)
			G.setc(uid)
			Snd.sfx("truhe")
			swap(obj + "_open")
			w.bits(position + Vector2(0, -8), Color(0.95, 0.8, 0.4), 10, 60)
			w.story.give(it, w.map.dungeon)
		"gate":
			if d["lock"] == "boss":
				if G.cf(w.map.dungeon + "_bkey"):
					Snd.sfx("schloss")
					open_gate()
				else: say(["Ein Schädel hält das Tor zu. Seine Zähne haben die Form eines großen Schlüssels."])
			else:
				var n: int = G.c["keys"].get(w.map.dungeon, 0)
				if n > 0:
					G.c["keys"][w.map.dungeon] = n - 1
					Snd.sfx("schloss")
					open_gate()
				else:
					Snd.sfx("nein")
					say(["Verschlossen. Das Schloss ist klein und blank gerieben."])
		"brazier": light_up()
		"valve":
			Snd.sfx("schalter")
			Snd.sfx("flut")
			G.setc(d["flag"], not G.cf(d["flag"]))
			w.shake = 4.0
			w.refresh_tide()
		"bett": w.story.bett()
		"shrine": w.story.shrine(self)
		"bell": w.story.boss_bell(self)
		_: 
			if d.has("text"):
				var tx: Variant = d["text"]
				w.story.lines("", tx if tx is Array else [tx])

func light_up() -> void:
	if on: return
	on = true
	timer = d.get("time", 0.0)
	Snd.sfx("lunte")
	swap("brazier")

## Treffer. Gibt true zurück, wenn etwas geschah
func hit(how: String, _dmg: int, _from: Vector2) -> bool:
	var w: World = G.W
	if not vis or dead: return false
	match kind:
		"pot", "bush":
			dead = true
			w.remove_solid(self)
			Snd.sfx("topf" if kind == "pot" else "busch")
			w.bits(position + Vector2(0, -6), Color(0.55, 0.4, 0.3) if kind == "pot" else Color(0.3, 0.38, 0.25), 9, 70)
			w.drop(position, d.get("drop", ""))
			w.props.erase(self)
			queue_free()
			return true
		"boulder":
			var ok: bool = how == "bomb" or (how == "stomp" and not d.get("bomb", false))
			if not ok:
				if how in ["sword", "fist"]: Snd.sfx("eis", -8)
				return false
			dead = true
			flag()
			w.remove_solid(self)
			Snd.sfx("gegnertod")
			w.bits(position + Vector2(0, -10), Color(0.5, 0.48, 0.48), 18, 110)
			w.fx("fx_puff", position + Vector2(0, -8), 4)
			w.shake = 3.0
			w.props.erase(self)
			queue_free()
			return true
		"eye":
			if on: return false
			on = true
			swap("eye_shut")
			Snd.sfx("schalter")
			w.bits(position + Vector2(0, -10), Color(0.8, 0.2, 0.2), 6, 50)
			return true
		"brazier":
			if not on and how == "sword":
				light_up()
				return true
	return false

func push(dir: Vector2) -> bool:
	if kind != "block": return false
	var w: World = G.W
	var q := position + dir * 16.0
	var r := Rect2(q.x - 7, q.y - 13, 14, 12)
	for c: Vector2 in [r.position, r.end, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y)]:
		if w.ground(c) != 0: return false
	if w.hits_solid(r, self): return false
	Snd.sfx("schieben")
	var tw := create_tween()
	tw.tween_property(self, "position", q, 0.32)
	return true
