extends Node
## Testhilfe: godot -- --bot shots|play
var out := "/tmp/shots/"
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var a := OS.get_cmdline_user_args()
	var m := a[a.find("--bot") + 1]
	await get_tree().process_frame
	G.M.in_title = false
	G.M.ov.mode = ""
	call(m)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
func allin() -> void:
	for k: String in G.MASKS: G.p["masks"][k] = 1
	for k: String in ["sword", "bell", "bow", "bomb"]: G.p["items"][k] = 1
	for k: String in ["umkehr", "geleit", "sprung", "kraehen"]: G.p["songs"][k] = 1
	G.c["sel"] = "bow"; G.c["arrows"] = 20; G.c["bombs"] = 10; G.c["coins"] = 37
	G.p["maxhp"] = 10; G.hp = 9
	G.setp("moor1"); G.setp("bruch1"); G.setp("kueste1")
func shots() -> void:
	allin()
	var L := [["turm", 128, 120, 60, ""], ["stadt", 512, 300, 240, ""], ["stadt", 330, 276, 900, ""], ["stadt", 520, 640, 500, ""], ["stadt", 512, 560, 1700, ""], ["stadt", 512, 420, 3700, "kerze"], ["moor", 700, 260, 300, ""], ["moor", 300, 370, 1000, "rabe"], ["bruch", 290, 600, 900, ""], ["bruch", 850, 235, 300, "stein"], ["kueste", 700, 250, 1500, ""], ["kueste", 270, 580, 1600, "tiefe"], ["dom", 160, 200, 300, ""], ["kerzen", 112, 130, 300, ""], ["laden", 112, 130, 300, ""], ["hort", 616, 1050, 300, ""], ["hort", 616, 750, 300, "rabe"], ["beinhaus", 616, 750, 300, ""], ["kapelle", 616, 750, 300, "tiefe"]]
	var i := 0
	for e: Array in L:
		G.c["t"] = float(e[3])
		G.form = e[4]
		G.M.world.load_map(e[0], Vector2(e[1], e[2]))
		await wait(0.5)
		await snap("%02d_%s" % [i, e[0]])
		i += 1
	get_tree().quit()
func maps() -> void:
	load("res://scripts/test/make_maps.gd").run()
	get_tree().quit()
func ui() -> void:
	var M := G.M
	M.to_title()
	await wait(0.6); await snap("u0_title")
	M.in_title = false; M.ov.mode = ""; G.frozen = 0
	allin()
	G.c["t"] = 700.0
	M.world.load_map("stadt", Vector2(400, 372))
	await wait(0.3)
	M.hud.card(); await wait(0.8); await snap("u1_karte")
	M.hud.card_t = 0
	G.c["t"] = 400.0
	M.story.talk("marthe", M.world.npcs[0]); await wait(1.6); await snap("u2_dialog")
	M.dlg.done.emit(0); await wait(0.1)
	while M.dlg.on: M.dlg.done.emit(0); await wait(0.05)
	M.story.talk("adele", M.world.npcs[0]); await wait(2.4); await snap("u3_auswahl")
	M.dlg.done.emit(2); await wait(0.1)
	M.story.give("mask_rabe"); await wait(2.6); await snap("u4_gift")
	M.dlg.done.emit(0); await wait(0.1)
	M.open_bell(); await wait(0.3)
	for c in "ldrd": M.bell.press(c)
	await wait(0.2); await snap("u5_glocke")
	M.bell.on = false; M.bell.queue_redraw(); M.bell.closed.emit(""); await wait(0.1)
	for i in 4:
		M.menu.open(); M.menu.tab = i; await wait(0.2); await snap("u6_menu%d" % i); await M.menu.close()
	Inp.touch = true; await wait(0.2); await snap("u7_touch"); Inp.touch = false
	M.ov.mode = "vision"; M.ov.who = "ilse"; M.ov.t = 0; M.ov.line = "Sie läuft wieder. Barfuß, über alle Dächer."; await wait(1.6); await snap("u8_vision")
	M.ov.mode = "ende"; M.ov.t = 30; M.ov.level = 1; M.ov.line = "Der Morgen des *vierten Tages* riecht nach Brot."; await wait(0.2); await snap("u9_ende")
	M.ov.mode = "rewind"; M.ov.t = 0; await wait(1.0); await snap("ua_rewind"); M.ov.mode = ""
	var i := 0
	for e: Array in [["hort", 616, 230, "rabe"], ["beinhaus", 616, 230, "stein"], ["kapelle", 616, 240, "tiefe"], ["schlund", 208, 250, "zwoelf"]]:
		G.form = e[3]
		M.world.load_map(e[0], Vector2(e[1], e[2]))
		await wait(3.2)
		G.hp = 10; M.world.pl.inv = 9
		if M.world.boss: 
			await wait(1.5); await snap("ub_boss%d" % i)
			G.hp = 10; await wait(1.4); await snap("uc_boss%d" % i)
		else: await snap("ub_boss%d_x" % i)
		M.world.boss.awake = false
		G.hp = 10
		i += 1
	get_tree().quit()
