class_name Story extends Node
## Gespräche, Geschenke, Lieder und Wendepunkte. Text zwischen *Sternchen* wird hervorgehoben.
const NM := {"ursel": "Mutter Ursel", "agnes": "Agnes, Kerzenzieherin", "till": "Till", "doktor": "Doktor Wermut", "adele": "Schwester Adele", "konrad": "Konrad, Torwache", "marthe": "Marthe",
	"veit": "Meister Veit", "ruprecht": "Ruprecht, Nachtwächter", "jost": "Jost, Krämer", "enno": "Enno, Fischer", "enno_g": "Enno", "bartel": "Bartel, Totengräber", "ilse": "Ilse, die Botin", "kuester": "Der Küster", "frau": "Alte Gerda", "mann": "Holzknecht", "kind": "Lene", "bettler": "Der Namenlose", "braut": "Die Braut", "irrlicht": "Irrlicht"}
var w: World
var dlg: Dlg

func lines(who: String, a: Array) -> void:
	G.frozen += 1
	for tx: String in a:
		await dlg.say(NM.get(who, ""), who, tx)
	await get_tree().process_frame
	G.frozen -= 1

func ask(who: String, tx: String, opts: Array) -> int:
	G.frozen += 1
	var r: int = await dlg.say(NM.get(who, ""), who, tx, opts)
	await get_tree().process_frame
	G.frozen -= 1
	return r

## Ausführlicher Hinweis zum aktuellen Ziel (Taste H)
func hinweis() -> void:
	var q := Quest.current()
	var tx: Array = [q["d"]]
	if q.get("song", "") != "" and G.song(q["song"]): tx.append("*%s*: *%s*, dann *%s*." % [G.SONGS[q["song"]][0], Quest.k("bell"), noten(q["song"])])
	Snd.sfx("geist", -8)
	await lines("irrlicht", tx)

func noten(k: String) -> String:
	var ar := {"u": "hoch", "d": "runter", "l": "links", "r": "rechts"}
	var s := PackedStringArray()
	for ch in (G.SONGS[k][1] as String): s.append(ar[ch])
	return ", ".join(s)

func bett() -> void:
	if not G.pf("start"): await lines("", ["Dein Bett. Noch warm. *Du hast lange genug geschlafen.*"]); return
	await play_song("sprung")

func toast(tx: String) -> void: get_tree().call_group("hud", "toast", tx)
func place(tx: String) -> void: get_tree().call_group("hud", "place", tx)

# ------------------------------------------------------------------ Geschenke
const GIFT := {
	"sword": ["i_sword", "Die Läuterklinge", "Ein Glockenseil-Messer, lang wie ein Unterarm. *J* oder *Leertaste* zum Schlagen, halten für einen Rundumhieb."],
	"bell": ["i_bell", "Die Handglocke", "Ihr Klang reicht unter die Zeit. Mit *B* läutest du, mit den *Richtungen* spielst du die Töne."],
	"bow": ["i_bow", "Der Knochenbogen", "Pfeile treffen, was die Hand nicht erreicht. Ausgerüsteten Gegenstand benutzen mit *K*, wechseln mit *R*."],
	"bomb": ["i_bomb", "Der Pechbeutel", "Fünf Pechbomben, bitter wie Teer. Benutzen mit *K*. Sie sprengen, was selbst Stein nicht bricht."],
	"sword2": ["i_sword2", "Die Ertränkerklinge", "Das Wasser hat sie scharf geleckt. Jeder Hieb trifft *doppelt* so hart."],
	"heartc": ["i_heartc", "Ein ganzes Herz", "Es schlägt noch. Deine Lebenskraft wächst."],
	"shard": ["i_shard", "Eine Herzscherbe", "Vier Scherben ergeben ein Herz."],
	"key": ["i_key", "Ein kleiner Schlüssel", "Er passt nur hier, und nur einmal."],
	"bkey": ["i_bkey", "Der Schädelschlüssel", "Er öffnet das Tor des Glockenwächters."],
	"root": ["i_root", "Die Moorwurzel", "Sie ist warm und zuckt ein wenig. *Doktor Wermut* sucht so etwas."],
	"letter": ["i_letter", "Konrads Brief", "Für *Marthe* am Markt. Das Siegel ist feucht."],
	"potion": ["i_potion", "Ein roter Trank", "Füllt alle Herzen. Benutzen mit *K*."],
	"arrows": ["i_arrow", "Zehn Pfeile", "Aus Fingerknochen geschnitzt. Frag nicht."],
	"bombs": ["i_bomb", "Fünf Pechbomben", "Abstand halten."],
	"coin20": ["i_coin20", "20 Groschen", "Blutgeld. Es zählt wie anderes."],
	"coin50": ["i_coin20", "50 Groschen", "Schwer in der Tasche. Bei der *Umkehr* verlierst du es, außer Schwester Adele verwahrt es."],
	"mask_rabe": ["m_rabe", "Die Rabenmaske", "Ilses letzter Blick. Aufsetzen mit *1*. *Fähigkeit (L) halten*, um über Abgründe zu gleiten, Angriff schießt Federn."],
	"mask_stein": ["m_stein", "Die Gräbermaske", "Bartels Last. Aufsetzen mit *2*. *Fähigkeit (L)* zertrümmert Felsen, dein Gewicht senkt Grabplatten."],
	"mask_tiefe": ["m_tiefe", "Die Ertrunkenenmaske", "Ennos Atem. Aufsetzen mit *3*. Du *schwimmst* durch die schwarze Flut, Fähigkeit (L) schnellt vor."],
	"mask_kerze": ["m_kerze", "Das Kerzengesicht", "Aufsetzen mit *4*. Ihr Licht reicht weit und zeigt *Verborgenes*."],
	"mask_hetz": ["m_hetz", "Die Hetzmaske", "Aufsetzen mit *5*. Du läufst, als wäre etwas hinter dir. Es ist etwas hinter dir."],
	"mask_toten": ["m_toten", "Das Totengesicht", "Aufsetzen mit *6*. Die Toten halten dich für einen der ihren. Sie irren sich kaum."],
	"mask_zwoelf": ["m_zwoelf", "Die Maske der Zwölften Glocke", "Dein eigenes Gesicht. Aufsetzen mit *7*, aber nur vor einem *Wächter*."]}

