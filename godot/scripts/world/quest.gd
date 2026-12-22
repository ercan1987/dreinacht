class_name Quest
## Benutzerführung: Was ist als Nächstes zu tun, wo, und wie?
## Ziel = {t: Kurztext, d: ausführlicher Hinweis, map: Karte, find: Suchausdruck, song: Lied, das hier hilft}
const LINKS := {"turm": ["stadt"], "dom": ["stadt"], "schuld": ["stadt"], "kerzen": ["stadt"], "henker": ["stadt"], "laden": ["stadt"], "pest": ["stadt"],
	"stadt": ["turm", "dom", "schuld", "kerzen", "henker", "laden", "pest", "moor", "bruch", "kueste"],
	"moor": ["stadt", "hort"], "hort": ["moor"], "bruch": ["stadt", "beinhaus"], "beinhaus": ["bruch"], "kueste": ["stadt", "kapelle"], "kapelle": ["kueste"], "schlund": []}
const NAMES := {"turm": "Glockenturm", "dom": "Dom", "schuld": "Schuldkapelle (Bank)", "kerzen": "Agnes", "henker": "Meister Veit", "laden": "Josts Laden", "pest": "Doktor Wermut", "stadt": "Grauwacht", "moor": "Galgenmoor", "hort": "Rabenhorst", "bruch": "Gottesacker", "beinhaus": "Beinhaus", "kueste": "Küste", "kapelle": "Versunkene Kapelle"}
const SIDES := ["kerze", "hetz", "toten", "doktor", "sprung", "braut", "bank", "zwoelf"]

static func k(a: String) -> String:
	if Inp.touch: return {"act": "Schwert-Taste", "atk": "Schwert-Taste", "abil": "Pfeil-Taste", "item": "Taste oben rechts", "bell": "Glocken-Taste", "menu": "Menü", "hint": "Zielfeld antippen"}.get(a, a)
	return {"act": "E", "atk": "J", "abil": "L", "item": "K", "bell": "B", "menu": "Tab", "hint": "H"}.get(a, a)
static func mk(n: int) -> String:
	return "im Menü aufsetzen" if Inp.touch else "Taste %d" % n
static func g(t: String, d: String, map := "", find := "", song := "") -> Dictionary:
	return {"t": t, "d": d, "map": map, "find": find, "song": song}

static func hop(from: String, to: String) -> String:
	## nächste Karte auf dem Weg
	if from == to: return to
	var q := [from]
	var prev := {from: ""}
	while not q.is_empty():
		var c: String = q.pop_front()
		if c == to:
			while prev[c] != from: c = prev[c]
			return c
		for n: String in LINKS.get(c, []):
			if not prev.has(n):
				prev[n] = c
				q.append(n)
	return ""

static func current() -> Dictionary:
	var tr: String = G.p.get("track", "")
	if tr != "" and G.pf("start"):
		var s := side(tr)
		if s.is_empty(): G.p["track"] = ""
		elif not _late(): return s
	return main()

static func _late() -> bool: return G.t() > G.END - 300.0 and G.bells() < 3
static func here(m: String) -> bool: return G.W.map_id == m
static func prop(kind: String, key := "", v: Variant = null) -> Prop:
	for q in G.W.props:
		if is_instance_valid(q) and not q.is_queued_for_deletion() and q.kind == kind and (key == "" or q.d.get(key) == v): return q
	return null
static func isopen(key: String, v: String) -> bool:
	var q := prop("gate", key, v)
	return q == null or q.on
static func got(item: String) -> bool:
	var q := prop("chest", "item", item)
	return q == null or q.on

static func warten(warum: String) -> Dictionary:
	if G.song("sprung"): return g("Läute das Lied des Sprungs", warum + " Mit dem *Lied des Sprungs* überspringst du die Zeit dorthin: *%s*, dann die Töne." % k("bell"), "", "", "sprung")
	return g("Schlaf im Glockenturm", warum + " In deinem *Bett im Glockenturm* neben dem Dom kannst du die Zeit verschlafen.", "turm", "bett")

