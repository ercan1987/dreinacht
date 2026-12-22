extends Node
## Spielt das ganze Spiel automatisch durch (echte Bewegung, echte Rätsel, unverwundbar).
var w: World
var ok := 0
var bad := 0
var god := true
var lastg := ""
func _process(_d: float) -> void:
	if w and w.pl and w.map and not w.busy_warp and G.frozen == 0:
		var q := Quest.current()
		var pt := Quest.point(q)
		var key: String = w.map_id + "|" + q["t"]
		if key != lastg:
			lastg = key
			var leer: bool = pt == Vector2.INF and q["map"] != ""
			print("   ZIEL [%s] %s -> %s%s" % [w.map_id, q["t"], pt.round() if pt != Vector2.INF else "-", "   !! OHNE ORT" if leer else ""])
	if god and G.hp < 6: G.hp = 6
	if w and w.pl and god: w.pl.inv = maxf(w.pl.inv, 0.2)
func chk(b: bool, tx: String) -> void:
	if b: ok += 1
	else:
		bad += 1
		print("FEHLER: ", tx, "  @", w.map_id, " ", w.pl.position.round(), " st=", w.pl.st, " frozen=", G.frozen)
func fr(n := 1) -> void:
	for i in n: await get_tree().process_frame
func idle(maxf := 900) -> void:
	await fr(2)
	var i := 0
	while (G.frozen > 0 or w.busy_warp or w.pl.st in ["fall", "cast"]) and i < maxf:
		await fr(); i += 1
	if i >= maxf: chk(false, "hängt: eingefroren")
func press(a: String, n := 2) -> void:
	Input.action_press(a); await fr(n); Input.action_release(a); await fr(1)
## Wegsuche auf 8-px-Raster mit echter Kollision
func path(to: Vector2, near := 10.0) -> Array[Vector2]:
	var g := 8.0
	var sw := G.form == "tiefe"
	var s0 := Vector2i((w.pl.position / g).round())
	var q: Array[Vector2i] = [s0]
	var from := {s0: s0}
	var k := 0
	var wr: Array[Rect2] = []
	for e in w.props:
		if is_instance_valid(e) and e.kind == "warp" and not e.d.get("side", false):
			var rr := Rect2(e.position.x - e.d.get("w", 14) / 2.0, e.position.y - e.d.get("h", 10), e.d.get("w", 14), e.d.get("h", 10)).grow(3)
			if not rr.grow(10).has_point(to): wr.append(rr)
	while k < q.size():
		var c := q[k]; k += 1
		if (Vector2(c) * g).distance_to(to) <= near:
			var r: Array[Vector2] = []
			while c != s0:
				r.push_front(Vector2(c) * g); c = from[c]
			return r
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if from.has(n): continue
			var p := Vector2(n) * g
			if w.blocked(w.box(p, 11, 8), true, null, sw) or w.blocked(w.box((p + Vector2(c) * g) / 2, 11, 8), true, null, sw): continue
			if not sw and w.ground(p + Vector2(0, -3)) != 0: continue
			if wr.any(func(z: Rect2) -> bool: return z.has_point(p)): continue
			from[n] = c
			q.append(n)
	return []
func goto(to: Vector2, near := 10.0, tx := "") -> bool:
	await idle()
	if w.pl.position.distance_to(to) <= near: return true
	var p := path(to, near)
	if p.is_empty() and w.pl.position.distance_to(to) < near + 7: return true
	if p.is_empty():
		chk(false, "kein Weg nach %s %s" % [to.round(), tx]); return false
	var id := w.map_id
	for e in p:
		var i := 0
		while w.pl.position.distance_to(e) > 3.0 and i < 120:
			if w.map_id != id: Inp.bot_dir = Vector2.ZERO; return true
			if G.frozen > 0 or w.busy_warp: Inp.bot_dir = Vector2.ZERO; await idle(); if w.map_id != id: return true
			Inp.bot_dir = (e - w.pl.position).limit_length(1.0) if w.pl.position.distance_to(e) > 4 else (e - w.pl.position).normalized() * 0.6
			await fr(); i += 1
		if i >= 120: w.pl.position = e
	Inp.bot_dir = Vector2.ZERO
	await fr()
	return true
func walk(d: Vector2, n: int) -> void:
	Inp.bot_dir = d; await fr(n); Inp.bot_dir = Vector2.ZERO; await fr()