func is_perm(k: String) -> bool:
	return k in ["sword", "bow", "bomb", "sword2", "heartc", "shard", "bell"] or k.begins_with("mask_")

func give(k: String, dungeon := "") -> void:
	var g: Array = GIFT.get(k, ["i_coin", k, ""])
	match k:
		"heartc":
			G.p["maxhp"] = mini(20, G.p["maxhp"] + 2)
			G.hp = G.p["maxhp"]
		"shard":
			G.p["shards"] += 1
			if G.p["shards"] >= 4:
				G.p["shards"] -= 4
				G.p["maxhp"] = mini(20, G.p["maxhp"] + 2)
				G.hp = G.p["maxhp"]
		"key": G.c["keys"][dungeon] = G.c["keys"].get(dungeon, 0) + 1
		"bkey": G.setc(dungeon + "_bkey")
		"bow":
			G.p["items"]["bow"] = 1
			G.c["arrows"] = 20
			G.c["sel"] = "bow"
		"bomb":
			G.p["items"]["bomb"] = 1
			G.c["bombs"] = 5
			G.c["sel"] = "bomb"
		"arrows": G.c["arrows"] = mini(30, G.c["arrows"] + 10)
		"bombs": G.c["bombs"] = mini(20, G.c["bombs"] + 5)
		"potion": G.c["potion"] += 1
		"coin20": G.coins(20)
		"coin50": G.coins(50)
		"root", "letter": G.setc(k)
		_:
			if k.begins_with("mask_"): G.p["masks"][k.substr(5)] = 1
			else: G.p["items"][k] = 1
	G.changed.emit()
	G.frozen += 1
	Snd.jingle("j_item", 2.4)
	await dlg.gift(g[0], g[1], g[2] + ("" if k != "shard" else " Du hast jetzt *%d* von 4." % (G.p["shards"] if G.p["shards"] > 0 else 4)))
	G.frozen -= 1
	if k.begins_with("mask_"): _check_all()

func learn(k: String) -> void:
	if G.song(k): return
	G.p["songs"][k] = 1
	G.frozen += 1
	Snd.jingle("j_raetsel", 1.6)
	var ar := {"u": "hoch", "d": "runter", "l": "links", "r": "rechts"}
	var seq := ""
	for ch in (G.SONGS[k][1] as String): seq += ("" if seq == "" else ", ") + (ar[ch] as String)
	await dlg.gift("i_bell", G.SONGS[k][0], "*%s*. %s" % [seq, G.SONGS[k][2]])
	G.frozen -= 1

func _check_all() -> void:
	pass

