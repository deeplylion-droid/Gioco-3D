extends Node
## Test dei disegnini dei comandi (build 3 «Le finiture», voce 16; DisegniComandi e Hud):
## 1. ogni testo di prompt scritto negli script e nelle scene ha il suo disegno, e ogni disegno ha la sua immagine;
## 2. i casi che cambiano: le tre rotelle (testa, corpo, coda), la keycard che manca, il lettore aperto e il
##    negatoscopio senza radiografia (niente disegno);
## 3. nell'HUD il mirino si allarga in anello solo sopra una cosa usabile, il disegno compare col tasto, e col joypad
##    il tasto cambia (tondo, con la lettera del joypad).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_disegni_comandi.gd

const CARTELLE := ["res://scripts", "res://scenes"]

var _passed := 0
var _failed := 0


## Chi usa le cose, con o senza l'oggetto in tasca.
class Usatore extends Node:
	var tasca: Array[StringName] = []
	func has_item(id: StringName) -> bool:
		return id in tasca


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, what: String, extra: Variant = null) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		printerr("  FALLITO ", what, "" if extra == null else "  " + str(extra))


func _run() -> void:
	# (i cartelli e i messaggi della 0.6.1 ci sono ancora, con «Aiuti: tutti» e «Mirino: sempre»)
	Preferenze.imposta(&"aiuti", 2)
	Preferenze.imposta(&"mirino", 2)
	print("1. Ogni testo ha il suo disegno")
	var testi := {}
	_cerca_testi("res://scripts", testi)
	_cerca_testi("res://scenes", testi)
	check(testi.size() >= 7, "trovati i testi di prompt (%d)" % testi.size(), testi.keys())
	for t: String in testi:
		if t.begins_with("Gira la rotella"):
			continue   # le rotelle si riconoscono dalla cassaforte (sotto)
		var nome := String(DisegniComandi.GRUPPI.get(t, ""))
		check(nome != "", "«%s» ha un disegno (%s)" % [t, testi[t]])
	var nomi: Array = DisegniComandi.GRUPPI.values() + DisegniComandi.ROTELLE + ["manca_tessera", "tasto", "tasto_tondo", "mirino_anello"]
	for n: String in nomi:
		check(DisegniComandi.texture(n) != null, "l'immagine di %s c'è" % n)

	print("2. I casi che cambiano")
	var chi := Usatore.new()
	add_child(chi)
	for t: String in DisegniComandi.GRUPPI:
		var cosa := Interactable.new()
		cosa.prompt = t
		check(DisegniComandi.disegno(cosa, chi) == DisegniComandi.GRUPPI[t], "Interactable «%s»" % t)
		cosa.free()
	# la cassaforte vera, nell'albero (_ready: le rotelle sotto lo Sportello), col segnaposto e con lo sportello vero
	# dell'infermeria (prima il test metteva le rotelle figlie dirette e non vedeva il difetto del collaudo della 0.6.0)
	for vera in [false, true]:
		var cassa := CassaforteRotelle.new()
		if vera:
			cassa.mostra_segnaposto = false
			cassa.modello_sportello = load("res://assets/infermeria/sportello_cassaforte_N.glb")
			cassa.cifre_tex = load("res://assets/infermeria/texture/rotella_cifre.jpg")
		add_child(cassa)
		await get_tree().process_frame
		for i in 3:
			var r := cassa.rotella(i)
			var d := DisegniComandi.disegno(r, chi)
			check(r != null and r.get_parent() != cassa and d == DisegniComandi.ROTELLE[i],
					"cassaforte %s: rotella %d (sotto %s) → %s" % ["vera" if vera else "segnaposto", i + 1,
					r.get_parent().name if r else "-", DisegniComandi.ROTELLE[i]], d)
		# un'altra cosa da usare sotto la cassaforte (una da prendere dentro lo sportello) non è una rotella
		var dentro := Interactable.new()
		dentro.name = "Rotella9"
		dentro.prompt = "Raccogli"
		cassa.rotella(0).get_parent().add_child(dentro)
		check(DisegniComandi.disegno(dentro, chi) == "prendere", "cassaforte %s: una cosa da prendere sotto lo Sportello → prendere" %
				("vera" if vera else "segnaposto"), DisegniComandi.disegno(dentro, chi))
		cassa.queue_free()
		await get_tree().process_frame
	var lettore := LettoreTessera.new()
	check(DisegniComandi.disegno(lettore, chi) == "manca_tessera", "lettore senza keycard → manca_tessera",
			DisegniComandi.disegno(lettore, chi))
	chi.tasca.append(lettore.oggetto)
	check(DisegniComandi.disegno(lettore, chi) == "tessera", "lettore con la keycard → tessera")
	lettore.aperto = true
	check(DisegniComandi.disegno(lettore, chi) == "", "lettore aperto → niente")
	lettore.free()
	var nega := Negatoscopio.new()
	check(DisegniComandi.disegno(nega, chi) == "", "negatoscopio senza radiografia → niente")
	chi.tasca.append(nega.oggetto)
	check(DisegniComandi.disegno(nega, chi) == "appoggiare", "negatoscopio con la radiografia → appoggiare")
	nega.free()
	check(DisegniComandi.disegno(null, chi) == "", "niente bersaglio → niente")

	print("3. L'HUD: mirino, disegno e tasto")
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	var puntino: Control = hud.get(&"_puntino")
	var anello: Control = hud.get(&"_anello")
	check(puntino.visible and not anello.visible and hud.disegno_mostrato == "", "senza bersaglio: puntino, niente anello")
	var cosa := Interactable.new()
	cosa.prompt = "Raccogli"
	add_child(cosa)
	Tasti.nota(_tasto_tastiera())
	hud.call(&"_on_target_changed", cosa)
	check(anello.visible and not puntino.visible, "sopra una cosa usabile: anello")
	check(hud.disegno_mostrato == "prendere", "disegno prendere", hud.disegno_mostrato)
	var tastiera := hud.tasto_mostrato()
	check(tastiera == Tasti.etichetta(&"interact") and tastiera != "", "tasto della tastiera: %s" % tastiera)
	var tasto: TextureRect = hud.get(&"_tasto")
	check(tasto.texture == DisegniComandi.texture("tasto"), "tasto quadrato con la tastiera")
	check(InputMap.action_get_events(&"interact").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton),
			"«usa» ha il suo tasto del joypad")
	Tasti.nota(_joy())
	await get_tree().process_frame
	var joy := hud.tasto_mostrato()
	check(joy != tastiera and joy != "interact" and joy == Tasti.etichetta(&"interact"), "col joypad il tasto cambia: %s" % joy)
	check(tasto.texture == DisegniComandi.texture("tasto_tondo"), "tasto tondo col joypad")
	var frase_joy := Hud._tasto_in_frase(&"suck")
	Tasti.nota(_tasto_tastiera())
	var frase_tast := Hud._tasto_in_frase(&"suck")
	check(frase_tast == "il tasto destro" and frase_joy == "LT", "«aspira con …»: %s / %s" % [frase_tast, frase_joy])
	Tasti.nota(_tasto_tastiera())
	var lett := LettoreTessera.new()
	add_child(lett)
	hud.call(&"_on_target_changed", lett)
	check(hud.disegno_mostrato == "manca_tessera" and hud.tasto_mostrato() == "" and not (hud.get(&"_tasto") as Control).visible,
			"keycard che manca: il disegno senza tasto")
	lett.queue_free()
	var vuota := Interactable.new()
	vuota.prompt = ""
	add_child(vuota)
	hud.call(&"_on_target_changed", vuota)
	check(puntino.visible and not anello.visible and hud.tasto_mostrato() == "", "cosa senza niente da fare: puntino")
	hud.call(&"_on_target_changed", null)
	check(puntino.visible and not anello.visible, "via dal bersaglio: puntino")
	cosa.queue_free()
	vuota.queue_free()

	print("4. I cartelli d'aiuto a disegni")
	Tasti.nota(_tasto_tastiera())
	hud.mostra_cartello(Hud.CARTELLO_COMANDI, 5.0)
	await get_tree().process_frame
	var c := hud.cartello()
	check(c != null, "il cartello dei comandi si vede")
	var fila := c.get_node(^"Fila")
	check(fila.get_child_count() == 6, "sei disegni (cammina, corri, abbassati, salta, usa, pausa)", fila.get_child_count())
	for cella in fila.get_children():
		var img := cella.get_child(0) as TextureRect
		check(img.texture != null, "%s: il pittogramma c'è" % cella.name)
	var cammina := _scritta(fila.get_node(^"cammina"))
	var usa_t := _scritta(fila.get_node(^"usa"))
	check(cammina.count("/") == 3 and usa_t == Tasti.etichetta(&"interact"), "con la tastiera: %s, %s" % [cammina, usa_t])
	Tasti.nota(_joy())
	await get_tree().process_frame
	await get_tree().process_frame
	fila = hud.cartello().get_node(^"Fila")
	var usa_j := _scritta(fila.get_node(^"usa"))
	check(usa_j == Tasti.etichetta(&"interact") and usa_j != usa_t, "col joypad il cartello cambia tasto: %s" % usa_j)
	Tasti.nota(_tasto_tastiera())
	hud.mostra_cartello(Hud.CARTELLO_ZAINO, 5.0)
	await get_tree().process_frame
	fila = hud.cartello().get_node(^"Fila")
	check(fila.get_child_count() == 2 and _scritta(fila.get_node(^"aspira")) == "" and _scritta(fila.get_node(^"spruzza")) == "",
			"zaino con la tastiera: aspira e spruzza col disegno del mouse, senza scritte")
	Tasti.nota(_joy())
	hud.mostra_cartello(Hud.CARTELLO_ZAINO, 5.0)
	await get_tree().process_frame
	fila = hud.cartello().get_node(^"Fila")
	check(_scritta(fila.get_node(^"aspira")) == Tasti.etichetta(&"suck") and _scritta(fila.get_node(^"aspira")) != "",
			"zaino col joypad: %s / %s" % [_scritta(fila.get_node(^"aspira")), _scritta(fila.get_node(^"spruzza"))])
	Tasti.nota(_tasto_tastiera())
	hud.queue_free()

	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## I testi di prompt scritti a mano: `prompt = "..."` negli script e nelle scene.
func _cerca_testi(dir: String, out: Dictionary) -> void:
	var re := RegEx.create_from_string("\\bprompt\\s*=\\s*(?:tr\\()?\"([^\"]*)\"")
	for f in DirAccess.get_files_at(dir):
		if not (f.ends_with(".gd") or f.ends_with(".tscn")):
			continue
		var p := dir.path_join(f)
		for m in re.search_all(FileAccess.get_file_as_string(p)):
			var t := m.get_string(1)
			if t != "":
				out[t] = p.get_file()
	for d in DirAccess.get_directories_at(dir):
		_cerca_testi(dir.path_join(d), out)


func _tasto_tastiera() -> InputEvent:
	var k := InputEventKey.new()
	k.keycode = KEY_E
	k.pressed = true
	return k


func _joy() -> InputEvent:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	b.pressed = true
	return b


## La scritta nel tasto di una cella del cartello ("" se c'è il disegno del mouse).
func _scritta(cella: Node) -> String:
	for n in cella.find_children("*", "Label", true, false):
		return (n as Label).text
	return ""
