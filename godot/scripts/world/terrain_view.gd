class_name TerrainView extends Node2D
## Wandelt die Logik-Kacheln in weiche Übergänge, Mauern mit Fassade, Schatten und Wasser um.
enum T { VOID, GRASS, DIRT, COBBLE, PLANK, FLAG, MUD, ASH, SAND, CARPET, CRYPT, WET, DGRASS, WATER, W_BRICK = 16, W_ROCK, W_BONE, W_WET, W_TREE, W_HOUSE, W_TOWN }
## Zeichenreihenfolge der Böden (unten -> oben)
const ORDER := [T.WATER, T.VOID, T.SAND, T.MUD, T.DGRASS, T.GRASS, T.ASH, T.DIRT, T.WET, T.CRYPT, T.FLAG, T.COBBLE, T.PLANK, T.CARPET]
const TEX := {T.SAND: "sand", T.MUD: "mud", T.DGRASS: "dgrass", T.GRASS: "grass", T.ASH: "ash", T.DIRT: "dirt", T.WET: "wet", T.CRYPT: "crypt", T.FLAG: "flag", T.COBBLE: "cobble", T.PLANK: "plank", T.CARPET: "carpet"}
const WALL := {T.W_BRICK: ["brick", "top_brick", false], T.W_ROCK: ["rock", "top_rock", true], T.W_BONE: ["bone", "top_bone", false], T.W_WET: ["wet", "top_wet", false], T.W_TREE: ["tree", "top_tree", true], T.W_HOUSE: ["house", "top_house", false], T.W_TOWN: ["town", "top_brick", false]}
static var mask_set: TileSet
static var _sets := {}
var w := 0
var h := 0
var cell := PackedByteArray()      ## Gelände-ID
var fl := PackedByteArray()        ## Flutstufe (0 = nie)
var under := PackedByteArray()
var tide_layers := {}
var ground_sh: Shader = preload("res://shaders/ground.gdshader")
var water_sh: Shader = preload("res://shaders/water.gdshader")

static func tset(path: String, tw: int, th: int) -> TileSet:
	if _sets.has(path):
		return _sets[path]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load(path)
	src.texture_region_size = Vector2i(16, 16)
	for y in th:
		for x in tw:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_sets[path] = ts
	return ts

func at(x: int, y: int) -> int:
	return cell[clampi(y, 0, h - 1) * w + clampi(x, 0, w - 1)]
func wall(x: int, y: int) -> bool:
	return at(x, y) >= 16

func build(map: GameMap) -> void:
	w = map.size.x
	h = map.size.y
	cell.resize(w * h)
	fl.resize(w * h)
	under.resize(w * h)
	var b := map.get_node("Boden") as TileMapLayer
	var f := map.get_node("Flut") as TileMapLayer
	for y in h:
		for x in w:
			var a := b.get_cell_atlas_coords(Vector2i(x, y))
			cell[y * w + x] = maxi(0, a.x + a.y * 8) if a.x >= 0 else 0
			var q := f.get_cell_atlas_coords(Vector2i(x, y))
			fl[y * w + x] = q.x + 1 if q.x >= 0 else 0
	_spread_under()
	_floors()
	_walls()
	_tides()

func _spread_under() -> void:
	var todo: Array[int] = []
	for i in w * h:
		under[i] = cell[i] if cell[i] < 16 else 255
		if cell[i] < 16: todo.append(i)
	var k := 0
	while k < todo.size():
		var i := todo[k]
		k += 1
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
			var x := i % w + d.x
			var y := i / w + d.y
			if x < 0 or y < 0 or x >= w or y >= h: continue
			if under[y * w + x] == 255:
				under[y * w + x] = under[i]
				todo.append(y * w + x)

func _layer(ts: TileSet, z: int, off := Vector2.ZERO) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.tile_set = ts
	l.position = off
	l.z_index = z
	l.collision_enabled = false
	l.navigation_enabled = false
	add_child(l)
	return l

## Dual-Grid: jede Kachel schaut auf vier Eckzellen
func _dual(l: TileMapLayer, inside: Callable, hard := false) -> void:
	for y in h + 1:
		for x in w + 1:
			var m := 0
			if inside.call(x - 1, y - 1): m |= 1
			if inside.call(x, y - 1): m |= 2
			if inside.call(x - 1, y): m |= 4
			if inside.call(x, y): m |= 8
			if m: l.set_cell(Vector2i(x, y), 0, Vector2i(m, 4 if hard else (x * 7 + y * 13 + (x * y) % 5) % 4))

func _uat(x: int, y: int) -> int:
	return under[clampi(y, 0, h - 1) * w + clampi(x, 0, w - 1)]