# ------------------------------------------------------------------ Gespräche
func talk(id: String, n: Npc) -> void:
	if n.ghost and not G.cf("ruhe_" + id):
		match id:
			"ilse": await lines(id, ["…so hoch… ich seh die ganze Stadt von hier…", "Sie sagten, eine Botin braucht keine Füße mehr. *Es zieht so am Hals.*", "Mach, dass es still wird. *Bitte.*"])
			"bartel": await lines(id, ["Hundert Gruben. Hundert. Und in der letzten *lag ich selbst*.", "Die Erde ist schwer. Ich halte sie fest. Lass ich los, stehen alle auf.", "Nimm mir das ab, wenn du ein *Geleit* für mich hast."])
			"enno_g": await lines(id, ["Kalt… das Netz war voll. Voller *Gesichter*.", "Ich hab nur kurz die Augen zugemacht. Läute für mich, Kind. Ich find den Heimweg nicht."])
			"braut": await lines(id, ["Er kommt noch. Er hat es *geschworen*. Der Steg ist nur etwas tief geworden."])
		if G.song("geleit"): toast("Läute das Lied des Geleits")
		return
	var day := G.day()
	match id:
		"ursel": await _ursel(day)
		"agnes": await _agnes(day)
		"doktor": await _doktor(day)
		"adele": await _bank()
		"konrad": await _konrad(day)
		"marthe": await _marthe(day)
		"veit": await _veit(day)
		"ruprecht": await _ruprecht(day)
		"jost": await _shop()
		"enno": await lines(id, [["Heut Nacht fahr ich raus. Die Netze sind schwer dieser Tage. *Zu* schwer für Fisch.", "Wenn ich nicht wiederkomm, such am Strand im Süden. Die See gibt alles zurück. Nur nicht so, wie sie es nahm."]][0])
		"kuester": await _kuester(day)
		"till":
			if G.cf("till_ok"): await lines(id, ["Du hast ihn *kaputt* gemacht! Er war innen ganz hohl.", "Mama hat was für dich."])
			else: await lines(id, ["Mama sagt, ich soll rein, wenn es dunkel wird. Aber der Mann mit dem Sack hat gesagt, er hat *Kätzchen*.", "Er kommt heut Nacht *um zehn* an den Hafen."])
		"frau": await lines(id, [["Drei Tage noch bis zum Totenfest. Merkwürdig. Mir ist, als hätt ich das *schon oft* gesagt."], ["Der Hafen steht unter Wasser. Schwarz wie Tinte. Mein Schwager steht drin und *winkt*. Der ist seit zwölf Jahren tot."], ["Ich back noch einen Kuchen. Für wen? Ach. Irgendwer kommt immer hoch."]][day])
		"mann": await lines(id, [["Im Westen, im *Galgenmoor*, hat die Rabenglocke aufgehört zu läuten. Seitdem kreisen die Viecher."], ["Ich hab gestern die Leiter angestellt, um aufs Dach zu gehen, wenn es so weit ist. Heut war sie *nass bis zur dritten Sprosse*."], ["Dach oder Dom. Dom oder Dach. Mehr Fragen hat das Leben am Ende nicht."]][day])
		"kind": await lines(id, [["Wir spielen Beerdigung. Du bist der, der *drinliegt*."], ["Hörst du sie auch singen? Unten im Gully?"], ["Till sagt nix mehr." if not G.cf("till_ok") else "Till und ich gehen in den Dom. Da ist es am höchsten."]][day])
		"bettler":
			var r := await ask(id, "Einen Groschen für einen, den es *nicht gibt*? Ich zahle mit Wissen." if day < 2 else "Behalt dein Geld. Heute nimmt es keiner mehr. Frag mich so.", ["Geben" if day < 2 else "Fragen", "Weitergehen"])
			if r == 0:
				if day < 2 and G.c["coins"] < 1: await lines(id, ["Nicht mal du hast einen. Dann sind wir schon zwei, die es nicht gibt."])
				else:
					if day < 2: G.coins(-1)
					var tips := ["Wer ein Lied *rückwärts* läutet, den hört die Zeit auch. Nur zäher. Probier es mit dem der Umkehr.", "Der Totengräber zeigt sich nur *nachts* an seinem eigenen Grab, im Osten.", "Der Fischer Enno fährt heut Nacht hinaus. *Ab morgen* liegt er am Strand. So ist das jedes Mal.", "Das Kerzengesicht zeigt Truhen, die sich schämen. Eine steht hier, *hinter dem Dom*.", "Wer ein Rohr dreht, wo Ertrunkene beten, dem gehorcht das Wasser."]
					if day == 2: tips = ["Du trägst eine Maske, die du nicht siehst. Drei Leute haben sie sterben lassen, damit die Glocken klingen. *Drei stehen im Lied. Vier waren es.*"]
					await lines(id, [tips[randi() % tips.size()]])

func _ursel(day: int) -> void:
	if not G.has("bell"):
		await lines("ursel", ["Du bist wieder aufgewacht, *Läuter*. Gut. Hör zu.", "In *drei Nächten* verschluckt die schwarze Flut unsere Stadt. Nur die *drei Glocken* halten sie auf, und auf jeder sitzt ein Wächter.", "Nimm die Handglocke. Sie kann zwei Lieder."])
		await give("bell")
		await learn("umkehr")
		await learn("geleit")
		await lines("ursel", ["Das eine dreht die *Zeit zurück*, das andere *erlöst Geister*. Drei Geister warten auf dich. Jeder gibt dir eine *Maske*, und jede Maske öffnet den Weg zu einer Glocke.", "Fang bei *Ilse* an, im Moor hinter dem *Westtor*. Aber nimm erst die *Klinge* aus der Truhe da links.", "Folge dem *blauen Irrlicht*, es fliegt dir voraus. Weißt du nicht weiter, frag es: *%s*." % Quest.k("hint")])
		G.setp("start")
		return
	if G.bells() >= 3:
		await lines("ursel", ["Alle drei. Ich hör sie bis in die Zähne.", "Geh in der *dritten Nacht, nach Mitternacht*, in den Dom vor den Altar. Läute die *Dreinacht*. Was dann aufgeht, hättest du nie sehen sollen."])
		return
	var hint := "Im *Moor im Westen* hängt Ilse. Läute ihr das Geleit."
	if G.mask("rabe") and not G.bell("rabe"): hint = "Mit Ilses Maske kommst du über den *Abgrund ganz im Westen* des Moors, zum Horst."
	elif G.bell("rabe") and not G.mask("stein"): hint = "Im *Osten*, auf dem Gottesacker, geht *nachts* der Totengräber um."
	elif G.mask("stein") and not G.bell("knochen"): hint = "Bartels Fäuste brechen die Felsen vor dem *Beinhaus* im Nordosten des Steinbruchs."
	elif G.bell("knochen") and not G.mask("tiefe"): hint = "Der Fischer *Enno* fährt in der ersten Nacht hinaus. *Ab dem zweiten Tag* findest du, was übrig ist, an der Küste im Süden."
	elif G.mask("tiefe") and not G.bell("tiefe"): hint = "Die *versunkene Kapelle* steht draußen vor der Küste. Nur ein Ertrunkener kommt hin."
	var mood: String = ["Der erste Tag riecht immer nach Regen, der noch nicht fällt.", "Es regnet. Dann ist es der zweite Tag. Ich zähle sie an den Eimern.", "Heute Nacht also. Wieder. Vergiss nicht umzukehren, *bevor es sechs schlägt*."][day]
	await lines("ursel", [mood, hint])

