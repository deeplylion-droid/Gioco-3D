extends Node
## Prove dei mattoni dell'interfaccia (solo scatti).
var strato: CanvasLayer

func _ready() -> void:
	_run.call_deferred()

func _tex(p: String) -> Texture2D:
	var im := Image.load_from_file("res://img/" + p)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _pulisci() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

func _sfondo(p: String) -> void:
	var l := CanvasLayer.new()
	l.layer = 0
	add_child(l)
	var t := TextureRect.new()
	t.texture = _tex(p)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.add_child(t)

func _passata(sh: String, par: Dictionary, livello := 99) -> ShaderMaterial:
	var l := CanvasLayer.new()
	l.layer = livello
	add_child(l)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/" + sh)
	for k in par:
		m.set_shader_parameter(k, par[k])
	r.material = m
	l.add_child(r)
	return m

func _voci(testi: Array, scelta: int, par: Dictionary) -> void:
	var l := CanvasLayer.new()
	l.layer = 100
	add_child(l)
	var os := FontVariation.new()
	os.base_font = load("res://img/Oswald.ttf")
	os.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 420}
	os.spacing_glyph = 3
	for i in testi.size():
		var e := Label.new()
		e.text = testi[i]
		e.add_theme_font_override("font", os)
		e.add_theme_font_size_override("font_size", 34)
		var y := 226.0 + 58.0 * i
		e.position = Vector2(96, y + 2.0 * sin(float(par.get("tempo", 0.0)) * 0.9 + i * 0.8))
		var c := Color(0.95, 0.89, 0.74) if i == scelta else Color(0.62, 0.66, 0.66)
		# la voce che la sua luce sfiora si accende di rosa
		var lei: Vector2 = par.get("lei", Vector2(0.8, 0.3)) * Vector2(1280, 720)
		var k := clampf(1.0 - lei.distance_to(Vector2(200, y + 24)) / 420.0, 0.0, 1.0) * float(par.get("rosa", 0.0))
		e.add_theme_color_override("font_color", c.lerp(Color(1.0, 0.55, 0.76), k * 0.8))
		l.add_child(e)
		if i == scelta:
			var b := ColorRect.new()
			b.color = Color(0.93, 0.14, 0.09)
			b.position = Vector2(72, y + 6)
			b.size = Vector2(4, 40)
			l.add_child(b)

func _scatto(nome: String, frame := 4) -> void:
	for i in frame:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://out/%s.jpg" % nome, 0.92)
	print("SCATTO ", nome)