static func main() -> Dictionary:
	if not G.has("bell"): return g("Rede mit Mutter Ursel", "Mutter Ursel steht neben der großen Glocke. Geh zu ihr und drück *%s*." % k("act"), "turm", "npc:ursel")
	if not G.has("sword"): return g("Öffne die Truhe: deine Klinge", "Die Truhe steht links neben der Glocke. Stell dich davor und drück *%s*." % k("act"), "turm", "chest:sword")
	if G.W.map_id == "schlund": return g("Besiege die Flutmutter", "Weich den *Händen* aus und schlag zu, wenn sie am Boden liegen. Wenn sie schreit, steht ihr Maul offen: *Glocke im Rachen treffen*.")
	if _late(): return g("Kehr um, bevor es sechs schlägt!", "Die Flut kommt gleich. Läute das *Lied der Umkehr*. Masken, Lieder und Glocken bleiben dir.", "", "", "umkehr")
	if not G.mask("rabe"):
		return g("Erlöse Ilse am Galgen im Moor", "Aus der Stadt durchs *Westtor* ins *Galgenmoor*. Oben am *Galgen* wartet der Geist von Ilse. Stell dich zu ihr, drück *%s* und läute das *Lied des Geleits*." % k("bell"), "moor", "npc:ilse", "geleit")
	if not G.bell("rabe"):
		if here("hort"): return _hort()
		if here("moor") and G.W.pl.position.x > 230: return g("Gleite im Westen über den Abgrund", "Geh ans *Westende* des Moors. Setz die *Rabenmaske* auf (%s), lauf auf den Abgrund zu und halte *%s*, bis du drüben bist." % [mk(1), k("abil")], "hort")
		return g("Finde das Nest im Westen des Moors", "Jenseits des Abgrunds liegt ein riesiges *Nest*. Das ist der Eingang zum *Rabenhorst*.", "hort")
	if not G.mask("stein"):
		if not G.night(): return warten("Der Totengräber *Bartel* zeigt sich nur *nachts* zwischen 18 und 6 Uhr.")
		return g("Erlöse Bartel auf dem Gottesacker", "Durchs *Osttor* zum *Gottesacker*. Im Süden, an einem offenen Grab, geht *nachts* Bartel um. Läute ihm das *Lied des Geleits*.", "bruch", "npc:bartel", "geleit")
	if not G.bell("knochen"):
		if here("beinhaus"): return _bein()
		if here("bruch"):
			for q in G.W.props:
				if is_instance_valid(q) and q.kind == "boulder" and not q.d.get("bomb", false): return g("Zertrümmere den Felsen", "Setz die *Gräbermaske* auf (%s), stell dich vor den Felsen und drück *%s*." % [mk(2), k("abil")], "bruch", "boulder")
		return g("Geh ins Beinhaus", "Das *Beinhaus* ist das Mausoleum im *Nordosten* hinter dem Gottesacker. Ein Felsen versperrt den Weg, den nur die *Gräbermaske* bricht.", "beinhaus")
	if not G.mask("tiefe"):
		if G.day() == 0: return warten("Der Fischer *Enno* fährt in der ersten Nacht hinaus. Erst *ab dem zweiten Tag* liegt er am Strand.")
		return g("Finde Enno an der Küste", "Vom Osten der Stadt führt der *Deichweg* nach Süden zur *Küste*. Am Strand wartet Ennos Geist. Läute das *Lied des Geleits*.", "kueste", "npc:enno_g", "geleit")
	if not G.bell("tiefe"):
		if here("kapelle"): return _kap()
		return g("Schwimm zur versunkenen Kapelle", "An der Küste die *Ertrunkenenmaske* aufsetzen (%s) und vom Steg aus nach *Südwesten* schwimmen. Die Kapelle steht auf einer kleinen Insel." % mk(3), "kapelle")
	if G.p["won"]: return g("Der vierte Tag gehört dir", "Du hast Grauwacht gerettet. Im *Totenbuch* siehst du, wem du noch helfen kannst.")
	if not G.midnight3(): return warten("Der Dom öffnet sich in der *dritten Nacht nach Mitternacht*.")
	return g("Läute vor dem Altar die Dreinacht", "Geh in den *Dom*, stell dich vor den *Altar* und läute das *Geläut der Dreinacht*.", "dom", "altar", "dreinacht")