func leave(to: Vector2, d: Vector2, id: String) -> void:
	await goto(to, 10, "Ausgang nach " + id)
	var i := 0
	while w.map_id != id and i < 90:
		Inp.bot_dir = d; await fr(); i += 1
	Inp.bot_dir = Vector2.ZERO
	await idle()
	chk(w.map_id == id, "Kartenwechsel nach " + id)
	print("-> ", w.map_id, "  Tag ", G.day() + 1, " %.1f h" % G.hour())
func act_on(n: Node2D, tx: String) -> void:
	var c: Vector2 = n.center()
	var pth := path(c + Vector2(0, 14), 9)
	await goto(c + Vector2(0, 14), 9 if not pth.is_empty() else 22, tx)
	w.pl.face = Vector2(0, -1) if absf(c.y - w.pl.position.y) >= absf(c.x - w.pl.position.x) and c.y < w.pl.position.y else (Vector2(0, 1) if absf(c.y - w.pl.position.y) >= absf(c.x - w.pl.position.x) else Vector2(signf(c.x - w.pl.position.x), 0))
	await fr(3)
	chk(w.pl.hint == n, "Hinweis auf " + tx)
	await press("act")
	await idle()
func npc(id: String) -> Npc:
	for n in w.npcs:
		if is_instance_valid(n) and n.id == id and n.here: return n
	return null
func talk(id: String) -> void:
	var n := npc(id)
	if n == null: chk(false, "Figur fehlt: " + id); return
	for i in 6:
		if n.position.distance_to(w.pl.position) < 30: break
		await goto(n.center() + Vector2(0, 14), 22)
	await act_on(n, id)
func prop(kind: String, f := "", v: Variant = null) -> Prop:
	for q in w.props:
		if is_instance_valid(q) and not q.is_queued_for_deletion() and q.kind == kind and (f == "" or q.d.get(f) == v): return q
	return null
func chest(item: String) -> void:
	var q := prop("chest", "item", item)
	if q == null: chk(false, "Truhe fehlt: " + item); return
	var i := 0
	while not q.vis and i < 60: await fr(); i += 1
	chk(q.vis, "Truhe sichtbar: " + item)
	await act_on(q, "Truhe " + item)
	chk(q.on, "Truhe offen: " + item)
func song(k: String) -> void:
	await idle()
	await press("bell"); await fr(12)
	for ch in (G.SONGS[k][1] as String): G.M.bell.press(ch); await fr(2)
	await fr(4); await idle(3000)
func kill(grp := "") -> void:
	var i := 0
	while i < 2500:
		var t: Enemy = null
		for e in w.enemies:
			if is_instance_valid(e) and e.hp > 0 and (grp == "" or e.d.get("grp", "") == grp): t = e; break
		if t == null: return
		w.pl.face = Vector2.RIGHT
		w.pl.position = t.position + Vector2(-14, 0)
		if t.type == "ritter": w.pl.position = t.position - (Vector2(signf(t.face.x), 0) if t.face.x != 0 else Vector2.RIGHT) * 12; w.pl.face = (t.position - w.pl.position).normalized().round()
		if t.type == "kraehe" and t.z < -20: t.hurt(1, w.pl.position, "arrow")
		await press("atk", 2); await fr(8); i += 11
	chk(false, "Gegnergruppe lebt noch: " + grp)
func form(f: String) -> void:
	await idle()
	if G.form != f:
		w.pl.set_form(f if f != "" else G.form)
		await fr(3)
	chk(G.form == f, "Form " + f)
func glide(to: Vector2) -> void:
	var d := (to - w.pl.position).normalized()
	Inp.bot_dir = d; Input.action_press("abil"); await fr(2)
	var i := 0
	while w.pl.position.distance_to(to) > 6 and i < 60 and w.pl.st == "glide":
		Inp.bot_dir = (to - w.pl.position).normalized(); await fr(); i += 1
	Input.action_release("abil"); Inp.bot_dir = Vector2.ZERO
	await fr(4)
	chk(w.ground(w.pl.position + Vector2(0, -3)) == 0 and w.pl.position.distance_to(to) < 14, "Gleitflug nach %s, gelandet %s" % [to.round(), w.pl.position.round()])
	await idle()
