extends "res://tests/collaudo/scatti_ti_cerca.gd"
## La bambola alle spalle (jilly-mente) nella sala vera a luci accese, dagli occhi del giocatore: com'è, voltata, il tocco.
## Uso: RAGGIO=7 ... scatti_bambola.gd <cartella> [prima,voltata,lato,tocco] [preset]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[1]
	var quali := a[2].split(",") if a.size() > 2 else PackedStringArray(["prima", "voltata", "lato", "tocco"])
	var preset: String = a[3] if a.size() > 3 else "alto"
	DirAccess.make_dir_recursive_absolute(_out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(preset)
	RenderingServer.render_loop_enabled = false
	TIENI = AABB(Vector3(-6, -1.0, 3.5), Vector3(12, 4.0, 12))
	_radice = Node3D.new()
	_radice.name = "Sala"
	get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	var look: LookSala
	for percorso in ["Sala", "LuciSala", "Vasca"]:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		n.get_parent().remove_child(n)
		_radice.add_child(n)
		if n is LookSala:
			look = n
	tutta.free()
	_sfoltisci()
	for n in _radice.find_children("*", "", true, false):
		if n is VoxelGI or n is ReflectionProbe or n is LightmapGI or n is GPUParticles3D or n is FogVolume:
			n.queue_free()
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	_radice.add_child(we)
	get_tree().root.add_child(_radice)
	get_tree().current_scene = _radice
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_radice.add_child(p)
	GameState.player = p
	await _fisica(5)
	p.add_item(&"zaino_pompa", 1, "")
	p.water_pack.set_equipped(true, false)
	p.camera.make_current()
	BambolaAlleSpalle.acceso = true
	var b := BambolaAlleSpalle.new()
	_radice.add_child(b)
	await _fisica(60)
	var qui := Vector3(0.4, 0.05, 6.0)
	var lei := Vector3(0.0, 1.5, 9.0)
	print("pronto, memoria %d MB" % (OS.get_static_memory_usage() / 1048576))
	for nome in quali:
		if nome == "prima":
			p.teleport(qui)
			await _fisica(5)
			await _guarda(p, lei, nome + "_" + preset)
			continue
		if b.stato == BambolaAlleSpalle.Stato.FERMA:
			p.teleport(qui)
			await _fisica(3)
			p.look_at_point(Vector3(0.4, 1.6, -20))
			b._t = 19.5
			await _fisica(60)
			print("stato ", b.stato, " occhio a %.2f m" % b.bambola.get_eye_position().distance_to(p.camera.global_position))
		match nome:
			"voltata":
				await _guarda(p, lei, nome + "_" + preset)
			"lato":
				p.teleport(Vector3(-3.0, 0.05, 6.2))
				await _fisica(5)
				await _guarda(p, Vector3(0.2, 1.3, 9.0), nome + "_" + preset)
			"tocco":
				p.teleport(qui)
				await _fisica(3)
				p.look_at_point(lei)
				await _fisica(30)
				p.look_at_point(Vector3(1.0, 1.5, -20))
				_accendi(p.camera.global_position, p.camera.global_position)
				b._t = 8.8
				await _fisica(30)
				var c := b.find_child("CeLHai", true, false) as CeLHai
				for s: float in [1.0, 2.1, 2.5]:
					while is_instance_valid(c) and c._t < s:
						await get_tree().process_frame
					await _foto("tocco_%.1f_%s" % [s, preset])
					print("salvato tocco ", s)
	get_tree().quit()


func _guarda(p: Player, dove: Vector3, nome: String) -> void:
	p.look_at_point(dove)
	_accendi(p.camera.global_position, dove)
	await _fisica(40)
	p.look_at_point(dove)
	await _foto(nome)
	print("salvato ", nome)