static func _wacht(k_: String, tip: String) -> Dictionary:
	if prop("bell"): return g("Berühre die befreite Glocke", "Vergiss das *Herz* daneben nicht, bevor du die Glocke berührst.", k_, "bell")
	if G.W.boss and is_instance_valid(G.W.boss) and G.W.boss.awake: return g(tip, tip + ". Fallen dir die Herzen aus: *Töpfe* zerschlagen.")
	if not G.cf(k_ + "_bkey"): return {}
	if not isopen("lock", "boss"): return g("Öffne das rote Schädeltor", "Du hast den *Schädelschlüssel*. Das rote Tor liegt im *Norden* der mittleren Räume.", k_, "gate:lock:boss")
	return g("Stell dich dem Wächter", "Hinter dem roten Tor wartet der Wächter der Glocke.", k_, "boss")

static func _hort() -> Dictionary:
	var w := _wacht("hort", "Lock sie so, dass sie in eine Säule stürzt, dann schlag zu")
	if not w.is_empty(): return w
	if not isopen("lock", "key"):
		if not got("key"): return g("Besiege alle Gegner im Westraum", "In der Halle nach *links*. Sind alle Gegner tot, erscheint eine Truhe mit einem *Schlüssel*. Krähen triffst du am besten mit Federn der Rabenmaske.", "hort", "chest:key")
		return g("Schließ das Gitter im Osten auf", "Mit dem Schlüssel in der Halle nach *rechts* zum goldenen Schloss. Davorstellen, *%s*." % k("act"), "hort", "gate:lock:key")
	if not G.has("bow"): return g("Hol den Bogen hinter dem Abgrund", "Im Ostraum als *Rabe* über den Abgrund gleiten, die kleine Insel in der Mitte hilft. In der großen Truhe liegt der *Bogen*.", "hort", "chest:bow")
	if not isopen("cond", "on:h1"): return g("Schieß auf beide Steinaugen", "Ein *Auge* sitzt im Westraum, eins im Ostraum, beide oben hinter Abgründen. Triff sie mit *Pfeil* (%s) oder *Feder*. Dann öffnet sich das Gitter im Norden der Halle." % k("item"), "hort", "eye")
	if not isopen("cond", "on:p1"): return g("Schieb die Blöcke auf die Platten", "Im Raum nördlich der Halle stehen zwei *Steinblöcke*. Lauf dagegen, um sie zu schieben. Klemmt einer fest: Raum verlassen reicht nicht, geh *kurz aus dem Horst hinaus*, dann steht er wieder am Anfang.", "hort", "plate")
	return g("Hol den Schädelschlüssel im Westen", "Links vom Blockraum über die Inseln *gleiten*. Loslassen, sobald du über einer Insel bist.", "hort", "chest:bkey")

static func _bein() -> Dictionary:
	var w := _wacht("beinhaus", "Brich die Rippen (stampfen, Bomben), dann triff das Herz")
	if not w.is_empty(): return w
	for q in G.W.props:
		if is_instance_valid(q) and q.kind == "boulder" and not q.d.get("bomb", false): return g("Zertrümmere den Felsen im Norden", "Mit der *Gräbermaske* (%s) direkt davor *%s* drücken." % [mk(2), k("abil")], "beinhaus", "boulder")
	if not isopen("cond", "on:k1"): return g("Stell dich als Gräber auf beide Platten", "Nur mit der *Gräbermaske* bist du schwer genug für die *roten Grabplatten*. Dann öffnet sich das Gitter im Osten.", "beinhaus", "plate")
	if not got("bkey"):
		if not G.has("bomb") : return g("Besiege die Gerippe im Ostraum", "Sind alle drei Gerippe besiegt, erscheint eine Truhe mit dem *Pechbeutel*.", "beinhaus", "chest:bomb")
		return g("Spreng den Weg nach Norden frei", "Im Ostraum liegt oben im Durchgang ein *brauner Felsen*. Leg eine *Bombe* davor (%s, wechseln mit R) und geh weg. Dahinter wartet ein Ritter: schlag ihn von *hinten* oder wenn er benommen ist." % k("item"), "beinhaus", "chest:bkey")
	if not isopen("lock", "key"):
		if not got("key"): return g("Entzünde alle vier Feuerschalen", "Im Westraum. Du hast nur *15 Sekunden*, sonst erlöschen sie. Schlag sie einfach mit der Klinge an und lauf im Kreis.", "beinhaus", "brazier")
		return g("Schließ das Tor im Norden auf", "Der kleine Schlüssel passt in das goldene Schloss im Norden der Plattenhalle.", "beinhaus", "gate:lock:key")
	return g("Öffne das rote Schädeltor", "Im Norden.", "beinhaus", "gate:lock:boss")

