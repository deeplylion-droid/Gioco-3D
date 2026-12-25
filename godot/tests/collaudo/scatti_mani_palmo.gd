extends Node
## Palmo contro palmo: scatti ai tempi della tabella (documento mani, sezione 4), in un corridoio di prova con un oblò vero.
## Uso: come scatti_mani.gd; argomenti: <cartella> [tempi] [preset]. Con --fixed-fps 15.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cart: String = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var tempi := a[2].split_floats(",") if a.size() > 2 else PackedFloat64Array([0.5, 1.15, 2.0, 2.85, 4.6, 7.0])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "medio")
	Engine.set_meta(&"precarica_torre_spento", true)
	GestiMani.forza_nei_test = true
	var r := Node3D.new()
	get_tree().root.add_child(r)
	var prima := get_tree().current_scene
	get_tree().current_scene = r
	if prima and prima != self:
		prima.queue_free()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.5, 0.65)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	r.add_child(we)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.15, 0.15)
	mat.roughness = 0.5
	# (la parete dell'oblò la fa lui: piastra 1,9 x 1,9; attorno, quattro lastre)
	for m in [[Vector3(6, 0.2, 5), Vector3(0, -0.1, 2.5)], [Vector3(6, 0.2, 5), Vector3(0, 2.75, 2.5)], [Vector3(6, 3, 0.2), Vector3(0, 1.3, 4.0)],
			[Vector3(2.05, 2.6, 0.2), Vector3(-1.975, 1.3, -0.1)], [Vector3(2.05, 2.6, 0.2), Vector3(1.975, 1.3, -0.1)], [Vector3(1.9, 0.55, 0.2), Vector3(0, 0.275, -0.1)], [Vector3(1.9, 0.15, 0.2), Vector3(0, 2.525, -0.1)]]:
		var b := StaticBody3D.new()
		b.collision_layer = Layers.WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = m[0]
		cs.shape = bs
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = m[0]
		mi.mesh = bm
		mi.material_override = mat
		b.add_child(mi)
		b.position = m[1]
		r.add_child(b)
	var l := OmniLight3D.new()
	l.position = Vector3(1.6, 2.2, 1.6)
	l.light_color = Color(1.0, 0.2, 0.1)
	l.light_energy = 1.2
	l.omni_range = 5.0
	r.add_child(l)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	p.position = Vector3(0.0, 0.0, 1.5)
	r.add_child(p)
	GameState.luci = GameState.Luci.BLACKOUT
	var o := ObloLei.new()
	o.posa = "sbircia"
	o.raggio = 10.0
	o.vicino = 0.9
	o.position = Vector3(0, 1.5, 0)
	r.add_child(o)
	o.prepara_lei()
	var palmo := PalmoOblo.metti(o)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(14.0)
	p.input_enabled = true
	# girato, perché lei compare solo se il vetro non si vede
	p.set_look(PI, 0.0)
	for i in 12:
		await get_tree().process_frame
	print("T stato ", o.stato, " ", Time.get_ticks_msec())
	p.set_look(0.0, 0.0)
	for i in 8:
		await get_tree().process_frame
	await _scatto(cart, "00_prima")
	palmo.comincia()
	print("T comincia ", palmo.in_scena, " punto ", palmo._punto)
	var k := 0
	while k < tempi.size() and palmo.in_scena:
		await get_tree().process_frame
		# lo sguardo va sul palmo
		p.look_at_point(p.get_eye_position().lerp(palmo.global_transform * palmo._punto, 1.0) + Vector3.DOWN * 0.02)
		var manca: float = tempi[k] - palmo.t
		RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS if manca < 0.15 else RenderingServer.VIEWPORT_UPDATE_DISABLED)
		if k >= 4:
			p.global_position.z = maxf(p.global_position.z, 0.42)
		if manca <= 0.0:
			await _scatto(cart, "%02d_t%04.1f" % [k + 1, palmo.t])
			k += 1
	print("FINE")
	get_tree().quit()


func _scatto(cart: String, nome: String) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	print("T SCATTO ", nome, " ", Time.get_ticks_msec())
