extends Node3D
## Stanzetta di prova: una vasca, una lampada rossa, un neon, la luce rosa di lei sott'acqua. Confronta l'acqua di oggi e la nuova.
const A := "res://addons/acqua/"
const N := "res://addons/acqua2/"
var arg := {}
var mats: Array[ShaderMaterial] = []
var wb: WaterBody
var lei_oggi: OmniLight3D
var lei_nuova: WaterGlowLight
var cam: Camera3D
var rimb: Image
var rimb_tex: ImageTexture

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.002, 0.003, 0.004)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.06, 0.1, 0.11)
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.set("tonemap_agx_contrast", 1.15)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var muro := _mat(A + "materials/piastrelle_vasca.tres", Color(0.62, 0.66, 0.66))
	var vasca := _mat(A + "materials/piastrelle_vasca.tres", Color(0.5, 0.62, 0.66))
	var suolo := _mat(A + "materials/pavimento_bagnato.tres", Color(0.6, 0.6, 0.58))
	var soff := _mat(A + "materials/pavimento_bagnato.tres", Color(0.5, 0.52, 0.52)); soff.set_shader_parameter("puddle_amount", 0.0); soff.set_shader_parameter("base_wetness", 0.1)
	# stanza 8 x 7, alta 3,2; vasca x -2.6..2.6, z -2.4..1.6, fondo -1.3
	_box(Vector3(8.4, 0.2, 7.4), Vector3(0, 3.3, 0), soff)
	_box(Vector3(8.4, 3.4, 0.2), Vector3(0, 1.6, -3.6), muro)
	_box(Vector3(8.4, 3.4, 0.2), Vector3(0, 1.6, 3.6), muro)
	_box(Vector3(0.2, 3.4, 7.4), Vector3(-4.1, 1.6, 0), muro)
	_box(Vector3(0.2, 3.4, 7.4), Vector3(4.1, 1.6, 0), muro)
	_box(Vector3(8.0, 1.5, 1.1), Vector3(0, -0.75, -2.95), suolo)
	_box(Vector3(8.0, 1.5, 1.9), Vector3(0, -0.75, 2.55), suolo)
	_box(Vector3(1.4, 1.5, 4.0), Vector3(-3.3, -0.75, -0.4), suolo)
	_box(Vector3(1.4, 1.5, 4.0), Vector3(3.3, -0.75, -0.4), suolo)
	_box(Vector3(5.2, 0.2, 4.0), Vector3(0, -1.4, -0.4), vasca)
	for r in [[Vector3(5.24, 1.3, 0.04), Vector3(0, -0.65, -2.38)], [Vector3(5.24, 1.3, 0.04), Vector3(0, -0.65, 1.58)], [Vector3(0.04, 1.3, 4.0), Vector3(-2.58, -0.65, -0.4)], [Vector3(0.04, 1.3, 4.0), Vector3(2.58, -0.65, -0.4)]]:
		_box(r[0], r[1], vasca)
	var rossa := OmniLight3D.new(); rossa.light_color = Color(1, 0.035, 0.02); rossa.light_energy = float(arg.get("rossa", "3.0")); rossa.omni_range = 7.0; rossa.omni_attenuation = 1.8
	rossa.position = Vector3(1.6, 2.35, -3.35); add_child(rossa)
	var globo := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; globo.mesh = sm
	var em := StandardMaterial3D.new(); em.albedo_color = Color(0.3, 0.02, 0.01); em.emission_enabled = true; em.emission = Color(1, 0.06, 0.03); em.emission_energy_multiplier = 9.0; globo.material_override = em
	globo.position = Vector3(1.6, 2.35, -3.47); add_child(globo)
	var neon := SpotLight3D.new(); neon.light_color = Color(0.78, 1.0, 0.9); neon.light_energy = float(arg.get("neon", "1.6")); neon.spot_range = 7.0; neon.spot_angle = 48.0; neon.spot_attenuation = 1.3
	neon.position = Vector3(-1.4, 3.1, -0.6); neon.rotation_degrees = Vector3(-90, 0, 0); neon.shadow_enabled = false; add_child(neon)
	wb = WaterBody.new(); wb.size = Vector2(5.2, 4.0); wb.bottom = -1.3; wb.max_level = -0.02; wb.level = -0.12
	wb.style = load(A + "presets/stile_3_scura.tres").duplicate()
	wb.env_box_min = Vector3(-4, -1.3, -3.5); wb.env_box_max = Vector3(4, 3.2, 3.5)
	add_child(wb); wb.position = Vector3(0, 0, -0.4)
	lei_oggi = OmniLight3D.new(); _rosa(lei_oggi); add_child(lei_oggi)
	cam = Camera3D.new(); cam.fov = 62.0; cam.near = 0.05; add_child(cam)
	if arg.has("vicino"):
		cam.position = Vector3(-1.5, 1.35, 2.3); cam.look_at(Vector3(0.75, -0.05, -1.2))
	elif arg.has("soffitto"):
		cam.position = Vector3(-2.7, 1.2, 2.6); cam.look_at(Vector3(0.9, 1.75, -1.4))
	else:
		cam.position = Vector3(-2.9, 1.55, 2.9); cam.look_at(Vector3(0.7, 0.55, -1.6))
	cam.current = true
	rimb = Image.create_empty(12, 1, false, Image.FORMAT_RGBAF); rimb_tex = ImageTexture.create_from_image(rimb)
	RenderingServer.global_shader_parameter_set("water_rimbalzo_tex", rimb_tex)
	_prova.call_deferred()