func play() -> void:
	var b: Node = load("res://scripts/test/bot_play.gd").new()
	add_child(b)
	b.run()
func maps_full() -> void:
	allin()
	G.M.hud.modulate.a = 0
	for id: String in ["stadt", "moor", "bruch", "kueste", "hort", "beinhaus", "kapelle", "schlund"]:
		G.c["t"] = 300.0
		var w: World = G.M.world
		w.load_map(id, Vector2(20, 20))
		get_window().content_scale_size = w.map.size * 16
		get_window().size = w.map.size * 16
		w.map.rooms.clear(); w.room = Rect2(Vector2.ZERO, w.map.size * 16)
		w.map.base_light = Color(0.85, 0.85, 0.9); w.map.fog = 0.0
		G.frozen = 1
		await wait(0.4)
		await snap("full_" + id)
	get_tree().quit()
func misc() -> void:
	var M := G.M
	var w: World = M.world
	allin(); G.auto = true
	w.load_map("moor", Vector2(700, 400)); await wait(0.3)
	G.hp = 1; G.p["bank"] = 77
	w.pl.hurt(1, Vector2(600, 400)); await wait(1.5)
	print("tod: hp=", G.hp, " map=", w.map_id, " frozen=", G.frozen, " st=", w.pl.st, " t=", G.t())
	G.c["t"] = 4319.0; await wait(3.0)
	print("untergang: tag=", G.day(), " t=", G.t(), " map=", w.map_id, " frozen=", G.frozen, " coins=", G.c["coins"], " bank=", G.p["bank"])
	M.story.play_song("zaeh"); await wait(0.3); print("zaeh=", G.c["slow"], " frozen=", G.frozen)
	M.story.play_song("kraehen"); await wait(0.5); print("kein schrein: ", w.map_id)
	G.p["shrines"]["moor"] = [856.0, 380.0, "Moor"]; M.story.play_song("kraehen"); await wait(1.5); print("krähe: ", w.map_id, " ", w.pl.position, " frozen=", G.frozen)
	G.auto = false; G.save(); G.new_game(); var d := G.load_save(); print("laden: ", d.get("map"), " masken=", (G.p["masks"] as Dictionary).size(), " bank=", G.p["bank"])
	for t: float in [1441.0, 2881.0, 3601.0]:
		G.c["t"] = t; w.load_map("stadt", Vector2(512, 600)); await wait(0.2); print("flut ", w.tide_now, " boden=", w.ground(w.pl.position), " strand=", w.pl.position); await wait(1.6); print("   danach ", w.pl.position, " hp=", G.hp, " st=", w.pl.st)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE))
	get_tree().quit()
func action() -> void:
	allin(); G.p["maxhp"] = 8; G.hp = 7
	var w: World = G.M.world
	G.c["t"] = 420.0; w.load_map("moor", Vector2(760, 395)); await wait(0.4)
	var e := w.spawn_enemy("ghul", w.pl.position + Vector2(24, 2)); w.spawn_enemy("kraehe", w.pl.position + Vector2(-60, -30)); w.pl.face = Vector2.RIGHT; await wait(0.2)
	Inp.tap("atk"); await wait(0.1); await snap("a0"); await wait(0.5); await snap("a1")
	w.load_map("moor", Vector2(243, 374)); G.form = "rabe"; w.pl.look(); await wait(0.3); Inp.bot_dir = Vector2.LEFT; Input.action_press("abil"); await wait(0.45); await snap("a2"); Input.action_release("abil"); Inp.bot_dir = Vector2.ZERO; await wait(1.0)
	G.form = ""; w.load_map("beinhaus", Vector2(960, 700)); await wait(0.3); w.pl._ability() ; await wait(0.8); G.form = "stein"; w.pl.look(); w.pl._ability(); await wait(0.36); await snap("a3")
	G.form = "tiefe"; w.load_map("kapelle", Vector2(560, 760)); await wait(0.4); Inp.bot_dir = Vector2.RIGHT; await wait(0.7); await snap("a4"); Inp.bot_dir = Vector2.ZERO
	G.form = ""; G.c["t"] = 3700.0; w.load_map("stadt", Vector2(520, 470)); await wait(0.6); w.explode(Vector2(560, 470)); await wait(0.1); await snap("a5")
	G.form = "toten"; G.c["t"] = 900.0; w.load_map("bruch", Vector2(296, 560)); await wait(0.6); await snap("a6")
	G.form = "zwoelf"; w.load_map("schlund", Vector2(208, 250)); await wait(5.5); G.hp = 7; await snap("a7")
	get_tree().quit()
func slash() -> void:
	allin()
	var w: World = G.M.world
	G.c["t"] = 420.0; w.load_map("stadt", Vector2(450, 300)); await wait(0.4)
	var i := 0
	for f: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		w.pl.face = f; w.pl.st = "idle"; w.pl._start_atk(); G.frozen = 1; w.pl.t = 0.09; w.pl.slash.texture = Art.get_tex("fx_slash1"); await wait(0.15); await snap("s%d" % i); G.frozen = 0; await wait(0.5); i += 1
	w.load_map("schlund", Vector2(208, 250)); await wait(4.5); await snap("s8"); 
	get_tree().quit()
