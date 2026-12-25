extends Node
## La prima inquadratura (la foto nera), il risveglio col bagnino e il contorno a terra, dagli occhi del giocatore.
## Uso: ... --fixed-fps 30 --script res://tests/run.gd -- res://tests/apertura/scatti_prologo.gd <cartella> [preset] [p=1.0,2.6] [t=0.4,2.9,...] [terra]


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
	var prologo := []
	var terra := false
	for a in args.slice(2):
		if a.begins_with("t="):
			tempi = Array(a.substr(2).split(",")).map(func(x): return float(x))
		elif a.begins_with("k="):
			prologo = [0.1]
		elif a.begins_with("p="):
			prologo = Array(a.substr(2).split(",")).map(func(x): return float(x))
		elif a == "solo":
			pass
		elif a == "terra":
			terra = true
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
	RisveglioSqualo.prologo_nei_test = not prologo.is_empty()
	level.call(&"fai_risveglio", GameState.player, true)
	await get_tree().process_frame
	for x: float in prologo:
		while s._prologo and s._prologo.t < x:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[1].path_join("p%05.2f.jpg" % x), 0.92)
		print("salvato p %.2f a %d s" % [x, Time.get_ticks_msec() / 1000])
	# il televisore che si spegne: k=<secondi>
	for a in args:
		if a.begins_with("k="):
			while not (s._prologo is SpegnimentoTele):
				await get_tree().process_frame
			for x in Array(a.substr(2).split(",")).map(func(y): return float(y)):
				while s._prologo and s._prologo.t < x:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(args[1].path_join("k%05.2f.jpg" % x), 0.93)
				print("salvato k %.2f a %d s" % [x, Time.get_ticks_msec() / 1000])
	if s._prologo:
		s._prologo.fine()
		s._prologo = null
		Lente.palpebre(0.0, 0.0)
	s._in_attesa = false
	tempi.sort()
	if "solo" in args:     # (solo la foto e il televisore)
		tempi = []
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
		print("salvato t %.2f a %d s" % [s._t, Time.get_ticks_msec() / 1000])
	if terra:
		s._termina()
		var p := GameState.player
		p.global_position -= s._dir_yaw(p.yaw) * 1.6
		p.set_look(p.yaw, deg_to_rad(-38.0))
		for v in [["contorno", 0.0], ["orme", 180.0]]:
			p.set_look(p.yaw + deg_to_rad(v[1]), deg_to_rad(-38.0))
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(args[1].path_join("z_%s.jpg" % v[0]), 0.92)
			print("salvato ", v[0])
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())
