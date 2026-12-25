extends Node
## L'inizio col bagnino dagli occhi del giocatore, saltando da un istante all'altro (visione «bambini e squalo», 3).
## Uso: ... --fixed-fps 30 --script res://tests/run.gd -- res://tests/collaudo/scatti_bagnino.gd <cartella> [preset] [t=0.4,2.9,...]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[1])
	var tempi := [0.62, 1.15, 1.85, 2.10, 2.82, 3.7, 7.35, 8.9, 9.52]
	var preset := "alto"
	for a in args.slice(2):
		if a.begins_with("t="):
			tempi = Array(a.substr(2).split(",")).map(func(x): return float(x))
		else:
			preset = a
	Grafica.applica_preset(preset)
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	var level := get_tree().current_scene
	var s := level.get_node("Gioco/RisveglioSqualo") as RisveglioSqualo
	# solo il corridoio: quello che sta a più di 9 m non si disegna, se no il renderer software non finisce mai
	for v: Node in level.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		var c := vi.global_transform * vi.get_aabb().get_center() if not vi is Light3D else vi.global_position
		if vi is ReflectionProbe or c.distance_to(s.global_position) > 9.0:
			vi.visible = false
	for we: WorldEnvironment in level.find_children("*", "WorldEnvironment", true, false):
		we.environment = we.environment.duplicate()
		we.environment.sdfgi_enabled = false
		we.environment.ssil_enabled = false
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	print("pronto a %d s" % (Time.get_ticks_msec() / 1000))
	level.call(&"fai_risveglio", GameState.player, true)
	await get_tree().process_frame
	s._in_attesa = false
	tempi.sort()
	for q: float in tempi:
		# (si salta a poco prima: la camera, lo sguardo e la spinta fuori dalla pelle si sistemano in 12 fotogrammi)
		var da := maxf(q - 12.0 / 30.0, 0.0)
		if s._t < da:
			s._t = da
			s._anim.seek(da, true)
			for i in 3:
				s._camera(s.tempi["minaccia"], s.tempi["richiamo"], s.tempi["giro"], s.tempi["esita"], s.tempi["porta"], 0.3)
		while s._t < q - 0.001:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[1].path_join("t%05.2f.jpg" % s._t), 0.92)
		print("scatto %.2f a %d s" % [s._t, Time.get_ticks_msec() / 1000])
	get_tree().quit()