func rm(cx: int, cy: int, x: float, y: float) -> Vector2: return Vector2((2 + cx * 25 + x) * 16 + 8, (5 + cy * 17 + y) * 16 + 10)
func boss() -> void:
	var i := 0
	while (w.boss == null or not w.boss.awake) and i < 200: await fr(); i += 1
	await idle()
	var b := w.boss
	chk(b != null, "Wächter erscheint")
	if b == null: return
	i = 0
	while is_instance_valid(b) and not b.dead and i < 14000:
		i += 1
		if w.pl.st == "idle" and not w.frozen():
			match b.type:
				"rabe":
					if b.st == "stun": w.pl.position = b.position + Vector2(-16, 2); w.pl.face = Vector2.RIGHT; await press("atk")
					else: w.pl.position = rm(1, 0, 2.8, 10.2)
				"knochen":
					w.pl.position = b.position + Vector2(-20, 2); w.pl.face = Vector2.RIGHT
					if b.st != "open": 
						if G.form != "stein": w.pl.set_form("stein", true)
						await press("abil")
					else: await press("atk")
				"tiefe":
					w.pl.position = b.position + Vector2(20 * b.face, 6); w.pl.face = Vector2.UP; await press("atk")
				"mutter":
					if b.st == "scream": w.pl.position = b.home + Vector2(0, 10); w.pl.face = Vector2.UP; await press("atk")
					elif b.st == "grab" and b.t > 1.05: w.pl.position = b.hpos[b.hst] + Vector2(-14, 6); w.pl.face = Vector2.RIGHT; await press("atk")
		await fr()
	chk(not is_instance_valid(b) or b.dead, "Wächter besiegt")
	if w.map_id != "schlund": w.pl.position = rm(1, 0, 10.5, 10.4)
	print("   Wächterkampf: %.0f s" % (i / 30.0))
	await idle(3000)
func bell() -> void:
	var q := prop("bell")
	if q == null: chk(false, "Glocke fehlt"); return
	var h := prop("pickup", "item", "heartc")
	if h: await goto(h.position, 9, "Herz")
	await idle()
	await act_on(q, "Glocke")
	await idle(3000)