func _floors() -> void:
	mask_set = tset("res://assets/tiles/mask.png", 16, 5)
	var seen := {}
	for i in w * h: seen[under[i]] = true
	# Wasser ganz unten
	if seen.has(T.WATER):
		var r := Sprite2D.new()
		var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		r.texture = ImageTexture.create_from_image(im)
		r.centered = false
		r.scale = Vector2(w * 8 + 400, h * 8 + 400)
		r.position = Vector2(-400, -400)
		r.z_index = -90
		var m := ShaderMaterial.new()
		m.shader = water_sh
		m.set_shader_parameter("foam", 0.0)
		r.material = m
		add_child(r)
	if seen.has(T.VOID) and seen.has(T.WATER):
		var lv := _layer(mask_set, -89, Vector2(-8, -8))
		lv.material = _gm("top_house", Color(0.1, 0.1, 0.14))
		_dual(lv, func(x: int, y: int) -> bool: return _uat(x, y) == T.VOID)
	var rank := {}
	for i in ORDER.size(): rank[ORDER[i]] = i
	# Abbruchkante unter allen festen Böden
	if seen.has(T.WATER) or seen.has(T.VOID):
		for k in 2:
			var lip := _layer(mask_set, -80 + k, Vector2(-8, -8 + (9 if k == 0 else 5)))
			lip.material = _gm("cobble" if k == 0 else "flag", Color(0.42, 0.45, 0.6) if k == 0 else Color(0.8, 0.85, 1.0))
			_dual(lip, func(x: int, y: int) -> bool: return rank[_uat(x, y)] >= 2)
	var z := -70
	for id: int in ORDER:
		if not TEX.has(id) or not seen.has(id): continue
		var l := _layer(mask_set, z, Vector2(-8, -8))
		l.material = _gm(TEX[id], Color.WHITE)
		var rk: int = rank[id]
		_dual(l, func(x: int, y: int) -> bool: return rank[_uat(x, y)] >= rk, id in [T.CARPET, T.PLANK])
		z += 1

func _gm(tex: String, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ground_sh
	m.set_shader_parameter("tex", load("res://assets/tiles/%s.png" % tex))
	m.set_shader_parameter("tint", tint)
	return m

func _walls() -> void:
	var sh := _layer(tset("res://assets/tiles/shadow.png", 8, 1), -40)
	for id: int in WALL:
		var any := false
		for i in w * h:
			if cell[i] == id:
				any = true
				break
		if not any: continue
		var spec: Array = WALL[id]
		var face := _layer(tset("res://assets/tiles/face_%s.png" % spec[0], 8, 2), -35)
		var is_top := func(x: int, y: int) -> bool:
			if x < 0 or y < 0 or x >= w or y >= h: return at(x, y) == id
			return at(x, y) == id and wall(x, y + 1) and wall(x, y + 2)
		for y in h:
			for x in w:
				if at(x, y) != id: continue
				if not wall(x, y + 1): face.set_cell(Vector2i(x, y), 0, Vector2i(x % 8, 1))
				elif not wall(x, y + 2): face.set_cell(Vector2i(x, y), 0, Vector2i(x % 8, 0))
		if spec[2]:
			var top := _layer(mask_set, -34, Vector2(-8, -8))
			top.material = _gm(spec[1], Color.WHITE)
			_dual(top, func(x: int, y: int) -> bool: return is_top.call(x, y) or (wall(x, y) and at(x, y) != id and wall(x, y + 1) and wall(x, y + 2)))
		else:
			var top := _layer(tset("res://assets/tiles/%s.png" % spec[1], 8, 8), -34)
			var edge := _layer(tset("res://assets/tiles/edge.png", 16, 1), -33)
			for y in h:
				for x in w:
					if not is_top.call(x, y): continue
					top.set_cell(Vector2i(x, y), 0, Vector2i(x % 8, y % 8))
					var m := 0
					if not wall(x, y - 1): m |= 1
					if not wall(x + 1, y): m |= 2
					if not (wall(x, y + 1) and wall(x, y + 3)) and wall(x, y + 2) and not wall(x, y + 3): m |= 4
					if not wall(x - 1, y): m |= 8
					if m: edge.set_cell(Vector2i(x, y), 0, Vector2i(m, 0))
	for y in h:
		for x in w:
			if wall(x, y): continue
			var m := 0
			if y > 0 and wall(x, y - 1): m |= 1
			if x > 0 and wall(x - 1, y): m |= 2
			if x < w - 1 and wall(x + 1, y): m |= 4
			if m: sh.set_cell(Vector2i(x, y), 0, Vector2i(m, 0))

func _tides() -> void:
	for lv in [1, 2, 3]:
		var any := false
		for i in w * h:
			if fl[i] == lv:
				any = true
				break
		if not any and not (tide_layers.has(lv - 1)): continue
		var l := _layer(mask_set, -39 + lv, Vector2(-8, -8))
		var m := ShaderMaterial.new()
		m.shader = water_sh
		m.set_shader_parameter("alpha", 0.93)
		l.material = m
		var lvl: int = lv
		_dual(l, func(x: int, y: int) -> bool:
			var q := fl[clampi(y, 0, h - 1) * w + clampi(x, 0, w - 1)]
			return (q > 0 and q <= lvl and not wall(x, y)) or _uat(x, y) == T.WATER and _tide_near(x, y))
		l.visible = false
		tide_layers[lv] = l

func _tide_near(_x: int, _y: int) -> bool:
	return true

func set_tide(lv: int, anim: bool) -> void:
	var best := 0
	for k: int in tide_layers:
		if k <= lv: best = maxi(best, k)
	for k: int in tide_layers:
		var l: TileMapLayer = tide_layers[k]
		var on: bool = k == best
		if on and not l.visible and anim:
			l.visible = true
			l.modulate.a = 0.0
			(l.material as ShaderMaterial).set_shader_parameter("alpha", 0.0)
			var tw := create_tween()
			var mat := l.material as ShaderMaterial
			tw.tween_method(func(a: float) -> void: mat.set_shader_parameter("alpha", a), 0.0, 0.93, 3.0)
		l.visible = on
