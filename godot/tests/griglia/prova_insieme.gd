extends Node
## La prova dell'insieme: il titolo, «Nuova partita», caricamento, spot e risveglio fino ai comandi; poi la strada intera
## (test_strada.gd) col Regista acceso, come nel gioco. Per ogni unione sul ramo comune. Senza schermo, circa 3 minuti.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/griglia/prova_insieme.gd


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Regista.attivo = true
	get_tree().change_scene_to_file("res://scenes/ui/menu_principale.tscn")
	for i in 60:
		await get_tree().process_frame
	print("INSIEME: titolo %s" % get_tree().current_scene)
	get_tree().current_scene.call(&"_avvia_nuova_partita")   # (come il sì alla domanda, se un salvataggio c'è già)
	var viste := []
	var t0 := Time.get_ticks_msec()
	var ok := false
	var saltato := false
	while Time.get_ticks_msec() - t0 < 300000:
		await get_tree().process_frame
		# lo spot senza schermo non va avanti: si salta tenendo premuto un tasto, come chi gioca
		if not saltato and not get_tree().root.find_children("*", "LettoreSpot", true, false).is_empty():
			saltato = true
			print("INSIEME: spot aperto a %.0f s, lo salto" % ((Time.get_ticks_msec() - t0) / 1000.0))
			for i in 60:
				await get_tree().process_frame
			_tasto(true)
			for i in 120:
				await get_tree().process_frame
			_tasto(false)
		if Engine.get_process_frames() % 600 == 0:
			print("INSIEME: fotogramma %d, %.0f s, %s" % [Engine.get_process_frames(), (Time.get_ticks_msec() - t0) / 1000.0, get_tree().root.get_children().slice(-4)])
		var s := get_tree().current_scene
		if s and (viste.is_empty() or viste.back() != String(s.name)):
			viste.append(String(s.name))
			print("INSIEME: scena %s a %.0f s" % [s.name, (Time.get_ticks_msec() - t0) / 1000.0])
		var p := GameState.player
		if s and p and is_instance_valid(p) and p.is_inside_tree() and p.input_enabled and s.is_ancestor_of(p):
			ok = true
			break
	print("INSIEME: %s dal titolo ai comandi in mano (%s)" % ["ok     " if ok else "FALLITO", " > ".join(viste)])
	var t: Node = (load("res://tests/test_strada.gd") as GDScript).new()
	t.name = "Strada"
	add_child(t)
	while true:
		await get_tree().create_timer(5.0).timeout
		Regista.attivo = true


func _tasto(giu: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.physical_keycode = KEY_SPACE
	e.pressed = giu
	Input.parse_input_event(e)
