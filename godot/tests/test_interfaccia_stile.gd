extends Node
## Le tre mani, uno stile solo (build di stupore, interfaccia 6). Apre ogni schermata in italiano e in inglese a 16:9,
## 16:10, 4:3 e 21:9 e controlla ogni parola che si vede: solo Oswald e Barlow, mai sotto i 18 px, mai fuori dallo schermo,
## nessuna parentesi quadra né «provvisorio», ogni voce raggiungibile col suo nome. Poi i componenti: il disegno che si
## traccia, il suono della scelta che si sposta, l'ottone che diventa rosso col blackout, il file del tema uguale al codice.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_interfaccia_stile.gd

const MISURE := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1024, 768), Vector2i(1720, 720)]

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
		print("  KO    ", cosa)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	await _frames(3)
	var schermate := {
		"opzioni": func(): return load("res://addons/grafica/menu_opzioni.tscn").instantiate(),
		"comandi": func(): return load("res://scenes/ui/comandi.tscn").instantiate(),
		"album": func(): return load("res://scenes/ui/album_polaroid.tscn").instantiate(),
		"domanda": func(): return load("res://scripts/ui/menu/domanda_menu.gd").new("Ricominciare da capo?", "Il salvataggio di prima si perde."),
		"calibrazione": func(): return CalibrazioneLuminosita.new(),
	}
	for lingua in ["it", "en"]:
		TranslationServer.set_locale(lingua)
		for misura in MISURE:
			get_tree().root.size = misura
			await _frames(2)
			for nome in schermate:
				var n: Node = (schermate[nome] as Callable).call()
				add_child(n)
				await _frames(3)
				var tabs := n.find_children("*", "TabContainer", true, false)
				if tabs.is_empty():
					_guarda(n, "%s %s %s" % [nome, lingua, misura])
				else:
					var tc := tabs[0] as TabContainer
					for i in tc.get_tab_count():
						tc.current_tab = i
						await _frames(2)
						_guarda(n, "%s/%s %s %s" % [nome, tc.get_tab_title(i), lingua, misura])
				n.queue_free()
				await _frames(1)
			Game.set_paused(true)
			await _frames(3)
			_guarda(Game.get_node(^"PauseOverlay"), "pausa %s %s" % [lingua, misura])
			Game.set_paused(false)
	TranslationServer.set_locale("it")
	await _componenti()
	_tema()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _guarda(radice: Node, dove: String) -> void:
	var schermo := get_tree().root.get_visible_rect().grow(1.0)
	for n in radice.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or not (c is Label or c is Button):
			continue
		var testo := String(c.get(&"text"))
		if testo.strip_edges() == "":
			continue
		var f := c.get_theme_font(&"font")
		while f is FontVariation:
			f = (f as FontVariation).base_font
		check(f == TreMani.OSWALD or f == TreMani.BARLOW or f == TreMani.BARLOW_FORTE, "%s: «%s» in un font che non è nostro (%s)" % [dove, testo, f])
		check(c.get_theme_font_size(&"font_size") >= TreMani.MINIMO, "%s: «%s» a %d px" % [dove, testo, c.get_theme_font_size(&"font_size")])
		check(not testo.contains("[") and not testo.to_lower().contains("provvisori"), "%s: «%s» è una nota di cantiere" % [dove, testo])
		# (dentro uno scorrimento quello che sporge si raggiunge scorrendo)
		var s := c.get_parent()
		while s and s != radice and not (s is ScrollContainer):
			s = s.get_parent()
		if not (s is ScrollContainer):
			check(schermo.encloses(c.get_global_rect()), "%s: «%s» esce dallo schermo %s" % [dove, testo, c.get_global_rect()])


func _componenti() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	for nome in ["prendere", "aprire", "guarda", "corri", "salvato", "freccia_suono", "cerotto"]:
		check(DisegnoPastello.esiste(nome) and ResourceLoader.exists("res://assets/ui/icone/vivi/%s_tempo.png" % nome), "%s ha le sue tre mani" % nome)
	var d := DisegnoPastello.nuovo("corri", 120)
	add_child(d)
	d.traccia(0.35)
	check(d.quanto_tracciato() < 0.05, "il disegno nasce da niente")
	await _frames(10)
	var a := d.quanto_tracciato()
	check(a > 0.2 and a < 0.8, "a metà strada è a metà (%.2f)" % a)
	await _frames(16)
	check(d.quanto_tracciato() > 0.99, "in 0,35 s è finito")
	d.cancella(0.1, true)
	await _frames(12)
	check(not is_instance_valid(d), "cancellato, si toglie")

	var suoni: Array[StringName] = []
	var col := VBoxContainer.new()
	add_child(col)
	var voci := []
	for t in ["Uno", "Due", "Tre"]:
		var b := StileMenu.voce(t)
		col.add_child(b)
		voci.append(b)
	StileMenu.collega_voci(voci)
	voci[0].grab_focus()
	await _frames(6)
	var i := Game.get_node(^"Interfaccia")
	i.connect(&"scelta_spostata", func(): suoni.append(&"x"))
	var e := InputEventAction.new()
	e.action = &"ui_down"
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(6)
	check(voci[1].has_focus() and suoni.size() == 1, "con le frecce la scelta che si sposta suona")
	col.queue_free()

	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	check(TreMani.accento() == TreMani.ROSSO, "col blackout l'accento è rosso")
	check((ThemeDB.get_project_theme().get_stylebox("focus", "Button") as StyleBoxFlat).border_color.is_equal_approx(TreMani.ROSSO), "e lo è nel tema di tutto il gioco")
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	check(TreMani.accento() == TreMani.OTTONE, "prima del blackout è ottone")


func _tema() -> void:
	var f := ResourceLoader.load("res://ui/tema/tema.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as Theme
	var c := TreMani.tema()
	check(ProjectSettings.get_setting("gui/theme/custom") == "res://ui/tema/tema.tres", "il progetto usa il tema")
	check(f != null and f.default_font_size == c.default_font_size, "il file del tema c'è")
	for tipo in c.get_stylebox_type_list():
		for nome in c.get_stylebox_list(tipo):
			var a := f.get_stylebox(nome, tipo) as StyleBoxFlat
			var b := c.get_stylebox(nome, tipo) as StyleBoxFlat
			check(a != null and a.bg_color.is_equal_approx(b.bg_color) and a.border_color.is_equal_approx(b.border_color), "tema.tres è quello del codice (%s/%s): tools/genera_tema.gd" % [tipo, nome])
