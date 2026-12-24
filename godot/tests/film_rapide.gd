extends Node
## Il giro com'è davvero, col giocatore vero seduto e il tempo che scorre: un fotogramma ogni [passo] s, dagli occhi suoi.
##   xvfb-run ... godot --path godot --rendering-driver vulkan --resolution 480x270 --fixed-fps 10 --script res://tests/run.gd -- \
##     res://tests/film_rapide.gd <cartella> [da secondi del giro] [a] [passo]
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var da := float(a[1]) if a.size() > 1 else 0.0
	var fino := float(a[2]) if a.size() > 2 else 28.0
	var passo := float(a[3]) if a.size() > 3 else 1.0
	DirAccess.make_dir_recursive_absolute(a[0])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("medio")
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.set_physics_process(false)
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	await z.pronta
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	z.lezione.fatta = true
	z.progresso = 8
	z.sole.metti(0.1)
	p.teleport(z.gommone_giallo())
	z.giro.comincia()
	z.sole.metti(-3.4, 1.0)
	z.sole.forza = 0.06
	RegiaLuce.imposta_stato(&"rapide", &"morta", 0.0)
	z.giro._notte(30.0)
	z.giro._siedi()
	z.giro.fase = GiroRapide.Fase.GIRO
	z.giro.t = da - 0.6
	z.giro.metti(z.giro.t)
	z.giro._yaw_prima = z.giro.gommone.global_rotation.y + PI
	p.set_look(z.giro._yaw_prima, 0.0)
	var prossimo := da
	while z.giro.t < fino:
		await get_tree().physics_frame
		if z.giro.t >= prossimo:
			prossimo += passo
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(a[0].path_join("f_%05.1f.jpg" % z.giro.t), 0.9)
			print("salvato ", z.giro.t)
	get_tree().quit()