func guide() -> void:
	var M := G.M
	var w: World = M.world
	M._start(1 if G.has_save() else 0)
	while M.ov.mode != "": M.skip = true; await wait(0.1)
	await wait(2.6); await snap("g0_dialog")
	while not G.pf("start"):
		if M.dlg.on: M.dlg.done.emit(0)
		await wait(0.05)
	await wait(1.0); M.hud.card_t = 0; await wait(1.0); await snap("g1")
	G.p["items"]["sword"] = 1; w.load_map("turm", Vector2(128, 150)); await wait(1.5); await snap("g2")
	w.load_map("stadt", Vector2(336, 247)); await wait(2.0); await snap("g3")
	w.load_map("stadt", Vector2(60, 400)); await wait(1.5); await snap("g4")
	w.load_map("moor", Vector2(960, 395)); await wait(1.5); await snap("g5")
	w.load_map("moor", Vector2(676, 262)); await wait(1.5); await snap("g6")
	M.open_bell(); await wait(0.3); M.bell.press("l"); await wait(0.3); await snap("g7"); M.bell.on = false; M.bell.queue_redraw(); M.bell.closed.emit(""); await wait(0.2)
	for t in [2, 1]: M.menu.open(); M.menu.tab = t; await wait(0.3); await snap("g8_%d" % t); await M.menu.close()
	w.load_map("stadt", Vector2(512, 500)); await wait(0.5); M.menu.open(); M.menu.tab = 2; await wait(0.3); await snap("g9"); await M.menu.close()
	M.story.hinweis(); await wait(2.6); await snap("ga"); M.dlg.done.emit(0); await wait(0.2); M.dlg.done.emit(0); await wait(0.3)
	G.p["masks"]["rabe"] = 1; w.load_map("hort", Vector2(616, 1040)); await wait(1.6); await snap("gb")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE))
	get_tree().quit()
## Läuft stur dem Irrlicht nach – prüft, ob die Führung wirklich ans Ziel bringt
func follow() -> void:
	var w: World = G.M.world
	G.auto = true
	G.new_game()
	for k: String in ["sword", "bell"]: G.p["items"][k] = 1
	for k: String in ["umkehr", "geleit", "sprung"]: G.p["songs"][k] = 1
	for k: String in ["start", "moor1", "bruch1", "kueste1"]: G.setp(k)
	var bad := 0
	for c: Array in [["turm", 128, 150, 0, [], [], "moor"], ["stadt", 330, 280, 800, ["rabe"], ["rabe"], "bruch"], ["turm", 128, 150, 1500, ["rabe", "stein"], ["rabe", "knochen"], "kueste"], ["kueste", 700, 250, 2000, ["rabe", "stein"], ["rabe", "knochen"], "kueste"], ["stadt", 520, 640, 3970, ["rabe", "stein", "tiefe"], ["rabe", "knochen", "tiefe"], "dom"], ["bruch", 700, 250, 200, ["rabe"], ["rabe"], "turm"]]:
		G.p["masks"] = {}; G.p["bells"] = {}; G.p["track"] = ""
		if c[6] == "turm": G.p["songs"].erase("sprung")
		else: G.p["songs"]["sprung"] = 1
		for m: String in c[4]: G.p["masks"][m] = 1
		for m: String in c[5]: G.p["bells"][m] = 1
		G.c["t"] = float(c[3])
		w.load_map(c[0], Vector2(c[1], c[2]))
		G.frozen = 0
		var n := 0
		var last := w.pl.position
		var stuck := 0
		while n < 4000:
			await get_tree().process_frame
			n += 1
			w.pl.inv = 1.0; G.hp = 6; G.c["t"] = float(c[3])
			if w.busy_warp or G.frozen > 0: Inp.bot_dir = Vector2.ZERO; continue
			var a := w.guide_point(1)
			if a == Vector2.INF: continue
			if w.map_id == c[6] and w.pl.position.distance_to(w.goal_at) < 34: break
			Inp.bot_dir = (a - w.pl.position).normalized()
			if w.pl.position.distance_to(last) < 0.2: stuck += 1
			else: stuck = 0
			last = w.pl.position
			if stuck > 200: break
		Inp.bot_dir = Vector2.ZERO
		var fine: bool = w.map_id == c[6] and w.pl.position.distance_to(w.goal_at) < 34
		if not fine: bad += 1
		print("FOLGE ", c[0], " -> ", c[6], ": ", "ok" if fine else "HÄNGT", " in %.0f s" % (n / 30.0), "  @", w.map_id, w.pl.position.round(), " Ziel ", w.goal.get("t"), w.goal_at)
	print("FOLGE fertig, Fehler: ", bad)
	get_tree().quit()
