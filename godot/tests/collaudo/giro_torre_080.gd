extends Node
## Collaudo 0.8.0 (squadra interfaccia, che la torre non l'ha costruita): la torre con la lanterna, la tempesta, gli scarichi e la
## conta, dagli occhi del giocatore. La lista ha una riga per scatto: nome px py pz qx qy qz [campo]; una riga «conta N» porta la conta al
## colpo N; «lampo X» mette il lampo; «luce X» la luce del collaudo sulla camera (0 spenta).
## Uso: tools/scatto_sicuro.sh res://tests/collaudo/giro_torre_080.gd <cartella> <lista> [preset]


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	_vai.call_deferred()


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	add_child(we)
	var torre: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.inseguimento_scena = null
	add_child(torre)
	var temp := Tempesta.new()
	temp.name = "Tempesta"
	temp.automatica = false
	add_child(temp)
	var cam := Camera3D.new()
	cam.fov = 78
	cam.near = 0.04
	cam.far = 600
	add_child(cam)
	cam.current = true
	var luce := OmniLight3D.new()
	luce.omni_range = 16.0
	luce.omni_attenuation = 0.8
	luce.light_energy = 0.0
	cam.add_child(luce)
	for i in 20:
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	temp.set_process(false)
	temp.cielo = env.sky.sky_material if env.sky else null
	var lampo := 0.0
	var ct: ContaTorre = null
	for r in FileAccess.get_file_as_string(a[2]).split("\n", false):
		var c := r.strip_edges().split(" ", false)
		if c.is_empty() or c[0].begins_with("#"):
			continue
		if c[0] == "luce":
			luce.light_energy = float(c[1])
			continue
		if c[0] == "lampo":
			lampo = float(c[1])
			continue
		if c[0] == "conta":
			if ct == null:
				ct = ContaTorre.new()
				ct.torre = torre
				torre.add_child(ct)
				torre.conta_nodo = ct
				ct.set_physics_process(false)
				ct.comincia()
			while ct.n < int(c[1]):
				ct.n += 1
				ct._batti()
			for i in 14:
				await get_tree().process_frame
			continue
		cam.fov = float(c[7]) if c.size() > 7 else 78.0
		cam.look_at_from_position(Vector3(float(c[1]), float(c[2]), float(c[3])), Vector3(float(c[4]), float(c[5]), float(c[6])), Vector3.UP)
		temp.ferma(lampo, 2.2, 0.5)
		temp._process(0.0)
		if torre.tempesta_torre:
			torre.tempesta_torre.set_process(false)
			torre.tempesta_torre.forza = 0.8
			torre.tempesta_torre.mostra(lampo)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join(c[0] + ".jpg"), 0.9)
		print("salvato ", c[0], " ", Time.get_ticks_msec())
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())
