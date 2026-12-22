extends Node
## Startpunkt: baut Welt, Ebenen und Oberfläche auf.
var world: World
var story: Story
var hud: Hud
var dlg: Dlg
var bell: BellUI
var menu: MenuUI
var ov: Overlay
var touch: TouchUI
var in_title := true
var skip := false

func _ready() -> void:
	G.M = self
	Art.ready_fonts()
	randomize()
	world = World.new()
	add_child(world)
	story = Story.new()
	add_child(story)
	story.w = world
	world.story = story
	var l4 := _layer(4)
	world.weather = Weather.new()
	l4.add_child(world.weather)
	var l5 := _layer(5)
	var cr := ColorRect.new()
	cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.light_mat = ShaderMaterial.new()
	world.light_mat.shader = load("res://shaders/light.gdshader")
	cr.material = world.light_mat
	l5.add_child(cr)
	var l10 := _layer(10)
	hud = Hud.new()
	l10.add_child(hud)
	touch = TouchUI.new()
	l10.add_child(touch)
	bell = BellUI.new()
	l10.add_child(bell)
	menu = MenuUI.new()
	l10.add_child(menu)
	ov = Overlay.new()
	_layer(20).add_child(ov)
	dlg = Dlg.new()
	_layer(21).add_child(dlg)
	story.dlg = dlg
	if "--bot" in OS.get_cmdline_user_args():
		var b: Node = load("res://scripts/test/bot.gd").new()
		add_child(b)
	else: to_title()

