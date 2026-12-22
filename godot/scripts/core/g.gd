extends Node
## Spielstand. „p“ bleibt über die Zeitschleife erhalten, „c“ wird bei jeder Umkehr gelöscht.
signal changed
const DAY := 1440.0
const END := 4320.0
const RATE := 2.0                 ## Spielminuten pro Sekunde
const SAVE := "user://dreinacht.json"

var p := {}
var c := {}
var hp := 6
var form := ""                    ## "", rabe, stein, tiefe, zwoelf, kerze, hetz, toten
var frozen := 0                   ## >0: Dialog, Menü, Szene
var auto := false                 ## Testmodus: Dialoge laufen von selbst
var W: World                      ## aktive Welt
var M: Node                       ## Hauptknoten
var fast := 1.0

const MASKS := ["rabe", "stein", "tiefe", "kerze", "hetz", "toten", "zwoelf"]
const FORMS := ["rabe", "stein", "tiefe", "zwoelf"]
const MASK_NAME := {"rabe": "Rabenmaske", "stein": "Gräbermaske", "tiefe": "Ertrunkenenmaske", "kerze": "Kerzengesicht", "hetz": "Hetzmaske", "toten": "Totengesicht", "zwoelf": "Maske der Zwölften Glocke"}
const MASK_TXT := {
	"rabe": "Ilse, die Botin. Schießt Federn (Angriff) und gleitet über Abgründe (Fähigkeit halten).",
	"stein": "Bartel, der Totengräber. Zertrümmert Felsen (Fähigkeit), ist schwer genug für Grabplatten.",
	"tiefe": "Enno, der Fischer. Schwimmt durch die schwarze Flut und schnellt im Wasser vor (Fähigkeit).",
	"kerze": "Ihr Licht reicht weit und zeigt, was sich im Dunkeln verbirgt.",
	"hetz": "Wer sie trägt, läuft wie gejagt.",
	"toten": "Ghule, Gerippe und Ertrunkene halten dich für ihresgleichen.",
	"zwoelf": "Dein eigenes Gesicht. Sie erwacht nur vor den Wächtern der Glocken."}
const SONGS := {
	"umkehr": ["Lied der Umkehr", "dulur", "Zurück zum Morgen des ersten Tages."],
	"geleit": ["Lied des Geleits", "ldrdu", "Bringt ruhelose Tote zur Ruhe."],
	"zaeh": ["Lied der zähen Stunde", "rulud", "Die Zeit kriecht. Nochmal läuten: normal."],
	"sprung": ["Lied des Sprungs", "uudlr", "Überspringt die Zeit bis Dämmerung oder Morgen."],
	"kraehen": ["Krähenruf", "rrllu", "Trägt dich zu einem Kerzenschrein, den du kennst."],
	"dreinacht": ["Geläut der Dreinacht", "dlurud", "Im Dom, in der dritten Nacht, nach Mitternacht."]}

func _ready() -> void:
	new_game()

func new_game() -> void:
	p = {"masks": {}, "items": {}, "songs": {}, "bells": {}, "maxhp": 6, "shards": 0, "bank": 0, "loops": 0, "f": {}, "shrines": {}, "won": false, "slowhint": false, "guide": true, "track": ""}
	reset_cycle()
	hp = 6
	form = ""

func reset_cycle() -> void:
	c = {"t": 0.0, "slow": false, "coins": 0, "bombs": 5 if (p["items"] as Dictionary).has("bomb") else 0, "arrows": 15 if (p["items"] as Dictionary).has("bow") else 0,
		"potion": 0, "f": {}, "keys": {}, "sel": "bow" if (p["items"] as Dictionary).has("bow") else ("bomb" if (p["items"] as Dictionary).has("bomb") else "")}

# --- Zeit
func t() -> float: return c["t"]
func day() -> int: return mini(2, int(t() / DAY))
func clock() -> float: return fmod(t() + 360.0, DAY)      ## Minuten seit Mitternacht
func hour() -> float: return clock() / 60.0
func night() -> bool: return hour() >= 18.0 or hour() < 6.0
func tide() -> int:
	return 0 if t() < DAY else (1 if t() < DAY * 2 else (2 if t() < DAY * 2 + 720 else 3))
func midnight3() -> bool: return t() >= DAY * 2 + 1080.0

# --- Merker
func has(k: String) -> bool: return (p["items"] as Dictionary).has(k)
func mask(k: String) -> bool: return (p["masks"] as Dictionary).has(k)
func song(k: String) -> bool: return (p["songs"] as Dictionary).has(k)
func bell(k: String) -> bool: return (p["bells"] as Dictionary).has(k)
func bells() -> int: return (p["bells"] as Dictionary).size()
func pf(k: String) -> bool: return (p["f"] as Dictionary).has(k)
func cf(k: String) -> bool: return (c["f"] as Dictionary).has(k)
func setp(k: String) -> void:
	p["f"][k] = 1
	changed.emit()
func setc(k: String, on := true) -> void:
	if on: c["f"][k] = 1
	else: (c["f"] as Dictionary).erase(k)
	changed.emit()

func cond(s: String) -> bool:
	## "flag", "!flag", "p:flag", "bell:rabe", "mask:x", "item:x", "night", "day2", "a&b"
	for part in s.split("&", false):
		var q := part.strip_edges()
		var neg := q.begins_with("!")
		if neg: q = q.substr(1)
		var ok := false
		if q.begins_with("p:"): ok = pf(q.substr(2))
		elif q.begins_with("bell:"): ok = bell(q.substr(5))
		elif q.begins_with("mask:"): ok = mask(q.substr(5))
		elif q.begins_with("item:"): ok = has(q.substr(5))
		elif q == "night": ok = night()
		elif q == "day1": ok = day() == 0
		elif q == "day2": ok = day() >= 1
		elif q == "day3": ok = day() >= 2
		else: ok = cf(q)
		if ok == neg: return false
	return true

func heal(n: int) -> void:
	hp = mini(p["maxhp"], hp + n)
	changed.emit()

func coins(n: int) -> void:
	c["coins"] = clampi(c["coins"] + n, 0, 200)
	changed.emit()

func dmg() -> int: return 2 if has("sword2") else 1

# --- Speichern
func save() -> void:
	if auto or W == null or W.pl == null: return
	var o := {"v": 1, "p": p, "c": c, "hp": hp, "form": form, "map": W.map_id, "x": W.pl.safe.x, "y": W.pl.safe.y}
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(o))

func has_save() -> bool: return FileAccess.file_exists(SAVE)

func load_save() -> Dictionary:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null: return {}
	var o: Variant = JSON.parse_string(f.get_as_text())
	if not (o is Dictionary) or not (o as Dictionary).has("p"): return {}
	var d := o as Dictionary
	new_game()
	(p as Dictionary).merge(d["p"], true)
	(c as Dictionary).merge(d["c"], true)
	for k: String in ["maxhp", "shards", "bank", "loops"]: p[k] = int(p[k])
	for k: String in ["coins", "bombs", "arrows", "potion"]: c[k] = int(c[k])
	hp = int(d["hp"])
	form = d["form"]
	return d
