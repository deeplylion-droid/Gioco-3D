extends Node3D
# Prototipo: la sala vista dalla soglia, la cupola vera, il mare che ci passa sopra, lei che la accende.
var vetro := ShaderMaterial.new()
var overlay := ShaderMaterial.new()
var vetro2: ShaderMaterial
var cielo := ShaderMaterial.new()
var luna: DirectionalLight3D
var luce_mare: SpotLight3D
var luce_lei: SpotLight3D
var env: Environment
var cam: Camera3D
var ferro: MeshInstance3D
var lampade: Array[Light3D] = []
var cascate: Array[ShaderMaterial] = []
# i vetri rotti del GLB vero (centro x, z e quota del vetro)
const ROTTI := [[1.9, -2.7, 17.8], [-3.2, -8.9, 17.2], [-3.9, -8.2, 17.2], [6.8, -10.6, 15.5], [1.03, 5.45, 14.5], [1.03, -15.45, 14.5], [-6.66, 3.1, 14.5]]

func box(nome: String, misura: Vector3, pos: Vector3, col: Color, rough := 0.8, spec := 0.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var b := BoxMesh.new()
	b.size = misura
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic_specular = spec
	b.material = m
	mi.mesh = b
	add_child(mi)
	mi.position = pos
	return mi

func _ready() -> void:
	seed(7)
	# pavimento bagnato con la piscina a onde al centro
	for r in [[-20.0, -7.0, -24.0, 20.0], [7.0, 20.0, -24.0, 20.0], [-7.0, 7.0, 5.0, 20.0], [-7.0, 7.0, -24.0, -13.0]]:
		box("pav", Vector3(r[1] - r[0], 0.3, r[3] - r[2]), Vector3((r[0] + r[1]) / 2, -0.15, (r[2] + r[3]) / 2), Color(0.16, 0.18, 0.19), 0.22)
	box("fondo", Vector3(14, 0.3, 18), Vector3(0, -2.2, -4), Color(0.06, 0.16, 0.18), 0.5)
	var acqua := box("acqua", Vector3(14, 0.02, 18), Vector3(0, -0.35, -4), Color(0.01, 0.03, 0.035), 0.04, 0.9)
	acqua.name = "acqua"
	# muri
	for w in [[Vector3(0.3, 11.5, 44), Vector3(-20.15, 5.75, -2)], [Vector3(0.3, 11.5, 44), Vector3(20.15, 5.75, -2)], [Vector3(40, 11.5, 0.3), Vector3(0, 5.75, -24.15)]]:
		box("muro", w[0], w[1], Color(0.34, 0.38, 0.36), 0.7)
	for w in [[Vector3(19.4, 11.5, 0.2), Vector3(-10.3, 5.75, 20.1)], [Vector3(19.4, 11.5, 0.2), Vector3(10.3, 5.75, 20.1)], [Vector3(1.2, 9.3, 0.2), Vector3(0, 6.85, 20.1)]]:
		box("muro_sud", w[0], w[1], Color(0.34, 0.38, 0.36), 0.7)
	# soffitto con il buco della cupola
	var csg := CSGCombiner3D.new()
	add_child(csg)
	var cb := CSGBox3D.new()
	cb.size = Vector3(40, 0.4, 44)
	csg.add_child(cb)
	cb.position = Vector3(0, 11.7, -2)
	var cc := CSGCylinder3D.new()
	cc.radius = 13.0
	cc.height = 2.0
	cc.sides = 64
	cc.operation = CSGShape3D.OPERATION_SUBTRACTION
	csg.add_child(cc)
	cc.position = Vector3(0, 11.7, -5)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.10, 0.11, 0.12)
	cb.material = ms
	cc.material = ms
	for z in range(-23, 20, 3):
		for lato in [-1.0, 1.0]:
			var mezzo := 0.0 if absf(z + 5.0) >= 13.2 else sqrt(13.2 * 13.2 - (z + 5.0) * (z + 5.0))
			box("trave", Vector3(20.0 - mezzo, 0.45, 0.25), Vector3(lato * (mezzo + 20.0) / 2.0, 11.25, z), Color(0.05, 0.055, 0.06))
	for z in range(-22, 20, 4):
		for lato in [-1.0, 1.0]:
			box("fascia", Vector3(0.05, 0.25, 4.0), Vector3(lato * 19.95, 1.6, z), Color(0.35, 0.03, 0.02), 0.4)
			box("zoccolo", Vector3(0.06, 1.5, 3.9), Vector3(lato * 19.95, 0.75, z), Color(0.6, 0.62, 0.6), 0.3)
	# la vasca a scacchi e lei (sagoma provvisoria)
	for i in 12:
		for k in 2:
			box("scacco", Vector3(0.5, 0.5, 0.3), Vector3(-2.75 + i * 0.5, 0.25 + k * 0.5, 12.1), Color(0.03, 0.05, 0.2) if (i + k) % 2 == 0 else Color(0.75, 0.75, 0.72), 0.25)
	box("vasca", Vector3(6, 1.0, 4.0), Vector3(0, 0.5, 9.95), Color(0.2, 0.22, 0.3), 0.3)
	_lei()
	# struttura dei bimbi, lettini, cartelloni
	for p in [[Vector3(-14.6, 2.0, -19.6), Vector3(5.5, 0.2, 5)], [Vector3(-14.6, 4.2, -19.6), Vector3(4.0, 0.2, 4)]]:
		box("pedana", p[1], p[0], Color(0.5, 0.25, 0.08))
	for x in [-17.0, -12.2]:
		for z in [-22.0, -17.2]:
			box("palo", Vector3(0.22, 7.5, 0.22), Vector3(x, 3.75, z), Color(0.08, 0.2, 0.45))
	box("secchio", Vector3(1.6, 1.6, 1.6), Vector3(-14.4, 7.1, -21), Color(0.6, 0.1, 0.05))
	for p in [Vector3(-5.2, 0.35, 12.0), Vector3(5.4, 0.35, 11.0), Vector3(9.5, 0.35, 3.0), Vector3(9.8, 0.35, 0.5)]:
		box("lettino", Vector3(0.7, 0.12, 1.8), p, Color(0.7, 0.72, 0.7))
	# i bambini seduti sul bordo della piscina, col naso in su
	for z in [3.9, 3.15, 2.4, 0.9, 0.15, -0.6]:
		_bimbo(Vector3(-6.75, 0.0, z))
	# luci della sala: rosse e qualche neon
	for i in 9:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.035, 0.02)
		o.light_energy = 4.0
		o.omni_range = 7.0
		o.omni_attenuation = 1.8
		add_child(o)
		o.position = [Vector3(-19.4, 3.4, 12), Vector3(-19.4, 3.4, 0), Vector3(-19.4, 3.4, -12), Vector3(19.4, 3.4, 14), Vector3(19.4, 3.4, 2), Vector3(19.4, 3.4, -10), Vector3(-10, 3.4, -23.4), Vector3(2, 3.4, -23.4), Vector3(12, 3.4, -23.4)][i]
		lampade.append(o)
		var g := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		var gm := StandardMaterial3D.new()
		gm.emission_enabled = true
		gm.emission = Color(1.0, 0.1, 0.05)
		gm.emission_energy_multiplier = 6.0
		sm.material = gm
		g.mesh = sm
		add_child(g)
		g.position = o.position
	# la cupola vera
	var gltf := GLTFDocument.new()
	var st := GLTFState.new()
	gltf.append_from_file(ProjectSettings.globalize_path("res://sala_cupola.glb"), st)
	var cup := gltf.generate_scene(st) as Node3D
	add_child(cup)
	vetro.shader = load("res://cupola_campana.gdshader")
	overlay.shader = load("res://costole_accese.gdshader")
	for mi: MeshInstance3D in cup.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("vetro"):
			mi.set_surface_override_material(0, vetro)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			ferro = mi
			mi.material_overlay = overlay
	var g := MeshInstance3D.new()
	var sm2 := SphereMesh.new()
	sm2.radius = 13.0
	sm2.height = 13.0
	sm2.is_hemisphere = true
	sm2.radial_segments = 64
	sm2.rings = 48
	g.mesh = sm2
	vetro2 = vetro.duplicate()
	vetro2.set_shader_parameter("guscio", true)
	g.material_override = vetro2
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	g.scale = Vector3(1.0, 5.75 / 13.0, 1.0)
	g.position = Vector3(0, 12.55, -5)
	# ambiente come quello della sala (ambiente_sala.tres)
	env = Environment.new()
	cielo.shader = load("res://cielo_tempesta.gdshader")
	var sky := Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.06, 0.1, 0.11)
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.15
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.009
	env.volumetric_fog_albedo = Color(0.7, 0.78, 0.8)
	env.volumetric_fog_anisotropy = 0.3
	env.volumetric_fog_length = 56.0
	env.volumetric_fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	luna = DirectionalLight3D.new()
	luna.light_color = Color(0.55, 0.66, 1.0)
	luna.light_energy = 0.3
	luna.shadow_enabled = true
	luna.directional_shadow_max_distance = 70.0
	add_child(luna)
	luna.rotation_degrees = Vector3(-62, 25, 0)
	luce_mare = _faro(Color(0.25, 0.85, 0.78))
	luce_mare.light_projector = load_caustica()
	luce_lei = _faro(Color(1.0, 0.2, 0.55))
	var lamp := SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.66, 0.36)
	lamp.light_energy = 1.1
	lamp.spot_range = 8.0
	lamp.spot_angle = 26.0
	lamp.spot_attenuation = 0.9
	lamp.shadow_enabled = true
	add_child(lamp)
	lamp.position = Vector3(2.0, 3.7, 13.6)
	lamp.look_at(Vector3(0, 1.75, 11.8))
	cam = Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.position = Vector3(0, 1.6, 19.4)
	cam.current = true
	for r in ROTTI:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.cap_top = false
		cm.cap_bottom = false
		cm.top_radius = 0.34
		cm.bottom_radius = 0.5
		cm.height = r[2] + 0.3
		cm.radial_segments = 20
		cm.rings = 40
		var m := ShaderMaterial.new()
		m.shader = load("res://cascata.gdshader")
		m.set_shader_parameter("seme", r[0] * 3.1 + r[1])
		mi.mesh = cm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position = Vector3(r[0], r[2] / 2.0 - 0.15, r[1])
		cascate.append(m)
	_scatti.call_deferred()