func _layer(n: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = n
	add_child(l)
	return l

func modal() -> bool:
	return dlg.on or bell.on or menu.on or in_title or ov.mode != ""

func to_title() -> void:
	in_title = true
	if G.frozen == 0: G.frozen = 1
	ov.mode = "title"
	ov.sel = 0
	ov.a = 0
	Snd.ambient("l_meer")
	Snd.music("titel")

func _process(_d: float) -> void:
	if in_title and ov.mode == "title":
		var o := ov.title_opts()
		if Inp.just("up") or Inp.just("down"):
			ov.sel = (ov.sel + 1) % o.size()
			Snd.sfx("wahl")
		if Inp.confirm(): _start(ov.sel)
		return
	if ov.mode in ["intro", "ende", "vision"] and (Inp.confirm() or Inp.just("menu")): skip = true
	if world.map and not modal() and G.frozen == 0 and not world.busy_warp and world.pl.st in ["idle"]:
		if Inp.just("menu"): menu.open()
		elif Inp.just("map"):
			menu.open()
			menu.tab = 2
		elif Inp.just("hint"): story.hinweis()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if in_title and ov.mode == "title":
			var o := ov.title_opts()
			for i in o.size():
				if absf(e.position.y - (ov.size.y - 47 + i * 15)) < 8 and absf(e.position.x - ov.size.x / 2) < 80: _start(i); return
		elif ov.mode in ["intro", "ende", "vision"]: skip = true

func _start(i: int) -> void:
	ov.mode = "warten"
	Snd.sfx("turmglocke")
	await fade(1.0, 0.7)
	G.frozen = 1
	if G.has_save() and i == 0:
		var d := G.load_save()
		if not d.is_empty():
			ov.mode = ""
			in_title = false
			world.load_map(d["map"], Vector2(d["x"], d["y"]))
			if world.ground(world.pl.position) in [2, 3] and G.form != "tiefe": world.pl._strand()
			G.frozen = 0
			hud.place(world.map.title)
			await fade(0.0, 0.7)
			return
	G.new_game()
	in_title = false
	Snd.music("letztenacht")
	await crawl("intro", ["In Grauwacht erzählt man, die See unter der Stadt sei *kein Wasser*.", "Drei Glocken hielten sie im Schlaf. Drei Menschen gab man ihnen, damit sie singen. So steht es *im Lied*.", "Die Glocken schweigen. In drei Nächten schlägt es zwölf.", "Du bist *schon einmal* aufgewacht."])
	ov.mode = ""
	world.load_map("turm", Vector2(8 * 16, 7.6 * 16))
	G.save()
	G.frozen = 0
	await fade(0.0, 0.8)
	await get_tree().create_timer(0.7).timeout
	for n in world.npcs:
		if n.id == "ursel" and not G.has("bell") and G.frozen == 0:
			n.face = (world.pl.position - n.position).normalized()
			await story.talk("ursel", n)
	hud.card()
	await get_tree().create_timer(4.2).timeout
	if not G.has("sword"): hud.toast("Links: laufen. Schwert-Taste: öffnen, reden, schlagen." if Inp.touch else "WASD oder Pfeile: laufen.   E: Truhe öffnen, reden.")

func crawl(m: String, tx: Array) -> void:
	ov.mode = m
	ov.t = 0
	ov.level = 0
	skip = false
	await fade(0.0, 0.5)
	for s: String in tx:
		ov.line = s
		skip = false
		await _lv(1.0, 0.8)
		var w := 0.0
		while w < 1.6 + s.length() * 0.045 and not skip:
			await get_tree().process_frame
			w += get_process_delta_time()
		skip = false
		await _lv(0.0, 0.5)
	await fade(1.0, 0.5)

func _lv(v: float, s: float) -> void:
	var tw := create_tween()
	tw.tween_property(ov, "level", v, s if not G.auto else 0.01)
	await tw.finished

func fade(v: float, s: float) -> void:
	if G.auto: s = 0.01
	var tw := create_tween()
	tw.tween_property(ov, "a", v, s)
	await tw.finished

func open_bell() -> void:
	G.frozen += 1
	world.pl.st = "cast"
	bell.open()
	var r: String = await bell.closed
	world.pl.st = "idle"
	await get_tree().process_frame
	G.frozen -= 1
	if r != "": story.play_song(r)

func vision(who: String) -> void:
	ov.mode = "vision"
	ov.who = who
	ov.t = 0
	skip = false
	var tx: Array = {"ilse": ["Ein Brief. Ein Tor. Ein Strick.", "Sie läuft wieder. Barfuß, über alle Dächer.", "Es zieht nicht mehr."], "bartel": ["Hundert Gruben, sauber gestochen.", "Jemand nimmt ihm den Spaten aus der Hand.", "Die Erde hält von allein."], "enno_g": ["Das Netz ist leer. Das Meer ist nur Wasser.", "Am Ufer steht ein Licht.", "Er rudert heim."], "braut": ["Der Steg ist trocken.", "Jemand kommt.", "Er hat die Ringe dabei."]}[who]
	for i in 3:
		ov.line = tx[i]
		var w := 0.0
		while w < (3.2 if not G.auto else 0.01) and not skip:
			await get_tree().process_frame
			w += get_process_delta_time()
	ov.mode = ""

func rewind_fx() -> void:
	ov.mode = "rewind"
	ov.t = 0
	await get_tree().create_timer(2.4 if not G.auto else 0.02).timeout
	ov.a = 1.0
	ov.mode = ""

func doom_fx() -> void:
	ov.mode = "doom"
	ov.t = 0
	ov.level = 0
	var tw := create_tween()
	tw.tween_property(ov, "level", 1.3, 4.5 if not G.auto else 0.01).set_trans(Tween.TRANS_QUAD)
	for i in 5:
		world.shake = 7.0
		Snd.sfx("turmglocke")
		await get_tree().create_timer(1.25 if not G.auto else 0.01).timeout
	ov.a = 1.0
	ov.mode = ""

func ending() -> void:
	await fade(1.0, 1.4)
	Snd.music("ende")
	Snd.ambient("l_meer")
	hud.boss = null
	await crawl("ende", ["Die vierte Glocke schlägt. *Deine.*", "Unter der Stadt schließt etwas die Augen. Nicht, weil man ihm etwas gibt. Weil ihm endlich jemand *zugehört* hat.", "Ilse. Bartel. Enno. Und ein Kind aus dem Glockenturm. Im Lied stehen jetzt *vier Namen*.", "Der Morgen des *vierten Tages* riecht nach Brot.", "Niemand in Grauwacht weiß, warum er heute weinen muss. Mutter Ursel stellt *ein Gedeck mehr* auf den Tisch.", "*Dreinacht*. Danke fürs Spielen."])
	G.reset_cycle()
	G.form = ""
	G.hp = G.p["maxhp"]
	world.load_map("stadt", story.w_spawn())
	G.save()
	await fade(0.0, 0.5)
	to_title()

func bot_choice(_t: String, _o: Array) -> int:
	return 0
