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
	if a.size() > 3 and a[3] == "lune":
		await _lune(g)
		print("SCATTI FINITI")
		get_tree().quit()
		return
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
	await _lune(g)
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


func _lune(g: Player) -> void:
	g.water_pack.set_equipped(false, false)
	# a ogni salvataggio vero della scena: dove ti sveglieresti
	var posti: Array = []
	for c: Checkpoint in get_tree().current_scene.find_children("*", "Checkpoint", true, false):
		if posti.all(func(p): return p.get_spawn_transform().origin.distance_to(c.get_spawn_transform().origin) > 1.0):
			posti.append(c)
	print("SCATTO salvataggi ", posti.size())
	for k in posti.size():
		var c := posti[k] as Checkpoint
		var t := c.get_spawn_transform()
		g.teleport(t.origin, t.basis.get_euler().y)
		await _frames(20, false)
		for n in ([1, 4, 7, 30] if k == 0 else [4, 30]):
			for x in get_tree().current_scene.find_children("*", "LuneSulMuro", true, false):
				x.free()
			var l := LuneSulMuro.disegna(g, n)
			if l == null:
				print("SCATTO senza posto per ", n, " lune a ", c.name, " ", t.origin)
				continue
			print("SCATTO posto di ", c.name, ": muro ", l.global_position, " da ", g.global_position)
			g.look_at_point(l.global_position + Vector3.UP * 0.12)
			await _frames(20, false)
			await _frames(4)
			await _scatta("lune_%d_%02d" % [k, n])