func _agnes(day: int) -> void:
	if G.mask("kerze"):
		await lines("agnes", ["Wachs vergisst nichts. Es wird nur weich. Gib auf dich acht, du *mit dem Gesicht*."])
	elif G.cf("till_ok"):
		await lines("agnes", ["Er ist wieder da. Er hat nichts gesagt, nur *gelacht*. Zwei Jahre hat er nicht gelacht.", "Ich hab das hier aus dem Wachs gegossen, das neben seinem Bett stand. Es soll *dir* leuchten."])
		await give("mask_kerze")
	elif day == 0:
		await lines("agnes", ["Kerzen? Nimm. Morgen kauft sie doch keiner mehr.", "Mein *Till* schleicht sich abends raus. Man erzählt von einem Mann mit einem *Sack*, unten am Hafen, *gegen zehn*.", "Wenn du ihn siehst: Er soll heimkommen."])
	else:
		await lines("agnes", ["Sein Bett ist kalt. *Eine Nacht*. Nur eine Nacht hab ich nicht gelauscht.", "Ich zünd jede Stunde eine an. Bis keine mehr da ist."])

func _doktor(day: int) -> void:
	if G.pf("doktor_ok"):
		var r := await ask("doktor", "Mein Gegenmittel wirkt. Leider auch auf die Laune. Einen Trank? Du bekommst *einen pro Umlauf*, gratis.", ["Nehmen", "Nein"])
		if r == 0:
			if G.cf("dok_trank"): await lines("doktor", ["Einen, sagte ich. Gier ist auch eine Krankheit."])
			else:
				G.setc("dok_trank")
				await give("potion")
	elif G.cf("root"):
		await lines("doktor", ["Eine *Moorwurzel*! Halt sie fest, sie beißt.", "Das reicht für alle, die noch husten können. Hier. Das lag im letzten Patienten. Er braucht es nicht mehr."])
		G.setp("doktor_ok")
		G.setc("root", false)
		await give("shard")
	else:
		await lines("doktor", ["Husten Sie. Nein? Dann sind Sie gesund oder *tot*. Beides hält mich nur auf.", "Mir fehlt eine *Moorwurzel*. Sie wächst auf einer Insel im Norden des Galgenmoors, da kommt nur ein *Vogel* hin." if day < 2 else "Zu spät für Medizin. Aber bringen Sie mir trotzdem eine *Moorwurzel*. Aus Prinzip."])

func _bank() -> void:
	var r := await ask("adele", "Das *Schuldbuch* vergisst nicht, auch wenn die Tage sich vergessen. Bei uns liegen *%d* Groschen auf deinen Namen." % G.p["bank"], ["Einzahlen", "Abheben", "Gehen"])
	if r == 0:
		if G.c["coins"] <= 0: await lines("adele", ["Leere Hände darf man falten, nicht einzahlen."]); return
		var q := await ask("adele", "Wie viel soll die Flut nicht bekommen?", ["10", "50", "Alles"])
		var n := mini(G.c["coins"], [10, 50, 999][q])
		G.coins(-n)
		G.p["bank"] += n
		Snd.sfx("muenze")
		await lines("adele", ["*%d* Groschen, mit roter Tinte vermerkt. Insgesamt *%d*." % [n, G.p["bank"]]])
		if G.p["bank"] >= 200 and not G.pf("bank200"):
			G.setp("bank200")
			await lines("adele", ["Zweihundert. So viel Vertrauen hatte seit dem letzten Bischof niemand. Nimm das. *Es schlug einmal in ihm.*"])
			await give("shard")
	elif r == 1:
		if G.p["bank"] <= 0: await lines("adele", ["Da steht nur dein Name. Und der ist *durchgestrichen*. Seltsam."]); return
		var q := await ask("adele", "Wie viel?", ["10", "50", "Alles"])
		var n: int = mini(mini(G.p["bank"], [10, 50, 999][q]), 200 - G.c["coins"])
		G.coins(n)
		G.p["bank"] -= n
		Snd.sfx("muenze")
	G.save()

