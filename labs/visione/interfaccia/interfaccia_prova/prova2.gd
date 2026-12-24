extends "res://main.gd"

func _run() -> void:
	await _pastelli()
	await _foto_di_te()
	for s in [
			["b_pausa_3_passa", "acquari.jpg", {"livello": 1.0, "tempo": 15.0, "rosa": 0.55, "lei": Vector2(0.33, 0.30)}, ["RIPRENDI", "ALBUM", "OPZIONI", "COMANDI", "TORNA AL TITOLO", "ESCI"]],
			["b_pausa_5_rimani", "corridoio2.jpg", {"livello": 1.0, "tempo": 78.0, "rosa": 1.0, "occhio": 0.9, "palpebra": 0.0, "lei": Vector2(0.72, 0.44), "guarda": Vector2(-0.85, -0.45)}, ["RIMANI", "ALBUM", "OPZIONI", "COMANDI", "TORNA AL TITOLO", "ESCI"]]]:
		_pulisci()
		_sfondo(s[1])
		_passata("acqua_pausa.gdshader", s[2])
		_voci(s[3], 0, s[2])
		await _scatto(s[0])
	for s in [["b_palpebre_1_lei", {"apertura": 0.0, "tempo": 1.5}], ["b_palpebre_2_bambini", {"apertura": 0.0, "tempo": 1.9, "luce": Color(0.18, 0.80, 0.78)}], ["b_palpebre_3_apre", {"apertura": 0.22, "tempo": 1.2}]]:
		_pulisci()
		_sfondo("corridoio2.jpg")
		_passata("palpebre.gdshader", s[1])
		await _scatto(s[0])
	get_tree().quit()

func _pastelli() -> void:
	_pulisci()
	_sfondo("corridoio.jpg")
	var l := CanvasLayer.new()
	l.layer = 5
	add_child(l)
	var k := 0
	for tr in [0.12, 0.35, 0.7, 1.0, 1.0]:
		var t := TextureRect.new()
		t.texture = _tex("x_prendere_0.png")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(60 + 236 * k, 250)
		t.size = Vector2(210, 210)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pastello.gdshader")
		m.set_shader_parameter("variante_b", _tex("x_prendere_1.png"))
		m.set_shader_parameter("variante_c", _tex("x_prendere_2.png"))
		m.set_shader_parameter("quando", _tex("x_prendere_tempo.png"))
		m.set_shader_parameter("traccia", tr)
		m.set_shader_parameter("via", 0.45 if k == 4 else 0.0)
		m.set_shader_parameter("tempo", 0.17 * k)
		t.material = m
		l.add_child(t)
		k += 1
	await _scatto("pastello_si_traccia")

func _scatola(w: Node, lo: Vector3, hi: Vector3, c: Color, r := 0.55) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = hi - lo
	mi.mesh = b
	mi.position = (lo + hi) * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.35
	m.albedo_texture = _muro
	mi.material_override = m
	w.add_child(mi)

var _muro: Texture2D

func _corpo(w: Node, strato_foto: int, solo_ombra: bool) -> void:
	var pezzi := [
		["c", Vector3(0, 1.18, 0), 0.19, 0.62, Color(0.10, 0.11, 0.14)],
		["s", Vector3(0.01, 1.60, -0.02), 0.115, 0.0, Color(0.09, 0.06, 0.05)],
		["c", Vector3(-0.11, 0.45, 0.03), 0.085, 0.92, Color(0.07, 0.08, 0.11)],
		["c", Vector3(0.12, 0.45, -0.06), 0.085, 0.92, Color(0.07, 0.08, 0.11)],
		["c", Vector3(0.27, 1.12, -0.12), 0.055, 0.55, Color(0.10, 0.11, 0.14)],
		["c", Vector3(-0.27, 1.12, 0.02), 0.055, 0.58, Color(0.10, 0.11, 0.14)],
		["b", Vector3(0, 1.20, 0.24), Vector3(0.36, 0.44, 0.18), 0.0, Color(0.05, 0.42, 0.40)],
		["b", Vector3(-0.14, 1.20, 0.25), Vector3(0.09, 0.40, 0.185), 0.0, Color(0.72, 0.55, 0.08)],
		["b", Vector3(0.14, 1.20, 0.25), Vector3(0.09, 0.40, 0.185), 0.0, Color(0.72, 0.55, 0.08)]]
	for p in pezzi:
		var mi := MeshInstance3D.new()
		match p[0]:
			"c":
				var c := CapsuleMesh.new()
				c.radius = p[2]
				c.height = p[3]
				mi.mesh = c
			"s":
				var s := SphereMesh.new()
				s.radius = p[2]
				s.height = p[2] * 2.35
				mi.mesh = s
			"b":
				var b := BoxMesh.new()
				b.size = p[2]
				mi.mesh = b
		mi.position = p[1]
		var m := StandardMaterial3D.new()
		m.albedo_color = p[4]
		m.roughness = 0.7
		mi.material_override = m
		if solo_ombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = strato_foto
		w.add_child(mi)

