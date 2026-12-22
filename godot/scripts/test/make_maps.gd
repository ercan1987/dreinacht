extends RefCounted
## Werkzeug: baut aus /tmp/maps.json die Kartenszenen (nur nötig, wenn tools/maps/build.py geändert wurde).
static func run() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.open("/tmp/maps.json", FileAccess.READ).get_as_text())
	var ts := _mk("res://assets/tiles/logik.png", 8, 3, "res://data/boden.tres")
	var tf := _mk("res://assets/tiles/flut.png", 3, 1, "res://data/flut.tres")
	for id: String in J:
		var o: Dictionary = J[id]
		var p: Dictionary = o["p"]
		var m := GameMap.new()
		m.name = id.capitalize()
		m.title = p["title"]
		m.music = p["music"]
		m.ambient = p["ambient"]
		m.place = p["place"]
		m.dungeon = p["dungeon"]
		m.base_light = Color(p["light"][0], p["light"][1], p["light"][2])
		m.fog = p["fog"]
		m.fog_color = Color(p["fogc"][0], p["fogc"][1], p["fogc"][2])
		m.size = Vector2i(o["w"], o["h"])
		for r: Array in p["rooms"]: m.rooms.append(Rect2i(r[0], r[1], r[2], r[3]))
		for k: String in p["meta"]: m.set_meta(k, p["meta"][k])
		var b := TileMapLayer.new()
		b.name = "Boden"
		b.tile_set = ts
		m.add_child(b)
		b.owner = m
		var f := TileMapLayer.new()
		f.name = "Flut"
		f.tile_set = tf
		m.add_child(f)
		f.owner = m
		for i in m.size.x * m.size.y:
			var c := Vector2i(i % m.size.x, i / m.size.x)
			var v := int(o["g"][i])
			b.set_cell(c, 0, Vector2i(v % 8, v / 8))
			var q := int(o["f"][i])
			if q > 0: f.set_cell(c, 0, Vector2i(q - 1, 0))
		var d := Node2D.new()
		d.name = "Dinge"
		m.add_child(d)
		d.owner = m
		var n := 0
		for t: Array in o["t"]:
			var h := Thing.new()
			h.kind = t[0]
			h.obj = t[1]
			h.position = Vector2(t[2], t[3])
			h.data = t[4]
			h.name = "%s_%s_%d" % [t[0], (t[1] as String) if t[1] != "" else "x", n]
			n += 1
			d.add_child(h)
			h.owner = m
		var ps := PackedScene.new()
		ps.pack(m)
		ResourceSaver.save(ps, "res://scenes/maps/%s.tscn" % id)
		m.free()
	print("Karten gebaut: ", J.keys())


static func _mk(path: String, w: int, h: int, out: String) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var s := TileSetAtlasSource.new()
	s.texture = load(path)
	s.texture_region_size = Vector2i(16, 16)
	for y in h:
		for x in w: s.create_tile(Vector2i(x, y))
	ts.add_source(s, 0)
	ResourceSaver.save(ts, out)
	return load(out)