func _konrad(day: int) -> void:
	if G.cf("brief_ok"):
		await lines("konrad", ["Sie hat ihn gelesen? Und sie hat *nicht gelacht*?", "Dann halt ich das Tor bis zuletzt. Jetzt lohnt es sich."])
	elif G.cf("letter"):
		await lines("konrad", ["*Marthe*. Am Markt, der rote Stand. Bitte. Ich trau mich ins Moor, aber nicht dahin."])
	else:
		var r := await ask("konrad", ["Halt. Dahinter liegt der *Gottesacker*. Nachts steht da mehr auf, als wir begraben haben. … Sag, könntest du etwas überbringen?", "Die Toten klopfen von *innen* ans Tor. Höflich. Drei Mal. Könntest du was überbringen, ehe ich aufmache?", "Alle weg. Ich bleib. Wer soll sonst zumachen? Nimm wenigstens *den Brief* mit."][day], ["Brief nehmen", "Nein"])
		if r == 0: await give("letter")
		else: await lines("konrad", ["Hätt ich auch nicht gemacht."])

func _marthe(day: int) -> void:
	if G.cf("letter") and not G.cf("brief_ok"):
		G.setc("letter", false)
		G.setc("brief_ok")
		await lines("marthe", ["Von Konrad? Er schreibt, er steht am Tor, damit *ich* schlafen kann. Seit vier Jahren. Dieser Esel.", "Ich geh heut Abend zu ihm. Flut hin oder her."])
		if not G.mask("hetz"):
			await lines("marthe", ["Das gehörte meinem Bruder. Er war der schnellste Läufer der Stadt. *Fast* schnell genug."])
			await give("mask_hetz")
		else:
			await lines("marthe", ["Hier, für den Weg."])
			await give("coin20")
	elif G.cf("brief_ok"): await lines("marthe", ["Rüben im Angebot. Und ein *Lächeln*, heute mal umsonst."])
	else: await lines("marthe", [["Rüben, Rüben, noch mal Rüben. Etwas anderes wächst nicht, seit der Boden so *schmatzt*."], ["Nass, aber essbar. Wie die meisten hier."], ["Ich verkauf noch bis zum Schluss. Was soll ich sonst mit meinen Händen."]][day])

func _veit(day: int) -> void:
	if G.mask("toten"):
		await lines("veit", ["Sie steht dir. *Zu* gut."])
		return
	var r := await ask("veit", "Ich häng nur, was man mir bringt. Das Mädchen im Moor hatte *Briefe* dabei, mehr nicht. Ich seh sie jede Nacht. … Ich verkauf mein *Totengesicht*. Achtzig Groschen. Dann muss ich es nicht mehr tragen.", ["Kaufen (80)", "Nein"])
	if r == 0:
		if G.c["coins"] < 80: await lines("veit", ["Das reicht nicht. Die *Schuldkapelle* hebt Münzen auf, auch über die Flut hinweg. Komm wieder. Du kommst ja immer wieder."])
		else:
			G.coins(-80)
			await give("mask_toten")

func _ruprecht(day: int) -> void:
	if not G.song("sprung"):
		await lines("ruprecht", ["Hört, ihr Leut, und lasst euch sagen: Die Uhr hat *zu oft* geschlagen.", "Ich lauf seit dreißig Jahren durch die Nacht. Weißt du, wie man sie kürzer macht? Man *summt*."])
		await learn("sprung")
		await lines("ruprecht", ["Bis Morgen, bis Abend. Ein Schritt. Aber die Stunden dazwischen, die *siehst du nie wieder*."])
	else: await lines("ruprecht", [["Nachts geht im Osten *Bartel* um, der Totengräber. Hat sich selbst zugeschaufelt. Gründlicher Mann."], ["Das Wasser steht auf dem Kai. Es *folgt* der Laterne. Schau."], ["Heut schlag ich nur noch zwölf Mal. Dann häng ich die Lampe an den Nagel. Soll *die Flut* weiterzählen."]][day])

func _kuester(day: int) -> void:
	var six := true
	for m: String in ["rabe", "stein", "tiefe", "kerze", "hetz", "toten"]:
		if not G.mask(m): six = false
	if G.mask("zwoelf"):
		await lines("kuester", ["Setz sie auf, wenn *sie* dich ansieht. Dann sieht sie, was sie uns gekostet hat."])
	elif six:
		await lines("kuester", ["Sechs Gesichter trägst du mit dir. Du suchst das *siebte*.", "Vier wurden der Flut gegeben. Die Botin. Der Gräber. Der Fischer. Und ein *Kind aus dem Glockenturm*, das die Seile hielt. Ich hab die Tür zugemacht.", "Seither läute ich nicht mehr. Seither wachst du auf. Nimm. *Es ist deins.*"])
		await give("mask_zwoelf")
	elif G.midnight3():
		await lines("kuester", ["Zwölf vorbei. Wenn du die *drei Glocken* hast, läute vor dem Altar. Wenn nicht, dann kehr um, *Kind*."])
	else:
		await lines("kuester", [["Der Dom steht am höchsten Punkt. Das heißt nur, dass man hier *zuletzt* ertrinkt.", "Drei Gesichter sind in die Glocken gegossen. Im Lied stehen drei. *Das Lied lügt.*"], ["Sie kommen beten, jetzt, wo der Hafen fort ist. Ich zünde an, was brennt."], ["Heute Nacht öffnet sich der Boden vor dem Altar. *Nach Mitternacht.* Sie will hören, ob noch jemand läutet."]][day])

