extends Node3D
## Un pezzo di canale come nel tunnel: l'acqua di oggi (acqua_fiume.tres) contro la stessa ottica delle vasche.
const A := "res://addons/acqua/"
const N := "res://addons/acqua2/"
var arg := {}
var mats: Array[ShaderMaterial] = []
var acqua: MeshInstance3D
var cam: Camera3D

func _mat(p: String, tinta: Color) -> ShaderMaterial:
	var m := (load(p) as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("albedo_tint", tinta); mats.append(m); return m
func _box(s: Vector3, p: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.position = p; add_child(mi)
func _scatta(nome: String, attesa := 6) -> void:
	for i in attesa:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(String(arg.get("out", "/tmp/x")) + "_" + nome + ".jpg", 0.93)
	print("scatto ", nome, " ", Time.get_ticks_msec())

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1); arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.001, 0.002, 0.003)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.05, 0.1, 0.13); env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.set("tonemap_agx_contrast", 1.15)
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var muro := _mat(A + "materials/piastrelle_vasca.tres", Color(0.34, 0.52, 0.56))
	var suolo := _mat(A + "materials/pavimento_bagnato.tres", Color(0.5, 0.5, 0.48)); suolo.set_shader_parameter("puddle_amount", 0.35)
	var fondo := _mat(A + "materials/piastrelle_vasca.tres", Color(0.4, 0.56, 0.6))
	for z in 7:
		var zc := -4.0 - z * 6.0
		_box(Vector3(0.3, 4.6, 6.0), Vector3(-3.55, 2.0, zc), muro); _box(Vector3(0.3, 4.6, 6.0), Vector3(3.55, 2.0, zc), muro)
		_box(Vector3(7.4, 0.3, 6.0), Vector3(0, 4.3, zc), muro)
		_box(Vector3(1.4, 1.2, 6.0), Vector3(-2.7, -0.18, zc), suolo); _box(Vector3(1.4, 1.2, 6.0), Vector3(2.7, -0.18, zc), suolo)
		_box(Vector3(4.0, 0.2, 6.0), Vector3(0, -0.7, zc), fondo)
		var lato := -1.0 if z % 2 == 0 else 1.0
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.72, 0.42) if z % 3 != 2 else Color(0.45, 0.9, 1.0); l.light_energy = 2.2; l.omni_range = 6.0; l.omni_attenuation = 1.4
		l.position = Vector3(lato * 3.2, 2.3, zc); add_child(l)
		var g := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.18; g.mesh = sm
		var em := StandardMaterial3D.new(); em.emission_enabled = true; em.emission = l.light_color; em.emission_energy_multiplier = 7.0; g.material_override = em
		g.position = Vector3(lato * 3.33, 2.3, zc); add_child(g)
	acqua = MeshInstance3D.new()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 16; var nz := 168
	for i in nz:
		for j in nx:
			var q := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u := float(j + c[0]) / nx; var v := float(i + c[1]) / nz
				q.append([Vector3(lerpf(-2.0, 2.0, u), 0.0, -1.0 - v * 42.0), Vector2(v * 42.0 / 5.0, u)])
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP); st.set_uv(q[k][1]); st.add_vertex(q[k][0])
	st.generate_tangents()
	acqua.mesh = st.commit(); acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; acqua.layers = WaterBody.WATER_LAYER; add_child(acqua)
	cam = Camera3D.new(); cam.fov = 62.0; cam.near = 0.05; add_child(cam)
	cam.position = Vector3(2.5, 2.02, -1.2); cam.look_at(Vector3(-0.6, 0.35, -11.0)); cam.current = true
	_prova.call_deferred()

func _prova() -> void:
	var m := ShaderMaterial.new(); m.shader = load(A + "shaders/water_flow.gdshader")
	for p in [["normal_a", "water_normal_a.png"], ["normal_b", "water_normal_b.png"], ["foam_tex", "foam.png"]]:
		m.set_shader_parameter(p[0], load(A + "textures/" + p[1]))
	# i valori veri di assets/fiume_lento/acqua_fiume.tres
	for p in {"flow_speed": 2.2, "uv_length_scale": 5.0, "use_local_xz": false, "ribbon_width": 3.2, "wave_strength": 0.35, "roughness": 0.16, "water_tint": Color(0.36, 0.5, 0.48), "absorption": 0.35, "refraction_strength": 0.02, "foam_color": Color(0.74, 0.76, 0.75), "foam_amount": 0.5, "edge_foam": 0.5, "reflection_color": Color(0.02, 0.02, 0.025)}:
		m.set_shader_parameter(p, {"flow_speed": 2.2, "uv_length_scale": 5.0, "use_local_xz": false, "ribbon_width": 3.2, "wave_strength": 0.35, "roughness": 0.16, "water_tint": Color(0.36, 0.5, 0.48), "absorption": 0.35, "refraction_strength": 0.02, "foam_color": Color(0.74, 0.76, 0.75), "foam_amount": 0.5, "edge_foam": 0.5, "reflection_color": Color(0.02, 0.02, 0.025)}[p])
	acqua.material_override = m
	await _scatta("1_oggi", 12)
	for x in mats:
		x.shader = load(N + "bagnato2.gdshader")
	var img := Image.create_empty(12, 1, false, Image.FORMAT_RGBAF)
	RenderingServer.global_shader_parameter_set("water_rimbalzo_tex", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set("water_lei", Vector4(0, -13, 3, 0)); RenderingServer.global_shader_parameter_set("water_lei_stato", Vector4(0, 0, 0, 0))
	var n := ShaderMaterial.new(); n.shader = load(N + "corrente2.gdshader"); n.set_shader_parameter("foam_tex", load(A + "textures/foam.png"))
	n.set_shader_parameter("corrente", Vector2(0, 0.9))
	acqua.material_override = n
	await _scatta("2_calma", 8)
	# lei arriva dal fondo: la gobba e la luce sotto il pelo, la chiazza ferma davanti
	n.set_shader_parameter("corpo", Vector4(0.1, -11.0, 1.5, 0.16))
	var lei := WaterGlowLight.new(); lei.light_color = Color(1.0, 0.45, 0.75); lei.light_energy = 2.6; lei.omni_range = 5.5; lei.glow_strength = 2.4; lei.glow_radius = 6.0; lei.shadow_enabled = false
	lei.position = Vector3(0.1, -0.35, -11.0); add_child(lei)
	RenderingServer.global_shader_parameter_set("water_lei", Vector4(0.1, -11.0, 3.4, 1.0))
	await _scatta("3_lei", 8)
	get_tree().quit()
