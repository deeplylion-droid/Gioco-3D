extends "res://tests/griglia/appena_aperto.gd"
## Lo stesso «Continua» con la sala a pezzi o intera (INTERA=1), visto dagli stessi occhi: uno scatto appena aperto e uno 3 s dopo.
## Fino all'apertura il 3D non si disegna (sotto il nero non si vede, e llvmpipe non ci arriverebbe).
## Uso: SCATTI=<cartella> PRESET=basso [INTERA=1] [NUOVA=1] ... -- res://tests/griglia/riparti_due_modi.gd sala_pompe

var _specchi := []
var _t0 := 0


func _dico(s: String) -> void:
	print("[%4d s] %s" % [(Time.get_ticks_msec() - _t0) / 1000, s])


func _nato(n: Node) -> void:
	if n is SubViewport and n.name.contains("ReflectionViewport"):
		(n as SubViewport).disable_3d = true
		_specchi.append(n)


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	Game.come_nel_gioco = true
	Regista.attivo = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	seed(7)
	get_viewport().disable_3d = true
	get_tree().node_added.connect(_nato)
	DirAccess.make_dir_recursive_absolute(_scatti)
	CodaSala.anche_ripartenze = OS.get_environment("INTERA") != "1"
	Grafica.applica_preset("basso")
	var id := OS.get_cmdline_user_args()[1]
	var modo := "a_pezzi" if CodaSala.anche_ripartenze else "intera"
	var d := MenuProva.istantanea(id)
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	await _f(60)
	var b := get_tree().current_scene.call(&"voci")[0] as Button
	_dico("titolo pronto, premo " + b.name)
	if OS.get_environment("NUOVA") == "1":
		_dico("anzi: partita nuova dalla schermata di caricamento")
		GameState.reset_progress()
		get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn")
	else:
		b.pressed.emit()
	var vista := false
	for t in 60 * 120:
		await get_tree().process_frame
		if t % 120 == 0:
			_dico("t %d, coda %s, coperto %s" % [t, CodaSala.attiva, _coperto()])
		var sc := get_tree().current_scene
		var p := GameState.player
		if CodaSala.attiva or sc == null or sc.scene_file_path != GameState.SCENA_SALA or not is_instance_valid(p) or GameState.is_restoring() or GameState.is_dying:
			continue
		if _coperto()[0] < 0.9:
			vista = true
			_dico("aperto al fotogramma %d" % t)
			break
	if not vista:
		_dico("MAI aperto")
		OS.kill(OS.get_process_id())
	get_viewport().disable_3d = false
	for v in _specchi:
		if is_instance_valid(v):
			v.disable_3d = false
	for i in 181:
		await RenderingServer.frame_post_draw
		if i in [2, 180]:
			get_viewport().get_texture().get_image().save_png(_scatti.path_join("%s_%s_%d.png" % [id, modo, i]))
			_dico("scatto %d, occhi %s, sguardo %s" % [i, get_viewport().get_camera_3d().global_position, -get_viewport().get_camera_3d().global_basis.z])
		elif i % 10 == 0 or i < 4:
			_dico("fotogramma %d" % i)
		await get_tree().process_frame
	print("FINITO")
	OS.kill(OS.get_process_id())
