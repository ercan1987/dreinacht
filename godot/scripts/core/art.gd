@tool
extends Node
## Zugriff auf den Sprite-Atlas (objs.png + objs.json) und die Figurenblätter.
static var meta := {}
static var tex: Texture2D
static var _cache := {}
static var _sheets := {}
static var f_text: FontFile
static var f_big: FontFile
static var f_title: FontFile
static var f_small: FontFile

static func _static_init() -> void:
	var f := FileAccess.open("res://data/objs.json", FileAccess.READ)
	if f:
		meta = JSON.parse_string(f.get_as_text())

func _ready() -> void:
	if not Engine.is_editor_hint(): ready_fonts()

static func ready_fonts() -> void:
	if f_text:
		return
	f_text = _font("text")
	f_big = _font("gross")
	f_title = _font("titel")
	f_small = _font("klein")

static func _font(n: String) -> FontFile:
	var f := load("res://assets/fonts/%s.ttf" % n) as FontFile
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	return f

static func atlas() -> Texture2D:
	if tex == null:
		tex = load("res://assets/sprites/objs.png")
	return tex

static func rect(n: String) -> Rect2:
	if not meta.has(n):
		push_error("Sprite fehlt: " + n)
		return Rect2(0, 0, 1, 1)
	var r: Array = meta[n]["r"]
	return Rect2(r[0], r[1], r[2], r[3])

static func get_tex(n: String) -> AtlasTexture:
	if _cache.has(n):
		return _cache[n]
	var a := AtlasTexture.new()
	a.atlas = atlas()
	a.region = rect(n)
	_cache[n] = a
	return a

static func sheet(n: String) -> Texture2D:
	if not _sheets.has(n):
		_sheets[n] = load("res://assets/sprites/%s.png" % n)
	return _sheets[n]

## Sprite, dessen Ursprung unten in der Mitte liegt
static func spr(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	set_spr(s, n)
	return s

static func set_spr(s: Sprite2D, n: String) -> void:
	var t := get_tex(n)
	if s.texture == t:
		return
	s.texture = t
	var ax: float = meta[n].get("ax", t.region.size.x / 2.0)
	s.offset = Vector2(-floorf(ax), -t.region.size.y)