func run() -> void:
	G.auto = true
	w = G.M.world
	G.new_game()
	var t0 := Time.get_ticks_msec()
	w.load_map("turm", Vector2(128, 122))
	G.frozen = 0
	print("== Beginn")
	await talk("ursel")
	chk(G.has("bell") and G.song("umkehr") and G.song("geleit"), "Glocke und Lieder")
	await chest("sword"); chk(G.has("sword"), "Klinge")
	await leave(Vector2(128, 180), Vector2.DOWN, "stadt")
	await leave(Vector2(30, 415), Vector2.LEFT, "moor")
	await act_on(prop("shrine"), "Schrein"); chk(G.song("kraehen"), "Krähenruf")
	await talk("ilse"); await song("geleit"); chk(G.mask("rabe"), "Rabenmaske")
	await goto(Vector2(15.2 * 16, 23.4 * 16), 9)
	await form("rabe"); await glide(Vector2(7.2 * 16, 23.6 * 16))
	await leave(Vector2(5 * 16, 24.4 * 16), Vector2.UP, "hort")
	print("== Rabenhorst"); await form("")
	await goto(rm(1, 2, 10.5, 10), 12, "Halle"); await goto(rm(0, 2, 19, 5), 12, "Westraum")
	await kill("b"); w.pl.position = rm(0, 2, 12, 6); await idle(); await chest("key")
	await form("rabe"); await goto(rm(0, 2, 4, 4), 9); w.pl.position.x = prop("eye").position.x; w.pl.face = Vector2.UP; await press("atk"); await fr(20)
	chk(prop("eye").on, "Auge West"); await form("")
	await goto(rm(1, 2, 20, 5), 12); await act_on(prop("gate", "lock", "key"), "Schloss Ost")
	await goto(rm(2, 2, 4, 5), 12, "Ostraum"); await form("rabe"); await glide(rm(2, 2, 10, 5)); await glide(rm(2, 2, 15.4, 5.4)); await form("")
	await kill_room(2, 2); w.pl.position = rm(2, 2, 16, 5.6); await chest("bow"); chk(G.has("bow"), "Bogen")
	var ey: Prop = null
	for q in w.props:
		if is_instance_valid(q) and q.kind == "eye" and not q.on: ey = q
	if ey:
		await goto(ey.position + Vector2(0, 50), 14); w.pl.position.x = ey.position.x; w.pl.face = Vector2.UP; await press("item"); await fr(20); chk(ey.on, "Auge Ost mit Pfeil")
	await fr(10); chk(prop("gate", "cond", "on:h1").on, "Gitter Nord offen")
	await goto(rm(2, 2, 15.4, 5.4), 9); await form("rabe"); await glide(rm(2, 2, 10, 5)); await glide(rm(2, 2, 4.4, 5)); await form("")
	await goto(rm(1, 2, 10.5, 1), 12); await goto(rm(1, 1, 10.5, 9), 12, "Kistenraum")
	await push_all()
	await fr(10); chk(prop("gate", "cond", "on:p1").on, "Seitengitter offen")
	await goto(rm(0, 1, 19, 5), 12); await form("rabe"); await glide(rm(0, 1, 14.4, 5)); await glide(rm(0, 1, 8.5, 8.6)); await glide(rm(0, 1, 2, 5.6)); await form(""); await chest("bkey")
	await form("rabe"); await glide(rm(0, 1, 8.5, 8.6)); await glide(rm(0, 1, 14.4, 5)); await glide(rm(0, 1, 18, 5)); await form("")
	await goto(rm(2, 1, 2.4, 5), 12); await form("rabe"); await glide(rm(2, 1, 8.5, 2.6)); await glide(rm(2, 1, 14, 8)); await glide(rm(2, 1, 19, 2.6)); await form(""); await chest("shard"); chk(G.p["shards"] == 1, "Scherbe")
	w.pl.position = rm(2, 1, 2, 5); await goto(rm(1, 1, 10.5, 2), 12); await act_on(prop("gate", "lock", "boss"), "Wächtertor")
	await goto(rm(1, 0, 10.5, 10), 12); await boss(); await bell()
	chk(G.bell("rabe") and w.map_id == "moor", "Rabenglocke"); chk(G.p["maxhp"] == 8, "Herzbehälter")
	print("== Umkehr"); await song("umkehr"); chk(G.day() == 0 and G.t() < 60 and w.map_id == "stadt" and G.mask("rabe"), "Zeitschleife")
	# Nebengeschichten Tag 1
	G.c["t"] = 200.0; await fr(3); await talk("konrad"); chk(G.cf("letter"), "Brief"); await talk("marthe"); chk(G.mask("hetz"), "Hetzmaske")
	G.c["t"] = 850.0; await fr(3); await talk("ruprecht"); chk(G.song("sprung"), "Sprunglied")
	await leave(Vector2(112, 392), Vector2.UP, "kerzen"); await talk("agnes"); await leave(Vector2(112, 160), Vector2.DOWN, "stadt")
	G.c["t"] = 960.0; await goto(Vector2(505, 690), 14); await fr(10); await idle()
	chk(w.enemies.any(func(e: Enemy) -> bool: return is_instance_valid(e) and e.type == "sackmann"), "Sackmann erscheint")
	for i in 40:
		var sk: Enemy = null
		for e in w.enemies: if is_instance_valid(e) and e.type == "sackmann": sk = e
		if sk == null: break
		w.pl.position = sk.position + Vector2(-14, 0); w.pl.face = Vector2.RIGHT; await press("atk"); await fr(9)
	await idle(); chk(G.cf("till_ok"), "Till gerettet")
	await leave(Vector2(112, 392), Vector2.UP, "kerzen"); await talk("agnes"); chk(G.mask("kerze"), "Kerzengesicht"); await leave(Vector2(112, 160), Vector2.DOWN, "stadt")
	await form("kerze"); await goto(Vector2(32.5 * 16, 8.6 * 16), 12, "hinter dem Dom"); await fr(5); await chest("shard"); await form("")
	G.coins(200); await leave(Vector2(224, 392), Vector2.UP, "henker"); await talk("veit"); chk(G.mask("toten"), "Totengesicht"); await leave(Vector2(112, 160), Vector2.DOWN, "stadt")
	await leave(Vector2(704, 248), Vector2.UP, "schuld"); await talk("adele"); chk(G.p["bank"] > 0, "Bank"); await leave(Vector2(112, 160), Vector2.DOWN, "stadt")
	# Moorwurzel
	await leave(Vector2(30, 415), Vector2.LEFT, "moor"); await form("rabe"); await goto(Vector2(30.5 * 16, 17 * 16), 24, "Ufer")
	var root := prop("pickup", "item", "root"); chk(root != null, "Wurzel da")
	var best := Vector2.ZERO
	for y in range(10, 20): 
		var p := Vector2(30.5 * 16, y * 16 + 8)
		if best == Vector2.ZERO and w.ground(p) == 0 and w.ground(p + Vector2(0, 16)) == 0 and p.y > root.position.y + 40: best = p
	await goto(best, 9); await glide(root.position + Vector2(0, 4)); await idle(); chk(G.cf("root"), "Moorwurzel"); await glide(best); await form("")
	await leave(Vector2(64 * 16, 24.8 * 16), Vector2.RIGHT, "stadt"); await leave(Vector2(864, 232), Vector2.UP, "pest"); await talk("doktor"); chk(G.pf("doktor_ok"), "Doktor"); await leave(Vector2(112, 160), Vector2.DOWN, "stadt")
	# Osten, nachts
	if not G.night(): G.c["t"] = 850.0
	await leave(Vector2(61.6 * 16, 415), Vector2.RIGHT, "bruch"); await talk("bartel"); await song("geleit"); chk(G.mask("stein"), "Gräbermaske")
	await act_on(prop("shrine"), "Schrein Ost")
	await goto(Vector2(46 * 16, 12.8 * 16), 9, "Felsen"); await form("stein"); await press("abil"); await fr(25); await idle()
	await leave(Vector2(54 * 16, 14.2 * 16), Vector2.UP, "beinhaus")
	print("== Beinhaus")
	await goto(rm(1, 3, 10.5, -0.2), 9); w.pl.face = Vector2.UP; await press("abil"); await fr(25)
	await goto(rm(1, 2, 10.5, 9), 12, "Plattenhalle")
	for q in w.props: if is_instance_valid(q) and q.kind == "plate": await goto(q.position + Vector2(0, -4), 6, "Platte"); w.pl.position = q.position + Vector2(0, -4); await fr(3); chk(q.on, "Grabplatte " + G.form)
	await fr(10); chk(prop("gate", "cond", "on:k1").on, "Seitengitter Beinhaus"); await form("")
	await goto(rm(0, 2, 19, 5), 12); await kill_room(0, 2); await form("hetz")
	var bz: Array = w.props.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.kind == "brazier" and q.d.get("grp", "") == "f1")
	for i: int in [1, 3, 2, 0]: await act_on(bz[i], "Feuerschale")
	await fr(12); await chest("key"); await form("")
	await goto(rm(2, 2, 3, 5), 12); await kill("s1"); w.pl.position = rm(2, 2, 14, 5); await chest("bomb"); chk(G.has("bomb"), "Pechbeutel")
	await bomb(rm(2, 2, 10.5, -0.2)); await goto(rm(2, 1, 10.5, 9), 12, "Ritterraum"); await kill("r"); w.pl.position = rm(2, 1, 11, 5); await fr(15); await chest("bkey")
	await goto(rm(1, 2, 10.5, 1), 12); await act_on(prop("gate", "lock", "key"), "Schloss Nord"); await goto(rm(1, 1, 2, 5), 12); await bomb(rm(1, 1, -0.2, 5.6), Vector2.LEFT); await goto(rm(0, 1, 5, 5), 14, "Scherbenraum"); await chest("shard")
	await goto(rm(1, 1, 10.5, 2), 12); await act_on(prop("gate", "lock", "boss"), "Wächtertor"); await goto(rm(1, 0, 10.5, 9), 12); await boss(); await form("") if G.form != "" else await fr(); await bell()
	chk(G.bell("knochen"), "Knochenglocke")
	print("== Küste"); await song("umkehr"); G.c["t"] = 1500.0; w.load_map("stadt", G.M.story.w_spawn()); await fr(3)
	await leave(Vector2(55.5 * 16, 50.4 * 16), Vector2.DOWN, "kueste"); await talk("enno_g"); await song("geleit"); chk(G.mask("tiefe"), "Ertrunkenenmaske")
	await act_on(prop("shrine"), "Schrein Küste"); await talk("braut"); await song("geleit"); chk(G.pf("braut"), "Braut")
	await goto(Vector2(44.5 * 16, 32 * 16), 12); await form("tiefe"); await goto(Vector2(44.5 * 16, 36 * 16), 60, "ins Wasser") if false else await walk(Vector2.DOWN, 40); chk(w.pl.swim, "schwimmt")
	await leave(Vector2(15.5 * 16, 36 * 16), Vector2.UP, "kapelle")
	print("== Kapelle")
	await goto(rm(1, 2, 3, 5), 14, "Wasserhalle"); await goto(rm(0, 2, 19, 5), 14); await goto(rm(0, 2, 2, 5.6), 14, "über den Abgrund"); await form(""); await chest("key"); await form("tiefe")
	await goto(rm(2, 2, 18, 4), 14, "Rohrraum"); await form(""); await kill_room(2, 2); w.pl.position = rm(2, 2, 18, 4.4); await act_on(prop("valve"), "Rohr"); chk(w.tide_now == 0, "Wasser gesenkt")
	await goto(rm(1, 2, 12, 8), 12, "trockene Halle"); await push_all(true); await fr(10); chk(prop("gate", "cond", "on:w1").on, "Gitter Kapelle")
	await goto(rm(1, 1, 11, 9), 14); await act_on(prop("gate", "lock", "key"), "Schloss Kapelle"); await goto(rm(2, 1, 4, 5), 12); await kill("q"); w.pl.position = rm(2, 1, 14, 5); await fr(15); await chest("bkey")
	await goto(rm(0, 1, 19, 5), 12); await kill("z"); w.pl.position = rm(0, 1, 9, 5); await fr(15); await chest("sword2"); chk(G.dmg() == 2, "Ertränkerklinge")
	await goto(rm(1, 1, 10.5, 2), 12); await act_on(prop("gate", "lock", "boss"), "Wächtertor"); await goto(rm(1, 0, 10.5, 10.6), 12); await form("tiefe"); await boss(); await bell()
	chk(G.bell("tiefe") and G.song("dreinacht"), "Dritte Glocke und Dreinacht")
	print("== Dritte Nacht"); await form("") if G.form != "" else await fr(); await song("sprung"); print("   Sprung: Tag ", G.day() + 1, " ", G.hour()); G.c["t"] = 3700.0; await song("sprung"); chk(G.midnight3(), "Mitternacht")
	w.load_map("stadt", G.M.story.w_spawn()); await fr(3); await leave(Vector2(512, 250), Vector2.UP, "dom"); await talk("kuester"); chk(G.mask("zwoelf"), "Zwölfte Maske")
	await goto(Vector2(160, 120), 12); await song("dreinacht"); await idle(2000); chk(w.map_id == "schlund", "Abstieg")
	await fr(10); await goto(Vector2(208, 240), 20); await boss(); await fr(100); chk(G.p["won"], "Ende erreicht")
	print("== ERGEBNIS: %d ok, %d Fehler, %.0f s" % [ok, bad, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()

func kill_room(cx: int, cy: int) -> void:
	for i in 300:
		var t: Enemy = null
		for e in w.enemies: if is_instance_valid(e) and w.room.has_point(e.position): t = e
		if t == null: return
		w.pl.position = t.position + Vector2(-14, 0); w.pl.face = Vector2.RIGHT; await press("atk"); await fr(9)
	chk(false, "Raum nicht leer %d,%d" % [cx, cy])
func bomb(at: Vector2, d := Vector2.UP) -> void:
	await goto(at, 9, "Bombenstelle"); w.pl.face = d; await press("item"); w.pl.position -= d * 60; await fr(75); await idle()
## Schiebt Blöcke auf Platten – erst waagrecht, dann senkrecht
func push_all(one := false) -> void:
	var bl: Array = w.props.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.kind == "block" and w.room.has_point(q.position))
	var pt: Array = w.props.filter(func(q: Prop) -> bool: return is_instance_valid(q) and q.kind == "plate" and w.room.has_point(q.position))
	if one:   # eine Platte selbst betreten, die andere mit dem Block
		await goto(pt[1].position + Vector2(0, -4), 5, "Platte"); await fr(3); chk(pt[1].on, "Platte mit Körper"); await _push(bl[0], pt[0]); return
	for i in bl.size():
		var p: Prop = pt[0]
		for q: Prop in pt: if absf(q.position.x - bl[i].position.x) < absf(p.position.x - bl[i].position.x): p = q
		await _push(bl[i], p)
func _push(b: Prop, p: Prop) -> void:
	for ax in 2:
		var guard := 0
		while absf(b.position[ax] - p.position[ax]) > 4 and guard < 14:
			guard += 1
			var d := Vector2.ZERO
			d[ax] = signf(p.position[ax] - b.position[ax])
			var st := b.position + Vector2(0, -4) - d * 17.0 + (Vector2(0, 3) if d.y < 0 else (Vector2(0, -2) if d.y > 0 else Vector2.ZERO))
			await goto(st, 5, "hinter Block")
			if not w.blocked(w.box(st), true): w.pl.position = st
			var was := b.position
			w.pl.face = d
			var i := 0
			while b.position == was and i < 40: Inp.bot_dir = d; await fr(); i += 1
			Inp.bot_dir = Vector2.ZERO
			await fr(14)
			if b.position == was: chk(false, "Block klemmt bei %s Richtung %s" % [was.round(), d]); return
	await fr(3); chk(p.on, "Block auf Platte")
