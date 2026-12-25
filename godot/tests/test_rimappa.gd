extends Node
## I tasti da cambiare e le comodità (interfaccia, punto 9): si assegna, si scambia, si salva, si riapre, e i disegni dicono il
## tasto giusto; «scatta» al posto di «tieni»; i cursori arrivano a testa, mani, nave.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_rimappa.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tasto(codice: Key, giu: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codice
	e.keycode = codice
	e.pressed = giu
	Input.parse_input_event(e)
	await _frames(2)


func _evento(codice: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = codice
	return e


func _run() -> void:
	Game.pause_on_focus_loss = false
	print("1. Assegnare e scambiare")
	check(Rimappa.assegna(&"jump", _evento(KEY_G)) == &"", "un tasto libero si prende e basta")
	check(Rimappa.scritto(Rimappa.evento(&"jump", false)) == "k:%d" % KEY_G, "saltare adesso è G")
	check(Rimappa.scritto(Rimappa.evento(&"jump", true)) == "j:0", "il tasto del joypad non è cambiato")
	check(Rimappa.assegna(&"jump", _evento(KEY_E)) == &"interact", "E era di «usare»: si scambiano")
	check(Rimappa.scritto(Rimappa.evento(&"interact", false)) == "k:%d" % KEY_G, "usare adesso è G")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_XBUTTON1
	Rimappa.assegna(&"copri", m)
	var a := InputEventJoypadMotion.new()
	a.axis = JOY_AXIS_TRIGGER_LEFT
	a.axis_value = 1.0
	check(Rimappa.assegna(&"spray", a) == &"suck", "i due grilletti si scambiano")
	check(not Rimappa.va_bene(_evento(KEY_ESCAPE)), "Esc non si può prendere")
	var da_solo := {}
	var doppi := false
	for azione in Rimappa.AZIONI:
		for joypad in [false, true]:
			if joypad and azione in Rimappa.SOLO_TASTIERA:
				continue
			var s := Rimappa.scritto(Rimappa.evento(azione, joypad))
			doppi = doppi or s == "" or da_solo.has(s)
			da_solo[s] = true
	check(not doppi, "ogni azione ha un tasto, e nessun tasto ne fa due")
	check(Tasti.etichetta_per(&"interact", false) == "G", "le scritte dicono il tasto nuovo (%s)" % Tasti.etichetta_per(&"interact", false))
	Tasti.nota(_evento(KEY_E))
	var t := TastoDisegnato.nuovo([&"interact"])
	check(t.testo() == "G", "anche il tasto disegnato (%s)" % t.testo())
	t.free()

	print("2. Salvare e riaprire")
	var file := "user://prova_tasti.cfg"
	Rimappa.salva(file)
	Rimappa.ripristina()
	check(Rimappa.scritto(Rimappa.evento(&"interact", false)) == "k:%d" % KEY_E, "ripristinati: usare è di nuovo E")
	Rimappa.carica(file)
	check(Rimappa.scritto(Rimappa.evento(&"interact", false)) == "k:%d" % KEY_G and Rimappa.scritto(Rimappa.evento(&"spray", true)) == "a:4"
			and Rimappa.scritto(Rimappa.evento(&"copri", false)) == "m:8", "riaperti dal file: tastiera, mouse e joypad")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	Rimappa.ripristina()
	Preferenze.imposta(&"levette_scambiate", true)
	check((InputMap.action_get_events(&"guarda_destra")[0] as InputEventJoypadMotion).axis == JOY_AXIS_LEFT_X, "levette scambiate: la sinistra guarda")
	Preferenze.imposta(&"levette_scambiate", false)
	check((InputMap.action_get_events(&"guarda_destra")[0] as InputEventJoypadMotion).axis == JOY_AXIS_RIGHT_X, "e tornano")

	print("3. Dal menu")
	var menu := MenuOpzioni.new()
	add_child(menu)
	await _frames(3)
	menu.mostra_scheda(1)
	var b := menu.find_child("Tasto_crouch_tastiera", true, false) as Button
	b.pressed.emit()
	await _tasto(KEY_C, true)
	await _tasto(KEY_C, false)
	check(Rimappa.scritto(Rimappa.evento(&"crouch", false)) == "k:%d" % KEY_C and b.text == "C", "si preme il pulsante, poi C: abbassarsi è C (%s)" % b.text)
	b.pressed.emit()
	await _tasto(KEY_ESCAPE, true)
	await _tasto(KEY_ESCAPE, false)
	check(b.text == "C" and is_instance_valid(menu) and not menu.is_queued_for_deletion(), "Esc lascia com'è, e il menu resta aperto")
	menu.free()
	Rimappa.ripristina()

	print("4. Tieni o scatta, e i cursori")
	get_tree().change_scene_to_file("res://tests/scene/prova_vuota.tscn")
	await _frames(5)
	var g := GameState.player
	if not is_instance_valid(g):
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		get_tree().current_scene.add_child(g)
		GameState.player = g
	g.input_enabled = true
	await _frames(5)
	var com := Game.get_node(^"Interfaccia/Comodita") as Comodita
	Preferenze.imposta(&"corsa", 1)
	await _tasto(KEY_W, true)
	await _tasto(KEY_SHIFT, true)
	await _tasto(KEY_SHIFT, false)
	await _fisica(20)
	check(Input.is_action_pressed(&"sprint") and com.tenuta(&"sprint"), "scatta: Maiusc premuto una volta, si corre ancora")
	await _tasto(KEY_SHIFT, true)
	await _tasto(KEY_SHIFT, false)
	check(not Input.is_action_pressed(&"sprint"), "premuto di nuovo, si smette")
	await _tasto(KEY_SHIFT, true)
	await _tasto(KEY_SHIFT, false)
	await _tasto(KEY_W, false)
	await _fisica(40)
	check(not Input.is_action_pressed(&"sprint"), "fermi, la corsa si stacca da sola")
	Preferenze.imposta(&"corsa", 0)
	await _tasto(KEY_SHIFT, true)
	var tenendo := Input.is_action_pressed(&"sprint")
	await _tasto(KEY_SHIFT, false)
	check(tenendo and not Input.is_action_pressed(&"sprint"), "tieni: come prima")
	var bob := g.head_bob_vertical
	Preferenze.imposta(&"movimento_testa", 50)
	check(is_equal_approx(g.head_bob_vertical, bob * 0.5) and g.head_bob_enabled, "testa al 50%: metà passo")
	Preferenze.imposta(&"movimento_testa", 0)
	check(not bool(Grafica.valore("oscillazione_camera")), "a zero la vista sta ferma (l'interruttore di prima)")
	Preferenze.imposta(&"movimento_testa", 100)
	check(is_equal_approx(g.head_bob_vertical, bob) and bool(Grafica.valore("oscillazione_camera")), "e torna")
	Preferenze.imposta(&"movimento_nave", 40)
	check(is_equal_approx(Nave.movimento, 0.4), "la nave al 40%")
	Preferenze.imposta(&"movimento_nave", 100)
	Preferenze.imposta(&"abbassarsi", 1)
	check(g.crouch_toggle, "abbassarsi a scatto")
	Preferenze.imposta(&"abbassarsi", 0)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