func _faro(c: Color) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = c
	s.light_energy = 0.0
	s.spot_range = 60.0
	s.spot_angle = 44.0
	s.spot_attenuation = 0.4
	s.spot_angle_attenuation = 0.6
	s.shadow_enabled = true
	s.shadow_blur = 1.5
	s.light_size = 0.4
	s.light_volumetric_fog_energy = 1.6
	add_child(s)
	s.position = Vector3(0, 36, -5)
	s.rotation_degrees = Vector3(-90, 0, 0)
	return s

func load_caustica() -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://caustica.png"))
	return ImageTexture.create_from_image(img)

func _lei() -> void:
	var gltf := GLTFDocument.new()
	var st := GLTFState.new()
	gltf.append_from_file(ProjectSettings.globalize_path("res://medusa.glb"), st)
	var m := gltf.generate_scene(st) as Node3D
	add_child(m)
	m.position = Vector3(0, 0, 10.15)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation("affacciata"):
		ap.play("affacciata")
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(i) as BaseMaterial3D
			if mt:
				mt.roughness = minf(mt.roughness, 0.35)

func _bimbo(p: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.055)
	m.roughness = 0.6
	for d in [[Vector3(0, 0.3, 0), Vector3(0.15, 0.28, 0.13), 0], [Vector3(0, 0.68, 0.0), Vector3(0.13, 0.13, 0.13), 1], [Vector3(-0.17, 0.62, 0.05), Vector3(0.045, 0.26, 0.045), 0], [Vector3(0.17, 0.62, 0.05), Vector3(0.045, 0.26, 0.045), 0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = CapsuleMesh.new() if d[2] == 0 else (BoxMesh.new() as Mesh)
		mi.material_override = m
		add_child(mi)
		mi.position = p + d[0]
		mi.scale = d[1] as Vector3 * (1.9 if d[2] == 0 else 2.0)

func stato(d: Dictionary) -> void:
	for k in ["mare", "scola", "campana", "battito", "occhio"]:
		vetro2.set_shader_parameter(k, d.get(k, 0.0))
	vetro2.set_shader_parameter("pupilla", d.get("pupilla", 0.2))
	vetro2.set_shader_parameter("guarda", d.get("guarda", Vector2.ZERO))
	vetro.set_shader_parameter("mare", d.get("mare", 0.0))
	vetro.set_shader_parameter("scola", d.get("scola", 0.0))
	vetro.set_shader_parameter("lampo", d.get("lampo", 0.0))
	vetro.set_shader_parameter("campana", d.get("campana", 0.0))
	vetro.set_shader_parameter("battito", d.get("battito", 0.0))
	vetro.set_shader_parameter("occhio", d.get("occhio", 0.0))
	vetro.set_shader_parameter("pupilla", d.get("pupilla", 0.2))
	vetro.set_shader_parameter("guarda", d.get("guarda", Vector2.ZERO))
	overlay.set_shader_parameter("campana", d.get("campana", 0.0))
	overlay.set_shader_parameter("battito", d.get("battito", 0.0))
	cielo.set_shader_parameter("lampo", d.get("lampo", 0.0))
	cielo.set_shader_parameter("fulmine", 1.0 if d.get("lampo", 0.0) > 0.3 else 0.0)
	cielo.set_shader_parameter("fulmine_seme", 3.7)
	cielo.set_shader_parameter("lampo_dir", Vector3(-0.35, 0.75, -0.75).normalized())
	luna.light_energy = lerpf(0.3, 0.0, d.get("mare", 0.0) * (1.0 - float(d.get("scola", 0.0)))) + 6.0 * float(d.get("lampo", 0.0))
	luce_mare.light_energy = d.get("luce_mare", 0.0)
	luce_lei.light_energy = d.get("luce_lei", 0.0)
	luce_lei.position.x = d.get("sposta", 0.0)
	for m in cascate:
		m.set_shader_parameter("forza", d.get("cascate", 0.0))
		m.set_shader_parameter("lei", float(d.get("campana", 0.0)) * 0.7)
		m.set_shader_parameter("battito_giu", d.get("giu", -1.0))
	var pc: Vector3 = d.get("cam", Vector3(0, 1.6, 19.4))
	cam.position = pc
	cam.fov = d.get("fov", 75.0)
	cam.rotation_degrees = Vector3(d.get("su", 14.0), 0, d.get("rollio", 0.0))
	env.ambient_light_color = Color(0.06, 0.1, 0.11).lerp(Color(0.02, 0.07, 0.075), d.get("mare", 0.0))
	for l in lampade:
		l.light_energy = 4.0 * float(d.get("rosse", 1.0))

func _scatti() -> void:
	var passi := {
		"A_campana": {"su": 24.0, "mare": 1.0, "luce_mare": 0.7, "campana": 1.0, "battito": 0.74, "giu": 0.25, "luce_lei": 12.0, "rosse": 0.0, "sposta": 1.0, "cam": Vector3(0.5, 1.6, 16.2), "cascate": 0.8, "fov": 82.0},
		"B_occhio": {"su": 26.0, "mare": 1.0, "luce_mare": 0.25, "campana": 0.10, "battito": 1.0, "occhio": 1.0, "pupilla": 0.27, "guarda": Vector2(0.02, 0.13), "luce_lei": 4.0, "rosse": 0.0, "cam": Vector3(0.5, 1.6, 16.2), "cascate": 0.35, "fov": 82.0},
		"C_occhio_vicino": {"su": 52.0, "mare": 1.0, "luce_mare": 0.25, "campana": 0.10, "battito": 1.0, "occhio": 1.0, "pupilla": 0.27, "guarda": Vector2(-0.03, 0.15), "luce_lei": 5.0, "rosse": 0.0, "cam": Vector3(3.6, 1.6, 10.5), "cascate": 0.3, "fov": 84.0},
	}
	var solo := OS.get_cmdline_user_args()
	for nome in passi:
		if not solo.is_empty() and not solo.has(nome):
			continue
		stato(passi[nome])
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://scatto_%s.png" % nome)
		print("SCATTO ", nome, " media ", _media(img))
	get_tree().quit()

func _media(img: Image) -> float:
	var k := img.duplicate() as Image
	k.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	return k.get_pixel(0, 0).get_luminance()
