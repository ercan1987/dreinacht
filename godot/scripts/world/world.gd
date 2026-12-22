class_name World extends Node2D
## Lädt Karten, verwaltet Kollision, Kamera, Licht, Flut und Wetter.
const TS := 16
var map_id := ""
var map: GameMap
var tv: TerrainView
var ents: Node2D
var pl: Player
var cam := Camera2D.new()
var cam_pos := Vector2.ZERO
var room := Rect2()
var shake := 0.0
var things: Array[Node2D] = []       ## Props, Figuren, Gegner
var enemies: Array[Enemy] = []
var props: Array[Prop] = []
var npcs: Array[Npc] = []
var hashd := {}                      ## feste Hindernisse
var dyn: Array[Prop] = []            ## bewegliche Hindernisse
var lights: Array[Dictionary] = []
var light_mat: ShaderMaterial
var weather: Weather
var tide_now := 0
var last_hour := -1
var last_day := 0
var flash := 0.0
var toll := 0.0
var boss: Boss
var busy_warp := false
var story: Story
var hidden_seen := false

func _ready() -> void:
	G.W = self
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()

func view() -> Vector2:
	return get_viewport().get_visible_rect().size

func frozen() -> bool:
	return G.frozen > 0

# ------------------------------------------------------------------ Karte laden
func load_map(id: String, at: Vector2, dir := Vector2.DOWN) -> void:
	if map: map.queue_free()
	if tv: tv.queue_free()
	if ents: ents.queue_free()
	things.clear(); enemies.clear(); props.clear(); npcs.clear(); dyn.clear(); lights.clear(); hashd.clear()
	boss = null
	map_id = id
	map = (load("res://scenes/maps/%s.tscn" % id) as PackedScene).instantiate()
	add_child(map)
	map.visible = false
	tv = TerrainView.new()
	add_child(tv)
	tv.build(map)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	pl = Player.new()
	pl.position = at
	pl.face = dir
	pl.safe = at
	var i := 0
	for n in map.get_node("Dinge").get_children():
		if n is Thing: _spawn(n as Thing, i)
		i += 1
	ents.add_child(pl)
	pl.setup()
	tide_now = tide_level()
	tv.set_tide(tide_now, false)
	room = _room_at(at)
	cam_pos = _cam_target()
	cam.position = cam_pos.round()
	_music()
	last_hour = int(G.hour())
	last_day = G.day()

func _spawn(t: Thing, i: int) -> void:
	var d: Dictionary = t.data
	if d.has("if") and not G.cond(d["if"]): return
	match t.kind:
		"npc":
			var n := Npc.new()
			n.id = t.obj
			n.d = d
			n.position = t.position
			ents.add_child(n)
			n.setup()
			npcs.append(n)
			things.append(n)
		"enemy":
			if d.get("night", false) and not G.night(): return
			spawn_enemy(t.obj, t.position, d)
		"boss":
			if G.bell(t.obj) and t.obj != "mutter": return
			boss = Boss.new()
			boss.type = t.obj
			boss.position = t.position
			ents.add_child(boss)
			boss.setup()
		_:
			var p := Prop.new()
			p.kind = t.kind
			p.obj = t.obj
			p.d = d
			p.uid = "%s#%d" % [map_id, i] if not d.has("id") else str(d["id"])
			p.position = t.position
			ents.add_child(p)
			p.setup()
			if p.dead: p.queue_free(); return
			props.append(p)
			things.append(p)

func spawn_enemy(type: String, at: Vector2, d := {}) -> Enemy:
	var e := Enemy.new()
	e.type = type
	e.d = d
	e.position = at
	ents.add_child(e)
	e.setup()
	enemies.append(e)
	return e

func fx(n: String, at: Vector2, frames: int, spd := 14.0, z := 5) -> void:
	var f := Fx.new()
	f.n = n
	f.frames = frames
	f.spd = spd
	f.position = at
	f.z_index = z
	ents.add_child(f)

func bits(at: Vector2, col: Color, n := 8, v := 70.0) -> void:
	var b := Bits.new()
	b.position = at
	b.init(col, n, v)
	ents.add_child(b)

func shot(type: String, at: Vector2, vel: Vector2, dmg: int, mine: bool) -> Shot:
	var s := Shot.new()
	s.type = type
	s.position = at
	s.vel = vel
	s.dmg = dmg
	s.mine = mine
	ents.add_child(s)
	return s

func drop(at: Vector2, what := "") -> void:
	var k := what
	if k == "":
		var r := randf()
		if G.hp <= 2 and r < 0.45: k = "heart"
		elif r < 0.22: k = "coin"
		elif r < 0.30: k = "coin5"
		elif r < 0.45: k = "heart"
		elif r < 0.55 and G.has("bow"): k = "arrow"
		elif r < 0.64 and G.has("bomb"): k = "bomb"
		else: return
	var p := Pickup.new()
	p.k = k
	p.position = at
	ents.add_child(p)

