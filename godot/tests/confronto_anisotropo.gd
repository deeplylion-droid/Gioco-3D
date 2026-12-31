extends "res://tests/costo_vista.gd"
## Il filtro anisotropo a 4x contro 16x su un pavimento lungo visto di taglio, dove si noterebbe: il corridoio del risveglio e il tunnel.
## Uso, col renderer vero e print_gpu_profile: ... run.gd -- res://tests/confronto_anisotropo.gd <cartella> <corridoio|tunnel> [--misura=1280x720]


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	attesa_ombre = 6
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	seed(1)
	Grafica.applica_preset("alto")
	var misura := Vector2i(1280, 720)
	for x in a:
		if x.begins_with("--misura="):
			misura = Vector2i(int(x.get_slice("=", 1).get_slice("x", 0)), int(x.get_slice("x", 1)))
	RenderingServer.render_loop_enabled = false
	var viste := {}
	if a[2] == "corridoio":
		get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
		await get_tree().process_frame
		viste = {"in_piedi": [Vector3(20.5, 1.6, -1.3), Vector3(6.0, 0.0, -1.3)], "abbassato": [Vector3(20.5, 0.7, -1.3), Vector3(6.0, 0.0, -1.3)]}
	else:
		var env := WorldEnvironment.new()
		env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
		get_tree().root.add_child(env)
		var t: Node3D = (load("res://scripts/game/sala_sottomarino.gd") as GDScript).new()
		t.name = "SalaSottomarino"
		get_tree().root.add_child(t)
		t.call(&"costruisci")
		var banchina := float(t.get(&"canale")) + float(t.get(&"banchina")) * 0.5
		var terra := float(t.get(&"piano")) - float(t.get(&"acqua"))
		for k: Array in [["partenza", 4.0, -1, 30.0], ["gommoni", 60.0, -1, 82.0]]:
			var da: Vector3 = t.call(&"punto", k[1]) + t.call(&"destra", k[1]) * banchina * k[2] + Vector3.UP * terra
			var a_dove: Vector3 = t.call(&"punto", k[3]) + t.call(&"destra", k[3]) * banchina * k[2] + Vector3.UP * terra
			viste[k[0]] = [da + Vector3.UP * 1.6, a_dove]
			viste[k[0] + "_abbassato"] = [da + Vector3.UP * 0.7, a_dove]
	for i in 60:
		await get_tree().process_frame
	get_window().size = misura
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.near = 0.05
	get_tree().root.add_child(_cam)
	_cam.make_current()
	Engine.time_scale = 0.0
	get_tree().paused = true
	print("COSTO texture decompresse: %d" % _decomprimi())
	RenderingServer.render_loop_enabled = true
	for nome: String in viste:
		_cam.look_at_from_position(viste[nome][0], viste[nome][1])
		var indietro := _aniso(4)
		await _misura_prova(nome + "_16x")
		var prima := await _scatta(nome + "_16x")
		indietro.call()
		indietro = _aniso(2)
		await _misura_prova(nome + "_4x")
		var dopo := await _scatta(nome + "_4x")
		indietro.call()
		var d := _diverse(prima, dopo)
		print("ANISOTROPO %s: media %.4f su 255, massima %d, quadretto peggiore %.2f" % [nome, d[0], d[1], d[2]])
	get_tree().quit()
