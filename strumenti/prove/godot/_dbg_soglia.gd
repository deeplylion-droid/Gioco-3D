extends Node
## Locale: col renderer vero, l'ingresso in una scena con tanti materiali nuovi: quanto dura il fotogramma più lungo e il nero, con la soglia e senza.
const Schermata := preload("res://scripts/ui/menu/caricamento.gd")


func _ready() -> void:
	_run.call_deferred()


func _scena(serie: int) -> String:
	var radice := Node3D.new()
	radice.name = "Prova"
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 6)
	cam.current = true
	radice.add_child(cam)
	cam.owner = radice
	var we := WorldEnvironment.new()
	we.environment = RiscaldamentoShader.ambiente()
	radice.add_child(we)
	we.owner = radice
	for i in 6:
		var k := i + 1 + serie * 16
		var m := StandardMaterial3D.new()
		m.emission_enabled = k & 1 != 0
		m.rim_enabled = k & 2 != 0
		m.clearcoat_enabled = k & 4 != 0
		m.anisotropy_enabled = k & 8 != 0
		m.backlight_enabled = k & 16 != 0
		m.uv1_triplanar = k & 32 != 0
		var mi := MeshInstance3D.new()
		mi.mesh = SphereMesh.new()
		mi.material_override = m
		mi.position = Vector3(-4.5 + i, 0, 0)
		radice.add_child(mi)
		mi.owner = radice
	var p := PackedScene.new()
	p.pack(radice)
	var f := "user://prova_soglia_%d.scn" % serie
	ResourceSaver.save(p, f)
	radice.free()
	return f


func _giro(serie: int, con: bool) -> void:
	Schermata.soglia_sempre = true
	SogliaCaricamento.accesa = con
	Discesa.vista = true
	GameState.riprende = {}
	var f := _scena(serie)
	OcchioVuoto.apri(get_tree())
	for i in 12:
		await get_tree().process_frame
	print("RISULTATO occhio assestato")
	var c := (load("res://scenes/ui/caricamento.tscn") as PackedScene).instantiate() as Schermata
	c.scena = f
	c.tempo_minimo = 0.5
	c.frame_di_assestamento = 10
	get_tree().root.add_child(c)
	get_tree().current_scene = c
	while is_instance_valid(c) and c.fase == Schermata.Fase.CARICAMENTO:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var u := Time.get_ticks_usec()
	var lunghi := []
	var nero := 0.0
	var scattato := false
	while Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - u) / 1000.0
		u = Time.get_ticks_usec()
		lunghi.append(ms)
		if ms > 1500.0:
			print("RISULTATO fotogramma di %.0f ms a %.1f s: soglia %s, 3D spento %s, pipeline %d+%d" % [ms, (Time.get_ticks_msec() - t0) / 1000.0, get_tree().root.get_node_or_null(^"SogliaCaricamento") != null,
					get_tree().root.disable_3d, Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)])
		var davanti: bool = is_instance_valid(c) and c.is_inside_tree() and c.modulate.a > 0.5
		if not davanti and Dissolvenza.presente(get_tree()) and Dissolvenza.di(get_tree()).opacita() > 0.9:
			nero += ms / 1000.0
		if con and davanti and not scattato and get_tree().current_scene and get_tree().current_scene.scene_file_path == f and OS.get_environment("SCATTI") != "":
			scattato = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SCATTI") + "/soglia_davanti.png")
		if get_tree().current_scene and get_tree().current_scene.scene_file_path == f and Dissolvenza.schermo_libero(get_tree()) and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null:
			break
	await RenderingServer.frame_post_draw
	if con and OS.get_environment("SCATTI") != "":
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SCATTI") + "/soglia_arrivo.png")
	lunghi.sort()
	print("RISULTATO %s: %.1f s, fotogrammi %d, il più lungo %.0f ms, poi %.0f; nero %.1f s; 3D spento alla fine %s" % ["con la soglia" if con else "come nella 0.8.1", (Time.get_ticks_msec() - t0) / 1000.0,
			lunghi.size(), lunghi[-1], lunghi[-2], nero, get_tree().root.disable_3d])
	var via := get_tree().current_scene
	get_tree().current_scene = null
	if via:
		via.queue_free()
	for i in 3:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	SogliaCaricamento.tetto_ms = 55000
	await _giro(3, true)
	Game.esci(0)
