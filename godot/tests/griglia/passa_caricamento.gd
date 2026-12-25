extends "res://tests/griglia/riparti_due_modi.gd"
## Il caricamento della sala finisce, con la cache degli shader vuota? (lo stallo del 25 dicembre: docs/griglia/cand_081b_stallo)
## Si preme «Continua» col tasto Invio, o con NUOVA=1 si parte dalla schermata di caricamento. Finisce quando la sala e gli altri
## caricamenti nel thread sono letti.
## Uso: [NUOVA=1] ... -- res://tests/griglia/passa_caricamento.gd sala_pompe


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	Game.come_nel_gioco = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	get_viewport().disable_3d = true
	get_tree().node_added.connect(_nato)
	Grafica.applica_preset("basso")
	GameState.reset_progress()
	if OS.get_environment("NUOVA") == "1":
		get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn")
		_dico("partita nuova dalla schermata di caricamento")
	else:
		var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(MenuProva.istantanea(OS.get_cmdline_user_args()[1])))
		f.close()
		get_tree().change_scene_to_file(TITOLO)
		await _f(90)
		var b := get_tree().current_scene.call(&"voci")[0] as Button
		var titolo := get_tree().current_scene
		b.grab_focus()
		await _f(5)
		for giu: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = giu
			Input.parse_input_event(e)
			await _f(3)
		_dico("Invio su " + b.name)
		var t := 0
		while t < 600 and is_instance_valid(titolo) and get_tree().current_scene == titolo:
			await get_tree().process_frame
			t += 1
		_dico("titolo lasciato dopo %d fotogrammi: %s" % [t, not is_instance_valid(titolo) or get_tree().current_scene != titolo])
	if not ResourceLoader.exists("res://assets/models/medusa/medusa.glb"):
		_dico("PROVA NON VALIDA: mancano i modelli importati")
		OS.kill(OS.get_process_id())
	var iniziata := false
	var letta := false
	for t in 60 * 120:
		await get_tree().process_frame
		var st := ResourceLoader.load_threaded_get_status(GameState.SCENA_SALA)
		iniziata = iniziata or st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED
		letta = letta or st == ResourceLoader.THREAD_LOAD_LOADED or CodaSala.attiva
		if t % 60 == 0:
			_dico("t %d, stato della sala %d, caricamenti in corso %s" % [t, st, Game.caricamenti_in_corso()])
		if iniziata and st != ResourceLoader.THREAD_LOAD_IN_PROGRESS and not Game.caricamenti_in_corso():
			_dico("CARICAMENTO PASSATO" if letta else "PROVA NON VALIDA: la sala non si è letta (stato %d)" % st)
			break
	print("FINITO")
	OS.kill(OS.get_process_id())
