extends Node
## Scatti veri di «una luna per ogni notte», nell'infermeria dopo il blackout: le lune a 1, 4, 7 e 30 notti dagli occhi di chi
## si sveglia, la foto del posto e le tre foto di chi dorme, e la Polaroid che si sviluppa.
## Uso: come scatti_pausa_ripartenza.gd: <cartella> [scena]

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int, disegna := true) -> void:
	RenderingServer.render_loop_enabled = disegna
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _scatta(nome: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("SCATTO ", nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Preferenze.imposta(&"aiuti", 0)
	get_tree().change_scene_to_file(a[2] if a.size() > 2 and a[2] != "" else "res://tests/scene/infermeria_gioco_prova.tscn")
	for i in 900:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var g := GameState.player
	await _frames(60, false)
	await _frames(8)
	# la foto del posto, com'è al salvataggio
	var f := Game.get_node(^"Interfaccia/FotoDelLuogo") as FotoDelLuogo
	f.scatta()
	await f.fatta
	print("FOTO ", FotoDelLuogo.dati())
	# chi dorme, da dove si riparte
	var t0 := Time.get_ticks_msec()
	var ok := await FotoDiChiDorme.scatta(g, g.global_transform)
	print("SCATTO chi dorme: ", ok, " in ms ", Time.get_ticks_msec() - t0)
	for k in [1, 2, 3]:
		if FileAccess.file_exists("user://dorme_%d.jpg" % k):
			DirAccess.copy_absolute(ProjectSettings.globalize_path("user://dorme_%d.jpg" % k), cartella.path_join("dorme_%d.jpg" % k))
	# le lune: ci si gira verso il muro
	g.water_pack.set_equipped(false, false)
	# (in giro per la stanza finché c'è un muro libero per trenta lune: come farebbe chi sceglie dove mettere il checkpoint)
	for giro in 60:
		if LuneSulMuro.cerca_posto(g, 30) != Transform3D():
			break
		var a := giro * 2.4
		g.teleport(Vector3(1.6, 0.02, 2.4) + Vector3(sin(a), 0, cos(a)) * (0.4 + giro * 0.05), a)
		await get_tree().physics_frame
	print("SCATTO lune da ", g.global_position)
	for n in [1, 4, 7, 30]:
		for l in get_tree().current_scene.find_children("*", "LuneSulMuro", true, false):
			l.free()
		var l := LuneSulMuro.disegna(g, n)
		if l == null:
			print("SCATTO senza posto per le lune")
			break
		if n == 7:
			var posto := l.global_transform
			l.free()
			l = LuneSulMuro.metti(get_tree().current_scene, posto, n, true)
			l._briciole()
		g.look_at_point(l.global_position + Vector3.UP * 0.1)
		if n == 4:
			LuneSulMuro.asciugamano(g)
		await _frames(30, false)
		await _frames(5)
		await _scatta("lune_%02d" % n)
	var v := FotoSviluppo.nuova(0)
	var cl := CanvasLayer.new()
	cl.layer = 110
	get_tree().root.add_child(cl)
	cl.add_child(v)
	v.set_process(false)
	for x in [[0.08, 0.0], [0.4, 0.0], [0.7, 0.0], [1.0, 1.0]]:
		v.a(x[0], x[1])
		await _frames(2)
		await _scatta("foto_%03d" % int(x[0] * 100))
	for n in [1, 3, 9]:
		if FotoDiChiDorme.immagine(n):
			var w := FotoSviluppo.nuova(n)
			cl.add_child(w)
			w.set_process(false)
			w.a(1.0)
			await _frames(2)
			await _scatta("foto_notti_%d" % n)
			w.free()
	print("SCATTI FINITI")
	get_tree().quit()