func _shop() -> void:
	var o: Array = []
	var a: Array = []
	if G.has("bow"): o.append("10 Pfeile (15)"); a.append(["arrows", 15])
	if G.has("bomb"): o.append("5 Pechbomben (20)"); a.append(["bombs", 20])
	o.append("Roter Trank (30)"); a.append(["potion", 30])
	o.append("Gehen")
	var r := await ask("jost", ["Alles muss raus! Wörtlich! In drei Tagen ist *ich* auch raus!", "Leicht feuchte Ware, schwer reduziert. Gelogen, selber Preis.", "Letzter Tag, selbe Preise. Prinzipien hat man oder man hat sie nicht."][G.day()], o)
	if r >= a.size(): return
	if G.c["coins"] < a[r][1]:
		Snd.sfx("nein")
		await lines("jost", ["Mit *Reue* kann man hier nicht zahlen. Schlag Büsche und Töpfe, da liegt immer was."])
		return
	G.coins(-a[r][1])
	await give(a[r][0])

# ------------------------------------------------------------------ Schrein, Szenen
func shrine(q: Prop) -> void:
	var nu := not (G.p["shrines"] as Dictionary).has(w.map_id)
	G.p["shrines"][w.map_id] = [q.position.x, q.position.y + 14, w.map.title]
	Snd.sfx("herz")
	G.heal(4)
	w.bits(q.position + Vector2(0, -20), Color(1, 0.75, 0.4), 12, 50)
	G.save()
	if nu:
		await lines("", ["Die Kerzen flammen auf, als hätten sie *auf dich gewartet*. Der Schrein merkt sich dein Gesicht."])
		if not G.song("kraehen"):
			await lines("", ["Auf dem Sims sitzt eine Krähe und klopft einen Takt. Du kennst ihn. *Woher?*"])
			await learn("kraehen")
	else: toast("Gespeichert. Die Kerzen wärmen dich.")

func run(id: String) -> void:
	match id:
		"till":
			G.setc("till_ok")
			for n in w.npcs:
				if n.id == "till": n.here = true
			G.frozen += 1
			Snd.jingle("j_raetsel", 1.6)
			G.frozen -= 1
			await lines("till", ["Da war gar kein Kätzchen drin. Da waren *Schuhe* drin. Ganz kleine.", "Ich geh jetzt heim. *Sag Mama nicht, dass ich geweint hab.*"])
		"sack_ruf":
			toast("Ein Kind ruft am Hafen.")
			Snd.sfx("geist", -2)
		"moor_in":
			G.setp("moor1")
			await lines("", ["Das *Galgenmoor*. Etwas pendelt im Nebel, sehr langsam, sehr gleichmäßig."])
		"bruch_in":
			G.setp("bruch1")
			await lines("", ["Der *Gottesacker*. Die Gräber sind frisch. Manche sind von *unten* offen."])
		"kueste_in":
			G.setp("kueste1")
			await lines("", ["Die Küste. Das Meer atmet ein und hört nicht auf."])
		"abgrund": 
			if not G.mask("rabe"): await lines("", ["Zu weit zum Springen. *Ein Vogel müsste man sein.*"])
			else: toast("Rabenmaske (1), dann Fähigkeit halten")

func boss_intro(b: Boss) -> void:
	if b.awake or G.frozen > 0: return
	G.frozen += 1
	b.awake = true
	Snd.music("")
	await get_tree().create_timer(0.5 if not G.auto else 0.05).timeout
	b.awake = false
	get_tree().call_group("hud", "bosscard", Boss.NAME[b.type])
	b.wake()
	await get_tree().create_timer(1.8 if not G.auto else 0.05).timeout
	G.frozen -= 1
	if not G.pf("bt_" + b.type):
		G.setp("bt_" + b.type)
		toast({"rabe": "Lock sie gegen eine Säule.", "knochen": "Der Rippenpanzer muss brechen: Stampfen oder Bomben.", "tiefe": "Triff ihre Laterne, dann das Fleisch.", "mutter": "Erst die Hände. Dann die Glocke in ihrem Rachen."}[b.type])

