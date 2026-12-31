extends Node
## L'acqua del lava-piedi mentre si aspira, dagli occhi di chi gioca, con gli interni da soli. Gira uguale sulla 0.6.1 e adesso.
## Uso: regole_lavapiedi.gd <cartella> vivo=1 (ogni fotogramma disegnato, come giocando) | vivo=0 (come il film: si disegna solo allo scatto)
## Alla fine, a gioco fermo, lo stesso fotogramma togliendo una cosa per volta: dice da che cosa viene il difetto.

const POSTO := Vector3(-9.7, 0.0, 40.9)

var o := {}
var p: Player
var vivo := true
var cartella := ""
var _t0 := 0


func _ready() -> void:
	_run.call_deferred()


func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o["cartella"]
	vivo = o.get("vivo", "1") == "1"
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(o.get("preset", "alto"))
	_disegna(false)
	var radice := Node3D.new()
	radice.name = "InterniSoli"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.get_node(^"HUD").visible = false
	var n := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	n.position = POSTO
	n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	if o.get("bagliori", "0") == "1":
		var l := OmniLight3D.new()
		l.omni_range = 2.6
		l.light_energy = 3.0
		l.light_color = Color(1.0, 0.58, 0.16)
		radice.add_child(l)
		l.global_position = Vector3(0.0, -2.07, 2.02)
		WaterManager.register_underwater_light(l, 2.0, 5.0)
		var m := OmniLight3D.new()
		m.light_energy = 0.0
		m.omni_range = 5.0
		radice.add_child(m)
		m.global_position = Vector3(-0.9, -10.75, 37.86)
		AcquaDiLei.fai_brillare(m, true, -9.25)
		print("BAGLIORI messi")
	p.water_pack.set_equipped(true, false)
	p.water_pack.tank_amount = 0.0
	p.teleport(Vector3(0.0, 0.0, 29.3), 0.0)
	for i in 60:
		await get_tree().physics_frame
	Grafica.applica_tutto()
	p.input_enabled = true
	p.look_at_point(Vector3(0.0, -0.1, 27.7))
	# (nel film si arriva qui dopo ventisette secondi di gioco)
	for i in int(o.get("attesa", "300")):
		await get_tree().physics_frame
	p.look_at_point(Vector3(0.0, -0.1, 27.7))
	for k in o.get("prove", "gioco,senza_moto,trucco,trucco_senza_moto").split(","):
		_nome = k
		var senza_moto: bool = (k as String).ends_with("senza_moto")
		var ciclo: bool = not (k as String).begins_with("trucco") and not (k as String).begins_with("solo_ciclo")
		var vista: bool = not (k as String).begins_with("trucco") and not (k as String).begins_with("solo_vista")
		RenderingServer.render_loop_enabled = ciclo
		if _vista != vista:
			_vista = vista
			RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), vista)
		for i in 6:
			await get_tree().physics_frame
		_fatto = false
		_foto(Vector3(0.0, 1.3, 27.5), senza_moto)
		if not ciclo or not vista:
			for i in 60:
				await get_tree().physics_frame
			RenderingServer.render_loop_enabled = true
			if not vista:
				_vista = true
				RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), true)
		while not _fatto:
			await get_tree().process_frame
	# quella che ha l'acqua adesso
	for b: Node in get_tree().root.find_children("*", "", true, false):
		if b.has_method(&"get_surface") and b.get(&"material"):
			var cm := (b.get(&"material") as ShaderMaterial).get_shader_parameter(&"env_cubemap") as Cubemap
			_nome = "acqua_%s" % b.name
			if cm == null:
				print("FACCIA %s: niente fotografia" % _nome)
				continue
			for f in 6:
				_dice(f, cm.get_layer_data(f))
	print("RISULTATO: fatto, 0 falliti")
	get_tree().quit(0)


var _nome := ""
var _vista := false   # (all'inizio il film la spegne)
var _fatto := false
const FACES := [[Vector3(1, 0, 0), Vector3(0, -1, 0)], [Vector3(-1, 0, 0), Vector3(0, -1, 0)], [Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(0, -1, 0), Vector3(0, 0, -1)], [Vector3(0, 0, 1), Vector3(0, -1, 0)], [Vector3(0, 0, -1), Vector3(0, -1, 0)]]


