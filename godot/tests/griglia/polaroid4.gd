extends Node
## La Polaroid 4 sulla struttura dei giochi. Senza schermo: partita nuova dalla schermata di caricamento, si sale a piedi e si prende con
## E. Con lo schermo (SCATTI=<cartella>): lo scatto da lontano e da vicino, coi soli pezzi dell'area bimbi.

const PARTI := ["Sala/Architettura", "Sala/AreaBimbi", "Sala/Luci", "Vasche/VascaBimbi1", "Vasche/VascaBimbi2", "Vasche/AcquaVascaBimbi1",
	"Vasche/AcquaVascaBimbi2", "Vasche/AcquaFossaBimbi", "Polaroid"]
const STRADA := preload("res://tests/test_polaroid.gd")
var _s := preload("res://tests/collaudo/parti_sala.gd").new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_environment("SCATTI"):
		_scatti.call_deferred()
	else:
		_a_piedi.call_deferred()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _a_piedi() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	Grafica.valori["qualita_provata"] = true
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn")
	while not CodaSala.attiva:
		await get_tree().process_frame
	var dov_era := Vector3.ZERO
	for i in 1500:
		await get_tree().process_frame
		var su := get_tree().current_scene.get_node_or_null(^"Interni/LampadaTornelli/AudioLoop") if get_tree().current_scene else null
		if su and su.get_child_count() > 0 and (su.get_child(0) as Node3D).position != dov_era:
			dov_era = (su.get_child(0) as Node3D).position
			print("ronzio dei tornelli, fotogramma %d (coda %s, fila %d): locale %s, padre %s, giocatore %s" % [i, CodaSala.attiva, CodaSala._fila.size() + CodaSala._poi.size(), dov_era, (su as Node3D).global_position,
					GameState.player.global_position if GameState.player else null])
	var p := GameState.player
	var foto := get_tree().current_scene.get_node(^"Polaroid/Polaroid04") as Node3D
	print("POLAROID 4 in ", foto.global_position)
	for g: MeshInstance3D in foto.find_children("*", "MeshInstance3D", true, false):
		var b := g.get_aabb()
		if b.size.length() > 0.5 or b.size.length() < 0.05:
			continue
		var sotto := []
		for k in 4:
			var c := g.global_transform * (b.position + Vector3(b.size.x * (k % 2), b.size.y * 0.5, b.size.z * (k / 2)))
			var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.1, c + Vector3.DOWN * 1.5, Layers.WORLD))
			sotto.append("%.3f" % (c.y - (h["position"] as Vector3).y) if h else "vuoto")
		print("%s %s: sotto i quattro angoli %s" % [g.name, b.size, sotto])
	p.input_enabled = true
	p.teleport(STRADA.PARTENZA, 0.0, 0.0)
	await _passi(20)
	for w: Vector3 in STRADA.STRADA:
		Input.action_press(&"move_forward")
		for i in 400:
			var d := w - p.global_position
			if Vector2(d.x, d.z).length() < 0.25:
				break
			p.set_look(atan2(-d.x, -d.z), 0.0)
			await _passi(1)
		Input.action_release(&"move_forward")
	await _passi(30)
	p.look_at_point(foto.global_position)
	await _passi(6)
	print("in cima: %s, a %.2f m, il raggio trova %s" % [p.global_position, p.camera.global_position.distance_to(foto.global_position), p.interactor.current])
	Input.action_press(&"interact")
	await _passi(3)
	Input.action_release(&"interact")
	await _passi(30)
	var presa := GameState.has_collectible(&"polaroid", &"p04")
	print("RISULTATO polaroid ", "ok" if presa else "NON SI PRENDE")
	OS.kill(OS.get_process_id())


func _scatti() -> void:
	var dove := OS.get_environment("SCATTI")
	DirAccess.make_dir_recursive_absolute(dove)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.has_environment("PRESET") else "alto")
	RenderingServer.render_loop_enabled = false
	_s.raggio = 9.0
	await _s.carica(get_tree(), PARTI)
	var foto := _s.radice.get_node(^"Polaroid/Polaroid04") as Node3D
	_s.sempre.append(foto)
	# (qui i pezzi entrano in un altro ordine e la foto si appoggia sul pavimento: si mette dov'è nella partita nuova, misurata da
	# sala_a_pezzi.gd)
	print("nel banco stava in ", foto.global_position)
	foto.global_transform = Transform3D(Basis.from_euler(Vector3(0.00835, 0.19991, -0.00919)), Vector3(-16.0300, 1.2381, -15.3499))
	var p: Player = _s.giocatore
	p.camera.make_current()
	p.set_physics_process(false)
	for v: Array in [["lontano", Vector3(-12.2, 0.0, -12.4)], ["in_cima", Vector3(-15.55, 1.05, -15.1)], ["dalla_scala", Vector3(-14.9, 0.55, -15.05)]]:
		p.teleport(v[1])
		p.look_at_point(foto.global_position)
		await _passi(4)
		_s.accendi(p.camera.global_position, foto.global_position)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(dove.path_join("polaroid4_%s.png" % v[0]))
		print("salvato ", v[0])
	get_tree().quit()
