extends Node
## Il fosfene da solo, senza la sala pompe (che col renderer software non ci sta in memoria): le sagome dei sei viste dal posto
## da grande, coi loro stivaletti in fila. Uso (con schermo): prova_fosfene.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dove := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(dove)
	var r := Node3D.new()
	add_child(r)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.09, 0.08)
	we.environment = e
	r.add_child(we)
	var posti: Array[Transform3D] = []
	for i in 6:
		var v := CuorePompe.VERSO
		posti.append(Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)), CuorePompe.FILA_DA.lerp(CuorePompe.FILA_A, i / 5.0)))
	for k in 2:
		var cam := Camera3D.new()
		cam.fov = 75.0
		r.add_child(cam)
		cam.global_position = CuorePompe.POSTO_GRANDE + Vector3(0, 1.6, 0)
		cam.look_at([Vector3(39.6, 0.9, -1.3), Vector3(41.0, 0.8, -1.0)][k])
		cam.make_current()
		var f := Fosfene.new()
		r.add_child(f)
		for i in 3:
			await get_tree().process_frame
		await f.prendi(posti)
		f.mostra()
		f.set_process(false)
		for s: float in [0.5, 1.8, 2.3]:
			f.t = s
			f._aggiorna()
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/v%d_%.1f.jpg" % [dove, k, s], 0.93)
		f.queue_free()
		cam.queue_free()
	print("fatto")
	get_tree().quit()