static func _kap() -> Dictionary:
	var w := _wacht("kapelle", "Triff die Laterne an ihrer Stirn, dann das Fleisch")
	if not w.is_empty(): return w
	if not got("key"):
		if G.cf("kap_low"): return g("Dreh das Rohr: Wasser hoch", "Der Westraum hat keinen Boden. Nur bei *hohem* Wasser kannst du hinüberschwimmen.", "kapelle", "valve")
		return g("Schwimm im Westraum zur Truhe", "Als *Ertrunkener* (%s) durch die Halle nach *links* und über den gefluteten Abgrund. Dort liegt ein Schlüssel." % mk(3), "kapelle", "chest:key")
	if not isopen("cond", "on:w1"):
		if not G.cf("kap_low"): return g("Dreh das Rohr im Ostraum", "Ganz rechts steht ein *goldenes Rad*. Es senkt das Wasser. An Land kannst du es mit *%s* drehen." % k("act"), "kapelle", "valve")
		return g("Block und Körper auf die Platten", "In der trockenen Halle: Auf eine Platte stellst *du* dich, auf die andere schiebst du den *Steinblock*.", "kapelle", "plate")
	if not isopen("lock", "key"): return g("Schließ das Seitengitter im Osten auf", "Im Raum nördlich der Halle, rechte Seite.", "kapelle", "gate:lock:key")
	return g("Besiege den Ritter im Osten", "Rund um den Ritter stehen Säulen: Lock ihn dagegen, dann ist er *benommen*. Danach erscheint der *Schädelschlüssel*. Links wartet außerdem eine bessere Klinge.", "kapelle", "chest:bkey")