func _run() -> void:
	var voci := ["RIPRENDI", "ALBUM", "OPZIONI", "COMANDI", "TORNA AL TITOLO", "ESCI"]
	var rimani := ["RIMANI", "ALBUM", "OPZIONI", "COMANDI", "TORNA AL TITOLO", "ESCI"]
	for s in [
			["pausa_1_sale", "acquari.jpg", {"livello": 0.46, "tempo": 1.0, "rollio": 0.045}, []],
			["pausa_2_calma", "acquari.jpg", {"livello": 1.0, "tempo": 4.0}, voci],
			["pausa_3_passa", "acquari.jpg", {"livello": 1.0, "tempo": 15.0, "rosa": 0.55, "lei": Vector2(0.33, 0.30)}, voci],
			["pausa_4_occhio", "corridoio2.jpg", {"livello": 1.0, "tempo": 48.0, "rosa": 0.9, "occhio": 0.85, "lei": Vector2(0.72, 0.44), "guarda": Vector2(-0.8, -0.35)}, voci],
			["pausa_5_rimani", "corridoio2.jpg", {"livello": 1.0, "tempo": 78.0, "rosa": 1.0, "occhio": 1.0, "palpebra": 0.45, "lei": Vector2(0.70, 0.46), "guarda": Vector2(-0.7, -0.5)}, rimani]]:
		_pulisci()
		_sfondo(s[1])
		_passata("acqua_pausa.gdshader", s[2])
		if not (s[3] as Array).is_empty():
			_voci(s[3], 0, s[2])
		await _scatto(s[0])
	for s in [
			["palpebre_1_lei", {"apertura": 0.0, "tempo": 1.5}],
			["palpebre_2_bambini", {"apertura": 0.0, "tempo": 1.9, "luce": Color(0.18, 0.80, 0.78)}],
			["palpebre_3_apre", {"apertura": 0.22, "tempo": 1.2}],
			["palpebre_4_quasi", {"apertura": 0.6, "tempo": 1.2}]]:
		_pulisci()
		_sfondo("corridoio2.jpg")
		_passata("palpebre.gdshader", s[1])
		await _scatto(s[0])
	# la Polaroid che si sviluppa
	_pulisci()
	var l := CanvasLayer.new()
	add_child(l)
	var nero := ColorRect.new()
	nero.color = Color(0.004, 0.006, 0.008)
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(nero)
	var k := 0
	for sv in [0.08, 0.35, 0.65, 1.0]:
		var t := TextureRect.new()
		t.texture = _tex("P03.jpg")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(34 + 308 * k, 170)
		t.size = Vector2(290, 290 * 1245.0 / 1024.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sviluppo.gdshader")
		m.set_shader_parameter("sviluppo", sv)
		m.set_shader_parameter("intruso_forza", 1.0)
		m.set_shader_parameter("dove", Vector2(0.10, 0.60))
		t.material = m
		l.add_child(t)
		k += 1
	await _scatto("polaroid_sviluppo")
	# il tubicino
	_pulisci()
	var w := Node3D.new()
	add_child(w)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.35, 0.35)
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = env
	w.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.03, 0.62)
	cam.fov = 40
	w.add_child(cam)
	cam.look_at(Vector3(0, 0.0, 0))
	var om := OmniLight3D.new()
	om.position = Vector3(0.5, 0.6, 0.6)
	om.light_color = Color(1.0, 0.35, 0.25)
	om.light_energy = 1.2
	w.add_child(om)
	var casi := [
		[-0.27, Color(0.32, 0.72, 0.95, 0.88), 0.0, 0.62, 0.0, 0.15],
		[-0.09, Color(0.32, 0.72, 0.95, 0.88), 14.0, 0.45, 0.1, 0.15],
		[0.09, Color(1.0, 0.36, 0.70, 0.9), 0.0, 0.62, 0.15, 0.9],
		[0.27, Color(1.0, 0.36, 0.70, 0.9), 38.0, 0.55, 0.9, 1.6]]
	for c in casi:
		var R := 0.0285
		var H := 0.18
		var vetro := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = R
		cm.bottom_radius = R
		cm.height = H
		vetro.mesh = cm
		var mv := StandardMaterial3D.new()
		mv.albedo_color = Color(0.75, 0.95, 1.0, 0.16)
		mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mv.roughness = 0.08
		mv.rim_enabled = true
		mv.rim = 0.6
		vetro.material_override = mv
		vetro.position.x = c[0]
		w.add_child(vetro)
		for y in [-0.5, 0.5]:
			var tp := MeshInstance3D.new()
			var tc := CylinderMesh.new()
			tc.top_radius = R * 1.18
			tc.bottom_radius = R * 1.18
			tc.height = 0.012
			tp.mesh = tc
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color(0.98, 0.55, 0.12)
			tp.material_override = mt
			tp.position = Vector3(c[0], y * H, 0)
			w.add_child(tp)
		var liq := MeshInstance3D.new()
		var cl := CylinderMesh.new()
		cl.top_radius = R * 0.82
		cl.bottom_radius = R * 0.82
		cl.height = H * 0.94
		cl.rings = 24
		liq.mesh = cl
		liq.position.x = c[0]
		var ml := ShaderMaterial.new()
		ml.shader = load("res://shaders/liquido.gdshader")
		ml.set_shader_parameter("color", c[1])
		var ang := deg_to_rad(float(c[2]))
		# lei sta a destra: il liquido le sale incontro
		ml.set_shader_parameter("normale", Vector3(-sin(ang), cos(ang), 0.0))
		ml.set_shader_parameter("centro", Vector3(c[0], -H * 0.47 + H * 0.94 * float(c[3]), 0))
		ml.set_shader_parameter("bolle", c[4])
		ml.set_shader_parameter("emission_energy", c[5])
		ml.set_shader_parameter("tempo", 2.0)
		liq.material_override = ml
		w.add_child(liq)
	await _scatto("tubicino", 8)
	get_tree().quit()