## La stessa fotografia di WaterEnvCapture, riga per riga.
func _foto(origin: Vector3, senza_moto: bool) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(128, 128)
	vp.use_hdr_2d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.audio_listener_enable_3d = false
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.05
	cam.cull_mask = 0xFFFFF & ~((1 << 19) | (1 << 15))
	if senza_moto:
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.add_child(cam)
	cam.current = true
	var env: Environment = (get_tree().root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment.duplicate()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	env.ssr_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.adjustment_enabled = false
	cam.environment = env
	var k := 0
	for f in FACES:
		cam.global_transform = Transform3D(Basis.looking_at(f[0], -f[1]), origin)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_dice(k, vp.get_texture().get_image())
		k += 1
	vp.queue_free()
	_fatto = true


func _dice(faccia: int, im: Image) -> void:
	var male := 0
	var forte := 0.0
	var somma := 0.0
	var fuori := Image.create_empty(im.get_width(), im.get_height(), false, Image.FORMAT_RGB8)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if not (is_finite(c.r) and is_finite(c.g) and is_finite(c.b)):
				male += 1
				fuori.set_pixel(x, y, Color(1, 0, 1))
				continue
			var m := maxf(c.r, maxf(c.g, c.b))
			forte = maxf(forte, m)
			somma += m
			fuori.set_pixel(x, y, Color(clampf(c.r * 6.0, 0, 1), clampf(c.g * 6.0, 0, 1), clampf(c.b * 6.0, 0, 1)))
	print("FACCIA %s %d: non validi %d, massimo %.4f, media %.5f, disegnati %d" % [_nome, faccia, male, forte, somma / (im.get_width() * im.get_height()), Engine.get_frames_drawn()])
	fuori.save_png(cartella.path_join("f_%s_%d.png" % [_nome, faccia]))


## [param k] fotogrammi di gioco: disegnati tutti, o nessuno.
func _avanti(k: int) -> void:
	_disegna(vivo)
	for i in k:
		if vivo:
			await RenderingServer.frame_post_draw
		else:
			await get_tree().physics_frame


var _palle: Array[Node3D] = []


## Quattro sfere cromate davanti agli occhi, dalla più liscia alla più ruvida: dicono che cosa c'è dentro i riflessi.
func _sfere(si: bool) -> void:
	for q in _palle:
		q.free()
	_palle.clear()
	if not si:
		return
	var cam := get_viewport().get_camera_3d()
	for i in 4:
		var n := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.13
		m.height = 0.26
		n.mesh = m
		var mat := StandardMaterial3D.new()
		mat.metallic = 1.0
		mat.roughness = [0.0, 0.15, 0.4, 0.8][i]
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_tree().current_scene.add_child(n)
		n.global_position = cam.global_transform * Vector3(-0.54 + 0.36 * i, 0.32, -1.3)
		_palle.append(n)


func _tutti(classe: String) -> Array:
	return get_tree().root.find_children("*", classe, true, false)


func _prova(k: String) -> void:
	var pezzi := k.split("_", false)
	_sfere("sfere" in pezzi)
	for s: ReflectionProbe in _tutti("ReflectionProbe"):
		s.update_mode = ReflectionProbe.UPDATE_ALWAYS if "sempre" in pezzi else ReflectionProbe.UPDATE_ONCE
		RenderingServer.instance_set_visible(s.get_instance(), s.is_visible_in_tree() and not "sonde" in pezzi)
	for g: VoxelGI in _tutti("VoxelGI"):
		RenderingServer.instance_set_visible(g.get_instance(), g.is_visible_in_tree() and not "gi" in pezzi)
	var lancia: Node3D = p.water_pack.get(&"view_model")
	if lancia:
		lancia.visible = not "lancia" in pezzi
	var n := int(o.get("disegni", "4"))
	for q in pezzi:
		if q.begins_with("n") and q.substr(1).is_valid_int():
			n = int(q.substr(1))
	for i in n:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(k + ".jpg"), 0.9)
	print("SCATTO %s in %.0f s" % [k, (Time.get_ticks_msec() - _t0) / 1000.0])