func boss_dead(b: Boss) -> void:
	G.frozen += 1
	Snd.music("")
	Snd.sfx("bruell", 3)
	for e in w.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	w.enemies.clear()
	for i in 9:
		w.fx("fx_boom", b.center() + Vector2(randf_range(-34, 34), randf_range(-20, 30)), 4, 12, 20)
		Snd.sfx("explosion", -6)
		w.shake = 5.0
		w.flash = 0.2
		await get_tree().create_timer(0.24 if not G.auto else 0.01).timeout
	w.bits(b.center(), Color(0.4, 0.4, 0.5), 60, 180)
	var type := b.type
	for h in b.hands: h.queue_free()
	b.queue_free()
	w.boss = null
	get_tree().call_group("hud", "bossbar", null)
	if G.form == "zwoelf": w.pl.set_form("", true)
	G.frozen -= 1
	if type == "mutter":
		await ending()
		return
	var c := w.room.get_center()
	if type == "tiefe": c = Vector2(w.map.get_meta("bx", c.x), w.map.get_meta("by", c.y))
	var q := Prop.new()
	q.kind = "bell"
	q.d = {"bell": type}
	q.uid = "bell_" + type
	q.position = c + Vector2(0, -6)
	w.ents.add_child(q)
	q.setup()
	w.props.append(q)
	w.things.append(q)
	w.fx("fx_puff", q.position + Vector2(0, -10), 4)
	var h := Prop.new()
	h.kind = "pickup"
	h.obj = "i_heartc"
	h.d = {"item": "heartc", "perm": true}
	h.uid = "hc_" + type
	h.position = c + Vector2(34, 6)
	w.ents.add_child(h)
	h.setup()
	if h.dead: h.queue_free()
	else: w.props.append(h)
	w._music()
	toast("Die Glocke ist frei. Berühre sie.")

func boss_bell(q: Prop) -> void:
	var k: String = q.d["bell"]
	if G.bell(k): return
	G.frozen += 1
	G.p["bells"][k] = 1
	Snd.music("")
	Snd.jingle("j_glocke", 9.0)
	w.flash = 0.9
	w.shake = 6.0
	q.swap("bell")
	await get_tree().create_timer(2.5 if not G.auto else 0.02).timeout
	G.frozen -= 1
	await lines({"rabe": "ilse", "knochen": "bartel", "tiefe": "enno_g"}[k], {
		"rabe": ["Hörst du? So klang ich, als ich noch *lief*.", "Sie haben uns nicht bestraft. Sie haben uns *gebraucht*. Eine Glocke will einen Atem, ehe sie singt.", "Geh nach *Osten*. Der alte Gräber weiß, wie viele es waren."],
		"knochen": ["Schwer war sie. Schwerer als jeder Sarg. Jetzt trägt sie sich *selbst*.", "Ich hab drei Gruben gegraben für die drei im Lied. Und dann noch eine *kleine*. Die steht in keinem Buch.", "Such den Fischer. Süden. *Nach der ersten Nacht.*"],
		"tiefe": ["Ah. Da ist er ja. Der *Heimweg*.", "Unter der Stadt sitzt sie, die Mutter der Flut. Man hat ihr Kinder versprochen, damit sie schläft. Jetzt ist sie *wach und zählt nach*."]}[k])
	if G.bells() >= 3:
		await lines("", ["Drei Töne hängen in der Luft und finden sich. Ein Lied, das du *schon immer* kanntest."])
		await learn("dreinacht")
		await lines("", ["In der *dritten Nacht, nach Mitternacht*, vor dem Altar im Dom."])
	G.save()
	var ex: Array = w.map.get_meta("exit", ["turm", 128.0, 120.0])
	await w.warp(ex[0], Vector2(ex[1], ex[2]))

# ------------------------------------------------------------------ Lieder
func play_song(k: String) -> void:
	match k:
		"umkehr":
			var r := await ask("", "Zurück zum Morgen des *ersten Tages*? Münzen und Vorräte gehen verloren, Masken, Lieder und Glocken bleiben.", ["Umkehren", "Noch nicht"])
			if r == 0: await rewind()
		"zaeh":
			G.c["slow"] = not G.c["slow"]
			G.p["songs"]["zaeh"] = 1
			G.changed.emit()
			toast("Die Stunden werden zäh." if G.c["slow"] else "Die Zeit läuft wieder.")
			Snd.sfx("turmglocke", -4)
		"sprung":
			if w.map_id == "schlund" or (w.boss and is_instance_valid(w.boss) and w.boss.awake): toast("Hier vergeht keine Zeit."); return
			var h := G.hour()
			var to_n := h >= 6.0 and h < 18.0
			if G.day() == 2 and not to_n: 
				if G.t() < G.DAY * 2 + 1080:
					var q := await ask("", "Bis *Mitternacht* springen?", ["Ja", "Nein"])
					if q == 0: await _jump(G.DAY * 2 + 1080.0)
				else: toast("Danach kommt nichts mehr.")
				return
			var r := await ask("", "Bis zur *%s* springen?" % ("Abenddämmerung" if to_n else "nächsten Morgenstunde"), ["Ja", "Nein"])
			if r == 0: await _jump((floorf(G.t() / 720.0) + 1.0) * 720.0)
		"geleit":
			var g: Npc = null
			for n in w.npcs:
				if is_instance_valid(n) and n.ghost and n.here and n.position.distance_to(w.pl.position) < 72.0: g = n
			if g == null: toast("Der Klang findet niemanden, der ihn braucht."); return
			await soothe(g)
		"kraehen": await crow()
		"dreinacht":
			if w.map_id == "dom" and G.midnight3() and G.bells() >= 3: await descend()
			elif w.map_id == "dom": toast("Noch schläft der Boden. Dritte Nacht, nach Mitternacht.")
			else: toast("Vor dem Altar im Dom.")