# ------------------------------------------------------------------ Kollision
func add_solid(r: Rect2, o: Node) -> void:
	var a := Vector2i((r.position / 32.0).floor())
	var b := Vector2i((r.end / 32.0).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k := Vector2i(x, y)
			if not hashd.has(k): hashd[k] = []
			(hashd[k] as Array).append([r, o])

func remove_solid(o: Node) -> void:
	for k: Vector2i in hashd:
		var l: Array = hashd[k]
		for i in range(l.size() - 1, -1, -1):
			if l[i][1] == o: l.remove_at(i)

## 0 Boden, 1 Mauer, 2 Abgrund, 3 Wasser
func ground(p: Vector2) -> int:
	var x := floori(p.x / TS)
	var y := floori(p.y / TS)
	if x < 0 or y < 0 or x >= tv.w or y >= tv.h: return 1
	var c := tv.cell[y * tv.w + x]
	if c >= 16: return 1
	var f := tv.fl[y * tv.w + x]
	if f > 0 and f <= tide_now: return 3
	if c == TerrainView.T.WATER: return 3
	if c == TerrainView.T.VOID: return 2
	return 0

func hits_solid(r: Rect2, ignore: Node = null) -> bool:
	var a := Vector2i((r.position / 32.0).floor())
	var b := Vector2i((r.end / 32.0).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k := Vector2i(x, y)
			if hashd.has(k):
				for e: Array in hashd[k]:
					if e[1] != ignore and (e[0] as Rect2).intersects(r): return true
	for q in dyn:
		if q != ignore and is_instance_valid(q) and q.srect.intersects(r): return true
	if ignore is Player:      # Menschen sind fest, aber niemand klemmt fest, wenn sie in einen hineinlaufen
		var me := box((ignore as Player).position)
		for q in npcs:
			if is_instance_valid(q) and q.here and not q.ghost:
				var nr := Rect2(q.position.x - 5, q.position.y - 6, 10, 6)
				if nr.intersects(r) and not nr.intersects(me): return true
	return false

func blocked(r: Rect2, walk_only: bool, ignore: Node = null, swim := false) -> bool:
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var g := ground(c - Vector2(0.01, 0.01) if c == r.end else c)
		if g == 1: return true
		if walk_only and g != 0 and not (swim and g == 3): return true
	return hits_solid(r, ignore)

func box(p: Vector2, w := 10.0, h := 7.0) -> Rect2:
	return Rect2(p.x - w / 2, p.y - h, w, h)

## Bewegt eine Figur mit Eckengleiten. Gibt zurück, ob sie anstieß.
func move(n: Node2D, v: Vector2, w := 10.0, h := 7.0, walk_only := true, swim := false, slide := false) -> bool:
	var hit := false
	var steps := maxi(1, ceili(v.length() / 3.0))
	var s := v / steps
	for i in steps:
		if s.x != 0.0:
			var q := n.position + Vector2(s.x, 0)
			if not blocked(box(q, w, h), walk_only, n, swim): n.position = q
			else:
				hit = true
				if slide and absf(s.y) < 0.2: _nudge(n, Vector2(s.x, 0), Vector2(0, 1), w, h, walk_only, swim)
		if s.y != 0.0:
			var q := n.position + Vector2(0, s.y)
			if not blocked(box(q, w, h), walk_only, n, swim): n.position = q
			else:
				hit = true
				if slide and absf(s.x) < 0.2: _nudge(n, Vector2(0, s.y), Vector2(1, 0), w, h, walk_only, swim)
	return hit

func _nudge(n: Node2D, s: Vector2, side: Vector2, w: float, h: float, wo: bool, sw: bool) -> void:
	var blk := false
	for q in dyn:
		if is_instance_valid(q) and q.srect.intersects(box(n.position + s * 2.0, w, h)): blk = true
	for k: float in ([2.0] if blk else [3.0, 6.0]):
		for q: float in [1.0, -1.0]:
			if not blocked(box(n.position + s + side * k * q, w, h), wo, n, sw):
				if not blocked(box(n.position + side * q * 0.9, w, h), wo, n, sw):
					n.position += side * q * 0.9
				return

# ------------------------------------------------------------------ Treffer
## Schaden an allem im Umkreis. how: sword, arrow, bomb, stomp, fist, claw
func strike(at: Vector2, rad: float, dmg: int, how: String, from: Vector2) -> bool:
	var any := false
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0 and (e.position + Vector2(0, -8)).distance_to(at) < rad + e.rad:
			if e.hurt(dmg, from, how): any = true
	if boss and is_instance_valid(boss) and boss.try_hit(at, rad, dmg, how, from): any = true
	for q in props.duplicate():
		if is_instance_valid(q) and not q.dead and q.center().distance_to(at) < rad + q.hit_rad():
			if q.hit(how, dmg, from): any = true
	return any

func explode(at: Vector2) -> void:
	Snd.sfx("explosion")
	for f in 4: pass
	fx("fx_boom", at + Vector2(0, 16), 4, 12.0, 20)
	shake = 6.0
	lights.append({"n": null, "p": at, "r": 110.0, "c": Color(1.0, 0.6, 0.25), "i": 1.4, "die": 0.4})
	strike(at, 26.0, 4, "bomb", at)
	if pl.position.distance_to(at) < 26.0: pl.hurt(2, at)

func group_on(g: String) -> bool:
	var any := false
	for q in props:
		if is_instance_valid(q) and q.d.get("grp", "") == g and q.kind in ["plate", "eye", "brazier"]:
			any = true
			if not q.on: return false
	return any

func group_clear(g: String) -> bool:
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0 and e.d.get("grp", "") == g: return false
	return true

func check(s: String) -> bool:
	if s.begins_with("clear:"): return group_clear(s.substr(6))
	if s.begins_with("on:"): return group_on(s.substr(3))
	return G.cond(s)

# ------------------------------------------------------------------ Umgebung
func tide_level() -> int:
	if map.dungeon == "kapelle": return 0 if G.cf("kap_low") else 1
	if map.place == "dungeon" or map.place == "indoor": return 0
	return G.tide()

func refresh_tide(anim := true) -> void:
	var n := tide_level()
	if n != tide_now:
		tide_now = n
		tv.set_tide(n, anim)

func _music() -> void:
	var m := map.music
	if m == "stadt": m = "stadt%d" % (G.day() + 1)
	if G.t() >= G.DAY * 2 + 720 and map.place == "outdoor": m = "letztenacht"
	if boss and is_instance_valid(boss) and boss.awake: m = "finale" if boss.type == "mutter" else "boss"
	Snd.music(m)
	var a := map.ambient
	if a == "auto": a = "l_regen" if G.day() == 1 else "l_wind"
	Snd.ambient(a)

func _room_at(p: Vector2) -> Rect2:
	for r in map.rooms:
		var q := Rect2(r.position * TS, r.size * TS)
		if q.has_point(p): return q
	if map.rooms.is_empty(): return Rect2(Vector2.ZERO, map.size * TS)
	return room if room.size.x > 0 else Rect2(Vector2.ZERO, map.size * TS)

func _cam_target() -> Vector2:
	var v := view()
	var foc := pl.position + Vector2(0, -10)
	if boss and is_instance_valid(boss) and boss.awake: foc = foc.lerp(boss.home + Vector2(0, -70), 0.36) if boss.type == "mutter" else foc.lerp(boss.center(), 0.3)
	var t := foc - v / 2
	for a in 2:
		if room.size[a] <= v[a]: t[a] = room.position[a] - (v[a] - room.size[a]) / 2
		else: t[a] = clampf(t[a], room.position[a], room.end[a] - v[a])
	return t

func ambient_light() -> Color:
	if map.place != "outdoor": return map.base_light
	var h := G.hour()
	var keys := [[0.0, Color(0.18, 0.21, 0.36)], [5.0, Color(0.20, 0.22, 0.37)], [6.5, Color(0.42, 0.37, 0.44)], [9.0, Color(0.56, 0.59, 0.66)], [15.0, Color(0.55, 0.57, 0.62)], [17.5, Color(0.50, 0.36, 0.34)], [19.5, Color(0.22, 0.21, 0.33)], [24.0, Color(0.18, 0.21, 0.36)]]
	var c := Color.WHITE
	for i in keys.size() - 1:
		if h >= keys[i][0] and h <= keys[i + 1][0]:
			c = (keys[i][1] as Color).lerp(keys[i + 1][1], (h - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
	if G.day() == 1: c = c * Color(0.84, 0.9, 1.0)
	if G.day() == 2: c = c * Color(1.02, 0.78, 0.74)
	return c * Color(map.base_light.r * 2.0, map.base_light.g * 2.0, map.base_light.b * 2.0)

func add_light(n: Node2D, r: float, col: Color, i := 1.0, off := Vector2.ZERO) -> Dictionary:
	var l := {"n": n, "o": off, "r": r, "c": col, "i": i, "s": randf() * 9.0}
	lights.append(l)
	return l

func _process(delta: float) -> void:
	if map == null: return
	var d := minf(delta, 0.05)
	if not frozen() and not busy_warp:
		_time(d)
		var nr := _room_at(pl.position)
		if nr != room:
			room = nr
	var tgt := _cam_target()
	cam_pos = cam_pos.lerp(tgt, 1.0 - pow(0.0005, d))
	if cam_pos.distance_to(tgt) < 0.6: cam_pos = tgt
	shake = maxf(0.0, shake - d * 9.0)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * minf(shake, 5.0)
	cam.position = (cam_pos + sh).round()
	_update_light(d)

func _time(d: float) -> void:
	if map_id == "schlund" or (boss and is_instance_valid(boss) and boss.awake): return
	G.c["t"] = G.t() + d * G.RATE * (0.34 if G.c["slow"] else 1.0) * G.fast
	var hh := int(G.hour())
	if hh != last_hour:
		last_hour = hh
		if hh == 6 or hh == 18:
			_music()
			get_tree().call_group("hud", "card")
		if (G.day() == 2 and G.night()) or hh == 6 or hh == 18 or hh == 0:
			Snd.sfx("turmglocke", 0.0 if map.place == "outdoor" else -10.0, 0.01)
			if G.day() == 2 and G.night():
				shake = 4.0
				Snd.sfx("grollen", -4.0)
	if G.day() != last_day:
		last_day = G.day()
		_music()
	var tl := tide_level()
	if tl != tide_now:
		tide_now = tl
		tv.set_tide(tl, true)
		shake = 5.0
		Snd.sfx("flut")
		get_tree().call_group("hud", "toast", "Die schwarze Flut steigt.")
	if G.t() >= G.END: story.doom()

func _update_light(d: float) -> void:
	if light_mat == null: return
	flash = maxf(0.0, flash - d * 2.2)
	var v := view()
	var cp := cam.position
	var pts: Array[Vector4] = []
	var cols: Array[Vector4] = []
	var list: Array = []
	var tm := Time.get_ticks_msec() / 1000.0
	for i in range(lights.size() - 1, -1, -1):
		var l := lights[i]
		if l.has("die"):
			l["die"] -= d
			if l["die"] <= 0.0:
				lights.remove_at(i)
				continue
		var pos: Vector2
		if l.has("p"): pos = l["p"]
		else:
			if not is_instance_valid(l["n"]):
				lights.remove_at(i)
				continue
			var nn: Node2D = l["n"]
			if not nn.visible or l.get("off", false): continue
			pos = nn.position + (l["o"] as Vector2)
		pos -= cp
		var r: float = l["r"]
		if pos.x < -r or pos.y < -r or pos.x > v.x + r or pos.y > v.y + r: continue
		list.append([pos.distance_squared_to(v / 2), pos, r, l["c"], (l["i"] as float) * (1.0 + 0.07 * sin(tm * 9.0 + l.get("s", 0.0) * 5.0) + 0.04 * sin(tm * 23.0 + l.get("s", 0.0)))])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in 32:
		if i < list.size():
			var e: Array = list[i]
			pts.append(Vector4(e[1].x, e[1].y, e[2], e[4]))
			var c: Color = e[3]
			cols.append(Vector4(c.r, c.g, c.b, 1))
		else:
			pts.append(Vector4.ZERO)
			cols.append(Vector4.ZERO)
	var a := ambient_light()
	light_mat.set_shader_parameter("res", v)
	light_mat.set_shader_parameter("cam", cp)
	light_mat.set_shader_parameter("amb", Vector3(a.r, a.g, a.b))
	light_mat.set_shader_parameter("n", mini(32, list.size()))
	light_mat.set_shader_parameter("lp", pts)
	light_mat.set_shader_parameter("lc", cols)
	light_mat.set_shader_parameter("flash", flash)
	light_mat.set_shader_parameter("fog", map.fog + (0.18 if map.place == "outdoor" and G.night() else 0.0))
	light_mat.set_shader_parameter("fogc", Vector3(map.fog_color.r, map.fog_color.g, map.fog_color.b))
	light_mat.set_shader_parameter("under", 1.0 if map.dungeon == "kapelle" else 0.0)
	var rr := Vector4(-9999, -9999, 9999, 9999)
	if not map.rooms.is_empty(): rr = Vector4(room.position.x - cp.x, room.position.y - cp.y, room.end.x - cp.x, room.end.y - cp.y)
	light_mat.set_shader_parameter("room", rr)

# ------------------------------------------------------------------ Kartenwechsel
func warp(id: String, at: Vector2, dir := Vector2.DOWN, snd := "tuer") -> void:
	if busy_warp: return
	busy_warp = true
	G.frozen += 1
	if snd != "": Snd.sfx(snd)
	await G.M.fade(1.0, 0.22)
	load_map(id, at, dir)
	G.save()
	await get_tree().process_frame
	G.frozen -= 1
	busy_warp = false
	get_tree().call_group("hud", "place", map.title)
	await G.M.fade(0.0, 0.28)