func _rosa(l: OmniLight3D) -> void:
	l.light_color = Color(1.0, 0.45, 0.75); l.light_energy = 2.6; l.omni_range = 4.5; l.shadow_enabled = false
	l.position = Vector3(0.8, -0.72, -0.9)

func _mat(p: String, tinta: Color) -> ShaderMaterial:
	var m := (load(p) as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("albedo_tint", tinta); mats.append(m); return m

func _box(s: Vector3, p: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.position = p; add_child(mi)

func _nuova(si: bool) -> void:
	for m in mats:
		m.shader = load(N + "bagnato2.gdshader" if si else A + "shaders/wet_surface.gdshader")
	wb.material.shader = load(N + "superficie2.gdshader" if si else A + "shaders/water_surface.gdshader")
	wb.material.set_shader_parameter("onde_rect", Vector4(0, -0.4, 2.6, 2.0))
	wb.material.set_shader_parameter("onde_scala", 2.0)
	wb.material.set_shader_parameter("onde_forza", 0.9)

func _lei(x: float, z: float, raggio: float, presenza: float, arrivo: float, fiato: float) -> void:
	RenderingServer.global_shader_parameter_set("water_lei", Vector4(x, z, raggio, presenza))
	RenderingServer.global_shader_parameter_set("water_lei_stato", Vector4(arrivo, fiato, wb.level, 0.0))

func _scatta(nome: String, attesa := 6) -> void:
	for i in attesa:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(String(arg.get("out", "/tmp/x")) + "_" + nome + ".jpg", 0.93)
	print("scatto ", nome, " ", Time.get_ticks_msec())

func _prova() -> void:
	var quali: PackedStringArray = String(arg.get("quali", "oggi,volume,calma,presenza,arrivo,fiato")).split(",")
	WaterManager.time_running = true
	if "oggi" in quali:
		await _scatta("1_oggi", 12)
	# 2: la stessa luce, registrata come luce immersa (una riga di codice)
	lei_nuova = WaterGlowLight.new(); _rosa(lei_nuova); lei_nuova.glow_strength = float(arg.get("forza", "2.0")); lei_nuova.glow_radius = 5.0
	lei_oggi.visible = false; add_child(lei_nuova)
	if "volume" in quali:
		await _scatta("2_volume", 6)
	_nuova(true)
	var st: WaterStyle = wb.style
	st.absorption = Vector3(0.95, 0.24, 0.20); st.turbidity = 0.16; st.scatter_color = Color(0.03, 0.16, 0.17); st.scatter_ambient = 0.012; st.reflection_strength = 1.4
	rimb.set_pixel(0, 0, Color(0.30, 0.42, 0.40, 2.4)); rimb_tex.update(rimb)
	if "calma" in quali:
		lei_nuova.visible = false
		RenderingServer.global_shader_parameter_set("water_nave", Vector4(0.012, 0.004, 0.02, 0.4))
		_lei(0.8, -0.9, 1.6, 0.0, 0.0, 0.0)
		await _scatta("3_calma", 6)
		lei_nuova.visible = true
	rimb.set_pixel(0, 0, Color(0.10, 0.14, 0.13, 2.4)); rimb_tex.update(rimb)
	if "presenza" in quali:
		_lei(0.8, -0.9, 1.7, 1.0, 0.0, 0.0)
		await _scatta("4_presenza", 6)
	if "arrivo" in quali:
		_lei(0.8, -0.9, 0.6, 0.0, 1.0, 0.0)
		await _scatta("5_arrivo", 6)
	if "fiato" in quali:
		_lei(0.8, -0.9, 1.7, 1.0, 0.6, 1.0)
		RenderingServer.global_shader_parameter_set("water_nave", Vector4.ZERO)
		await _scatta("6_fiato", 6)
	get_tree().quit()