## Nebengeschichten, wählbar im Totenbuch
static func side(id: String) -> Dictionary:
	match id:
		"kerze":
			if G.mask("kerze"): return {}
			if G.cf("till_ok"): return g("Bring Agnes die gute Nachricht", "Agnes wohnt im roten Haus am *Westtor*.", "kerzen", "npc:agnes")
			if G.day() > 0: return g("Till ist fort. Kehr um", "Der Sackmann kommt nur in der *ersten Nacht*. Läute das *Lied der Umkehr*.", "", "", "umkehr")
			return g("Erste Nacht, 22 Uhr: Hafen", "Till schleicht sich zum *Hafen* im Süden der Stadt. Sei dort *kurz vor 22 Uhr* und besiege den Mann mit dem Sack.", "stadt", "pos:520,690")
		"hetz":
			if G.mask("hetz"): return {}
			if G.cf("letter"): return g("Bring Marthe den Brief", "Marthe steht *von 7 bis 20 Uhr* am roten Marktstand vor dem Dom.", "stadt", "pos:380,372")
			return g("Rede mit Konrad am Osttor", "Der Torwächter hat einen Brief, den er sich nicht zu überbringen traut.", "stadt", "npc:konrad")
		"toten":
			if G.mask("toten"): return {}
			if G.c["coins"] + G.p["bank"] < 80: return g("Sammle 80 Groschen (%d)" % (G.c["coins"] + G.p["bank"]), "Büsche, Töpfe, Truhen und Gegner geben Groschen. Bei *Schwester Adele* rechts neben dem Dom überstehen sie die Umkehr.", "schuld", "npc:adele")
			if G.c["coins"] < 80: return g("Hol dein Geld aus der Schuldkapelle", "Heb bei *Schwester Adele* genug ab.", "schuld", "npc:adele")
			return g("Kauf Veits Totengesicht", "Meister Veit wohnt im blauen Haus am *Westtor*. Es kostet 80 Groschen.", "henker", "npc:veit")
		"doktor":
			if G.pf("doktor_ok"): return {}
			if G.cf("root"): return g("Bring Doktor Wermut die Wurzel", "Das Pesthaus steht im *Nordosten* der Stadt.", "pest", "npc:doktor")
			return g("Pflück die Moorwurzel", "Sie wächst auf einer *Insel* im großen Teich im *Norden des Moors*. Mit der *Rabenmaske* vom Ufer hinübergleiten.", "moor", "pickup:root")
		"sprung":
			if G.song("sprung"): return {}
			if not G.night(): return g("Triff nachts Ruprecht am Domplatz", "Der Nachtwächter geht *ab 18 Uhr* auf dem Domplatz um. Er kennt ein Lied, das die Zeit überspringt.", "turm", "bett")
			return g("Rede mit Ruprecht, dem Nachtwächter", "Er läuft mit seiner Laterne über den *Domplatz*.", "stadt", "npc:ruprecht")
		"braut":
			if G.pf("braut"): return {}
			return g("Erlöse die Braut am Steg", "Am Ende des langen *Stegs an der Küste*. Läute das *Lied des Geleits*.", "kueste", "npc:braut", "geleit")
		"bank":
			if G.pf("bank200"): return {}
			return g("Zahl 200 Groschen ein (%d)" % G.p["bank"], "Die *Schuldkapelle* steht rechts neben dem Dom. Bei 200 Groschen gibt es eine Belohnung.", "schuld", "npc:adele")
		"zwoelf":
			if G.mask("zwoelf"): return {}
			var n := 0
			for m: String in ["rabe", "stein", "tiefe", "kerze", "hetz", "toten"]: n += int(G.mask(m))
			if n < 6: return g("Sammle sechs Masken (%d/6)" % n, "Wer sechs Gesichter trägt, dem erzählt der *Küster* im Dom von dem siebten.")
			return g("Rede mit dem Küster", "Er steht am Altar im *Dom*.", "dom", "npc:kuester")
	return {}

## Wohin zeigt das Ziel auf der aktuellen Karte? INF = nirgendwohin
static func point(q: Dictionary) -> Vector2:
	var w := G.W
	var m: String = q.get("map", "")
	if m == "" or w.map == null: return Vector2.INF
	if m != w.map_id:
		var h := hop(w.map_id, m)
		for e in w.props:
			if is_instance_valid(e) and e.kind == "warp" and e.d.get("to", "") == h: return e.position + Vector2(0, -(e.d.get("h", 10) as float) / 2)
		return Vector2.INF
	var f: String = q.get("find", "")
	var a := f.split(":")
	match a[0]:
		"npc":
			for n in w.npcs:
				if is_instance_valid(n) and n.id == a[1] and n.here: return n.position
		"chest", "pickup":
			var c := prop(a[0], "item", a[1])
			if c: return c.position
		"gate":
			var c := prop("gate", a[1], a[2])
			if c: return c.position
		"pos":
			var xy := a[1].split(",")
			return Vector2(float(xy[0]), float(xy[1]))
		"altar": return Vector2(160, 112)
		"boss": if w.boss and is_instance_valid(w.boss): return w.boss.position
		"bett", "boulder", "valve", "bell":
			var c := prop(a[0])
			if c: return c.position
		"plate", "eye", "brazier":
			var best := Vector2.INF
			for e in w.props:
				if is_instance_valid(e) and e.kind == a[0] and not e.on and e.d.has("grp") and (best == Vector2.INF or e.position.distance_to(w.pl.position) < best.distance_to(w.pl.position)): best = e.position
			return best
	return Vector2.INF