func _foto_di_te() -> void:
	_pulisci()
	_muro = _tex("corridoio.jpg")
	var w := Node3D.new()
	add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.12, 0.10)
	env.ambient_light_energy = 0.10
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	w.add_child(we)
	var g := Color(1.6, 1.6, 1.55)
	_scatola(w, Vector3(-1.6, -0.1, -7), Vector3(1.6, 0, 14), g * 0.8)
	_scatola(w, Vector3(-1.6, 2.5, -7), Vector3(1.6, 2.6, 14), g * 0.6)
	_scatola(w, Vector3(-1.7, 0, -7), Vector3(-1.6, 2.5, 14), g)
	_scatola(w, Vector3(1.6, 0, -7), Vector3(1.7, 2.5, 14), g)
	_scatola(w, Vector3(-1.6, 0, -7.1), Vector3(1.6, 2.5, -7), g * 1.2)
	var rossa := OmniLight3D.new()
	rossa.position = Vector3(0, 2.3, -4.6)
	rossa.light_color = Color(1, 0.12, 0.08)
	rossa.light_energy = 1.6
	rossa.omni_range = 7.0
	w.add_child(rossa)
	const STRATO := 1 << 16
	_corpo(w, STRATO, true)
	_corpo(w, STRATO, false)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = 62
	cam.cull_mask = 0xFFFFF & ~STRATO
	w.add_child(cam)
	cam.current = true
	await _scatto("te_1_prima", 6)
	# il flash, da dietro: lo stesso faro serve alla foto e alla tua ombra davanti a te
	var occhio := Vector3(-0.75, 1.05, 6.2)
	var flash := SpotLight3D.new()
	flash.position = occhio + Vector3(0.10, 0.12, 0)
	w.add_child(flash)
	flash.look_at(Vector3(0, 1.25, 0))
	flash.spot_angle = 38
	flash.spot_range = 22
	flash.light_energy = 46.0
	flash.light_color = Color(0.93, 0.97, 1.0)
	flash.shadow_enabled = true
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 640)
	sv.world_3d = get_viewport().find_world_3d()
	sv.msaa_3d = get_viewport().msaa_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	var c2 := Camera3D.new()
	c2.fov = 40
	sv.add_child(c2)
	c2.global_position = occhio
	c2.look_at(Vector3(0.05, 1.22, 0))
	c2.current = true
	# la lettura asincrona: niente fermo del thread principale
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	var esito := {}
	var rd := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(sv.get_texture().get_rid())
	var fmt := rd.texture_get_format(rid)
	var err := rd.texture_get_data_async(rid, 0, func(dati: PackedByteArray) -> void: esito["dati"] = dati)
	print("ASYNC err=%d formato=%d chiesta in %d us" % [err, fmt.format, Time.get_ticks_usec() - t0])
	var f := 0
	while not esito.has("dati") and f < 60:
		await get_tree().process_frame
		f += 1
	print("ASYNC arrivata dopo %d fotogrammi, %d byte" % [f, (esito.get("dati", PackedByteArray()) as PackedByteArray).size()])
	var im := Image.create_from_data(640, 640, false, Image.FORMAT_RGBA8, esito["dati"]) if esito.has("dati") and (esito["dati"] as PackedByteArray).size() == 640 * 640 * 4 else sv.get_texture().get_image()
	get_viewport().get_texture().get_image().save_jpg("res://out/te_2_flash_davanti.jpg", 0.92)
	flash.queue_free()
	im.convert(Image.FORMAT_RGB8)
	print("FOTO luminanza media %.3f" % im.get_pixel(320, 320).get_luminance())
	im.save_jpg("res://out/te_3_foto_grezza.jpg", 0.9)
	# la Polaroid
	_pulisci()
	var l := CanvasLayer.new()
	add_child(l)
	var nero := ColorRect.new()
	nero.color = Color(0.006, 0.006, 0.008)
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(nero)
	var carta := TextureRect.new()
	carta.texture = _tex("P03.jpg")
	carta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carta.size = Vector2(500, 500 * 1245.0 / 1024.0)
	carta.position = Vector2(390, 56)
	carta.pivot_offset = carta.size * 0.5
	carta.rotation = -0.035
	l.add_child(carta)
	var foto := TextureRect.new()
	foto.texture = ImageTexture.create_from_image(im)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.position = Vector2(500 * 0.051, 608 * 0.061)
	foto.size = Vector2(500 * 0.896, 608 * 0.738)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foto_flash.gdshader")
	foto.material = m
	carta.add_child(foto)
	await _scatto("te_4_polaroid")