func _jump(t: float) -> void:
	G.frozen += 1
	await G.M.fade(1.0, 0.5)
	G.c["t"] = t + 0.5
	Snd.sfx("turmglocke")
	w.load_map(w.map_id, w.pl.position)
	if w.ground(w.pl.position) in [2, 3]: w.pl._strand()
	G.save()
	get_tree().call_group("hud", "card")
	await G.M.fade(0.0, 0.7)
	G.frozen -= 1

func soothe(g: Npc) -> void:
	G.frozen += 1
	Snd.music("")
	Snd.jingle("geleit", 20.0 if not G.auto else 0.1)
	await G.M.vision(g.id)
	G.frozen -= 1
	G.setc("ruhe_" + g.id)
	var id := g.id
	w.npcs.erase(g)
	w.things.erase(g)
	w.bits(g.position + Vector2(0, -10), Color(0.6, 0.85, 1.0), 30, 60)
	g.queue_free()
	var item: String = {"ilse": "mask_rabe", "bartel": "mask_stein", "enno_g": "mask_tiefe", "braut": "shard"}[id]
	if id == "braut":
		if G.pf("braut"): item = "coin20"
		G.setp("braut")
	if item.begins_with("mask_") and G.mask(item.substr(5)): await lines("", ["Der Geist nickt dir zu. Ihr kennt euch *schon lange*."])
	else: await give(item)
	w._music()
	G.save()

func crow() -> void:
	var ks: Array = (G.p["shrines"] as Dictionary).keys()
	if w.boss and is_instance_valid(w.boss) and w.boss.awake or w.map_id == "schlund": toast("Keine Krähe wagt sich hierher."); return
	if ks.is_empty(): toast("Du kennst noch keinen Schrein."); return
	var o: Array = []
	for k: String in ks: o.append(G.p["shrines"][k][2])
	o.append("Bleiben")
	var r := await ask("", "Schwarze Flügel verdunkeln dich. *Wohin?*", o)
	if r >= ks.size(): return
	Snd.sfx("kraehe")
	var e: Array = G.p["shrines"][ks[r]]
	await w.warp(ks[r], Vector2(e[0], e[1]), Vector2.DOWN, "gleiten")

func rewind(forced := false) -> void:
	G.frozen += 1
	Snd.music("")
	Snd.sfx("turmglocke", 2)
	await G.M.rewind_fx()
	G.p["loops"] += 1
	G.reset_cycle()
	G.form = ""
	G.hp = G.p["maxhp"]
	var tx := ["Du wachst auf. Du wachst *immer* auf."]
	if G.p["loops"] == 1: tx = ["Der Morgen des ersten Tages. *Wieder.*", "Alle Menschen haben vergessen, was du für sie getan hast. *Du nicht.*"]
	w.load_map("stadt", Vector2(w_spawn().x, w_spawn().y))
	G.save()
	G.frozen -= 1
	await G.M.fade(0.0, 0.8)
	get_tree().call_group("hud", "card")
	if forced or G.p["loops"] == 1: await lines("", tx)

func w_spawn() -> Vector2: return Vector2(20.5 * 16, 17.2 * 16)

func doom() -> void:
	if G.frozen > 0: return
	G.frozen += 1
	Snd.music("")
	Snd.sfx("grollen", 4)
	Snd.sfx("flut", 4)
	await G.M.doom_fx()
	G.frozen -= 1
	await rewind(true)

func died() -> void:
	G.frozen += 1
	Snd.music("")
	Snd.jingle("j_tod", 5.0)
	await get_tree().create_timer(1.2 if not G.auto else 0.02).timeout
	await G.M.fade(1.0, 0.8)
	G.frozen -= 1
	if w.map_id != "schlund": G.c["t"] = minf(G.END - 5, G.t() + 120.0)
	G.hp = maxi(6, int(G.p["maxhp"] / 2.0))
	G.form = ""
	G.changed.emit()
	await lines("", ["*Noch nicht.* Der Tod reicht dich zurück. Er kostet dich zwei Stunden." if w.map_id != "schlund" else "*Noch nicht.* Hier unten zählt niemand die Stunden."])
	var en: Array = w.map.get_meta("entry", [w.pl.safe.x, w.pl.safe.y])
	w.load_map(w.map_id, Vector2(en[0], en[1]), Vector2.UP)
	if w.ground(w.pl.position) in [2, 3]: w.pl._strand()
	G.save()
	await G.M.fade(0.0, 0.5)

# ------------------------------------------------------------------ Finale
func descend() -> void:
	G.frozen += 1
	Snd.music("")
	Snd.jingle("j_glocke", 9.0)
	w.shake = 8.0
	Snd.sfx("grollen", 3)
	w.flash = 0.8
	await get_tree().create_timer(3.0 if not G.auto else 0.02).timeout
	G.frozen -= 1
	await lines("kuester", ["Sie hat dich *gehört*."])
	G.p["shrines"].erase("schlund")
	await w.warp("schlund", Vector2(13 * 16, 17 * 16), Vector2.UP, "stampf")

func ending() -> void:
	G.p["won"] = true
	G.frozen += 1
	await G.M.ending()
	G.frozen -= 1
