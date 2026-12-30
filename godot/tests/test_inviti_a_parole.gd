extends Node
## L'interfaccia a parole, com'era prima della 0.6.0 (richiesta dell'autore, 26 dicembre: «terribile quella sorta di tutorial WASD con quell'omino
## stilizzato»): sotto il mirino «[E]  Raccogli», all'inizio e con lo zaino una riga di comandi, e nessun disegno a schermo. I tasti scritti sono
## quelli del dispositivo in uso.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_inviti_a_parole.gd

const CARTELLE := ["res://scripts", "res://scenes"]
const DISEGNI := ["res://assets/ui/icone", "res://assets/ui/cartelli"]

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok   " if c else "FALLITO", cosa])


func _tasto() -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = true
	return e


func _joy() -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	return e


func _run() -> void:
	Tasti.nota(_tasto())
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame

	print("1. Sotto il mirino")
	var cosa := Interactable.new()
	cosa.prompt = "Raccogli"
	add_child(cosa)
	hud.call(&"_on_target_changed", cosa)
	check(hud.invito() == "[E]  Raccogli", "con la tastiera: «%s»" % hud.invito())
	Tasti.nota(_joy())
	await get_tree().process_frame
	check(hud.invito() == "[X]  Raccogli", "preso in mano il joypad: «%s»" % hud.invito())
	Tasti.nota(_tasto())
	cosa.prompt = ""
	await get_tree().process_frame
	check(hud.invito() == "", "se non c'è niente da fare non c'è scritto niente")
	hud.call(&"_on_target_changed", null)
	await get_tree().process_frame
	check(hud.invito() == "", "via dal bersaglio: niente")
	var lettore := LettoreTessera.new()
	add_child(lettore)
	hud.call(&"_on_target_changed", lettore)
	check(hud.invito().ends_with(Lingua.t("Serve una keycard")), "senza tessera lo dice a parole: «%s»" % hud.invito())
	hud.call(&"_on_target_changed", null)

	print("2. Le righe dei comandi")
	hud.mostra_comandi()
	await get_tree().process_frame
	check(hud.riga_comandi() == "WASD muoviti · Maiusc corri · Ctrl abbassati · Spazio salta · E usa · Esc pausa", "tastiera: «%s»" % hud.riga_comandi())
	Tasti.nota(_joy())
	await get_tree().process_frame
	await get_tree().process_frame
	check(hud.riga_comandi() == "Levetta sinistra muoviti · L3 corri · B abbassati · A salta · X usa · Start pausa", "joypad: «%s»" % hud.riga_comandi())
	hud.mostra_comandi_zaino()
	await get_tree().process_frame
	check(hud.riga_comandi() == "LT: aspira l'acqua · RT: spruzza", "zaino, joypad: «%s»" % hud.riga_comandi())
	Tasti.nota(_tasto())
	await get_tree().process_frame
	await get_tree().process_frame
	check(hud.riga_comandi() == "Tasto destro: aspira l'acqua · Tasto sinistro: spruzza", "zaino, tastiera: «%s»" % hud.riga_comandi())

	print("3. Un comando che serve adesso, in una zona")
	hud.mostra_comando("%s: sdraiati", [&"crouch"])
	await get_tree().process_frame
	check(hud.riga_comandi() == "Ctrl: sdraiati", "tastiera: «%s»" % hud.riga_comandi())
	Tasti.nota(_joy())
	TranslationServer.set_locale("en")
	await get_tree().process_frame
	await get_tree().process_frame
	check(hud.riga_comandi() == "B: lie down", "joypad, in inglese: «%s»" % hud.riga_comandi())
	TranslationServer.set_locale("it")
	Tasti.nota(_tasto())

	print("4. Niente disegni, da nessuna parte")
	var immagini := hud.find_children("*", "TextureRect", true, false) + hud.find_children("*", "NinePatchRect", true, false)
	check(immagini.is_empty(), "nell'interfaccia non c'è nessuna immagine (%d)" % immagini.size())
	for d: String in DISEGNI:
		check(not DirAccess.dir_exists_absolute(d), "%s non c'è più" % d)
	var omini := PackedStringArray()
	for c: String in CARTELLE:
		_cerca(c, omini)
	check(omini.is_empty(), "nessuno chiede cartelli o disegnini (%s)" % ", ".join(omini))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _cerca(cartella: String, trovati: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var t := FileAccess.get_file_as_string(cartella.path_join(f))
			if t.contains("mostra_cartello") or t.contains("DisegniComandi") or t.contains("ui/cartelli/") or t.contains("ui/icone/"):
				trovati.append(f)
	for d in DirAccess.get_directories_at(cartella):
		_cerca(cartella.path_join(d), trovati)
