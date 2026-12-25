extends Node
## I traguardi e la diretta (interfaccia, punto 11): si danno una volta, passano dall'adattatore, aspettano la calma, uno per
## volta; in diretta l'angolo scelto resta libero dalle voci e «Torno subito» toglie tutto.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_traguardi.gd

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


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	var arrivati := []
	Traguardi.adattatore = func(id): arrivati.append(id)
	var t := Game.get_node(^"Interfaccia/Traguardi") as Traguardi
	check(Traguardi.TUTTI.size() == 14 and (load(Traguardi.FOGLIO) as Texture2D).get_size() == Vector2(640, 640), "quattordici, e il foglio degli adesivi")
	Lingua.imposta("en")
	var senza := Traguardi.TUTTI.filter(func(x): return Lingua.t(x[1]) == x[1] or Lingua.t(x[2]) == x[2])
	Lingua.imposta("it")
	check(senza.is_empty(), "nomi e spiegazioni in inglese %s" % [senza])
	get_tree().change_scene_to_file("res://tests/scene/prova_vuota.tscn")
	await _secondi(0.1)
	var piano := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	piano.add_child(forma)
	get_tree().current_scene.add_child(piano)
	var g := GameState.player
	if not is_instance_valid(g):
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		get_tree().current_scene.add_child(g)
		GameState.player = g
	g.input_enabled = false
	Preferenze.imposta(&"aiuti", 0)          # (un disegno che insegna passa davanti: l'adesivo aspetta)
	GameState.collectible_collected.emit(&"polaroid", &"p01", 1, 16)
	Traguardi.dai(&"in_posa")
	Traguardi.dai(&"in_posa")
	Traguardi.dai(&"non_esiste")
	check(arrivati == [&"ricordo", &"in_posa"], "ognuno una volta sola, e passa dall'adattatore %s" % [arrivati])
	await _secondi(3.0)
	check(t.in_coda() == 2 and t.find_child("Adesivo", true, false) == null, "con le mani legate non si vede niente: aspettano")
	g.input_enabled = true
	await _secondi(2.4)
	var a := t.find_child("Adesivo", true, false) as Control
	check(a != null and t.in_coda() == 1, "alla prima calma il primo, l'altro aspetta")
	check(a != null and (a.get_node(^"Nome") as Label).text == "Un ricordo", "col suo nome")
	await _secondi(4.6)
	check(t.find_child("Adesivo", true, false) == null, "poi si stacca")
	await _secondi(3.0)
	check(t.in_coda() == 0, "e tocca al secondo")

	print("La diretta")
	var effetti := AudioServer.get_bus_effect_count(0)
	var p := Game.find_child("PauseOverlay", true, false) as Pausa
	Preferenze.imposta(&"diretta", Diretta.BASSO_SINISTRA)
	check(AudioServer.get_bus_effect_count(0) == effetti + 1, "picchi limitati a -6 dB")
	Game.set_paused(true)
	await _secondi(0.1)
	for angolo in [Diretta.BASSO_SINISTRA, Diretta.BASSO_DESTRA, Diretta.ALTO_SINISTRA, Diretta.ALTO_DESTRA]:
		Preferenze.imposta(&"diretta", angolo)
		await _secondi(0.1)
		var libero := Diretta.libero(Vector2(1280, 720))
		var dentro := []
		for n: Control in p.get_node(^"Voci").get_children():
			if n.is_visible_in_tree() and n is Button and n.get_global_rect().intersects(libero):
				dentro.append(n.name)
		check(dentro.is_empty(), "angolo %d: libero dalle voci %s" % [angolo, dentro])
	(p.find_child("VoceTorno", true, false) as Button).pressed.emit()
	await _secondi(0.2)
	check(p.in_diretta() and not p.voce(&"riprendi").visible, "«Torno subito»: le voci non ci sono più")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	e.keycode = KEY_G
	e.pressed = true
	Input.parse_input_event(e)
	await _secondi(0.1)
	check(not p.in_diretta() and p.voce(&"riprendi").visible and get_tree().paused, "un tasto qualunque: tornano, e il gioco resta in pausa")
	Preferenze.imposta(&"diretta", Diretta.NO)
	check(AudioServer.get_bus_effect_count(0) == effetti, "spenta: il suono è quello di prima")
	Game.set_paused(false)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
