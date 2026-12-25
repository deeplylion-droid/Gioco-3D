extends "res://scatta.gd"

func _vai() -> void:
	linee = BaseGola.linee()
	var im := Image.load_from_file("res://rumore.png"); im.convert(Image.FORMAT_R8); im.generate_mipmaps(); rumore = ImageTexture.create_from_image(im)
	rad = Node3D.new(); root.add_child(rad)
	var we := WorldEnvironment.new(); env = Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.05, 0.06, 0.08); env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.4
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.02; env.volumetric_fog_length = 40; env.volumetric_fog_albedo = Color(0.72, 0.76, 0.8)
	we.environment = env; rad.add_child(we)
	cam = Camera3D.new(); cam.fov = 74; cam.near = 0.05; cam.far = 900; rad.add_child(cam); cam.current = true
	for a in OS.get_cmdline_user_args():
		if has_method(a): await call(a)
	quit()

func tubo(l: PackedVector3Array, s0: float, s1: float, a: Color, b: Color) -> MeshInstance3D:
	var mt := materiale(); mt.set_shader_parameter("colore_a", a); mt.set_shader_parameter("colore_b", b)
	var tb := MeshInstance3D.new(); tb.mesh = BaseGola.tubo(l, s0, s1); tb.material_override = mt; rad.add_child(tb)
	tb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return tb

func faro_lei(e: float) -> SpotLight3D:
	var luce := SpotLight3D.new(); luce.light_color = Color(1.0, 0.24, 0.55); luce.spot_angle = 60; luce.spot_range = 45; luce.spot_attenuation = 0.4; luce.spot_angle_attenuation = 0.4
	luce.shadow_enabled = true; luce.shadow_bias = 0.03; luce.shadow_normal_bias = 0.8; luce.light_volumetric_fog_energy = 0.7; luce.light_energy = e; rad.add_child(luce); return luce

func pulisci() -> void:
	for c in rad.get_children():
		if c != cam and not c is WorldEnvironment: c.queue_free()
	await process_frame

func curva() -> void:
	var l: PackedVector3Array = linee["G1"]; var s := 160.0
	var tb := tubo(l, 100, 215, Color(0.80, 0.78, 0.68), Color(0.10, 0.52, 0.55)); var mt := tb.material_override as ShaderMaterial
	var corpo := BaseGola.corpo(); rad.add_child(corpo)
	var fr := BaseGola.telaio(l, s); corpo.global_transform = Transform3D(fr, BaseGola.punto(l, s) - fr.y * BaseGola.R)
	var luce := faro_lei(9.0); var mani := BaseGola.mani(); rad.add_child(mani)
	metti_camera(l, s, 0.0, 0.62, -1.0)
	for d in [14.0, 7.0, 3.4]:
		var sl: float = s - d; mt.set_shader_parameter("lei_s", sl)
		var fl := BaseGola.telaio(l, sl); var c := BaseGola.punto(l, sl)
		luce.global_position = c - fl.y * 0.05; luce.look_at(BaseGola.punto(l, sl + 8.0), Vector3.UP); mani.global_transform = Transform3D(fl, c)
		await scatto("curva_%02d" % int(d), 6)
	await pulisci()

## La sua sagoma: solo volumi (il modello vero non e in questa cartella): serve a provare luce e composizione.
func sagoma(braccia: String) -> Node3D:
	var n := Node3D.new(); rad.add_child(n)
	var pelle := StandardMaterial3D.new(); pelle.albedo_color = Color(0.36, 0.38, 0.62); pelle.roughness = 0.12; pelle.rim_enabled = true; pelle.rim = 0.6; pelle.rim_tint = 0.4
	var capelli := StandardMaterial3D.new(); capelli.albedo_color = Color(0.62, 0.48, 0.55); capelli.roughness = 0.2; capelli.rim_enabled = true; capelli.rim = 0.8
	var testa := SphereMesh.new(); testa.radius = 0.36; testa.height = 0.78
	BaseGola.pezzo(n, testa, Transform3D(Basis(), Vector3(0, 0, 0)), false, pelle)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 26:
		var a := lerpf(-2.5, 2.5, i / 25.0)
		var m := BaseGola.capsula(0.055 + rng.randf() * 0.045, 0.45 + rng.randf() * 0.3)
		BaseGola.pezzo(n, m, Transform3D(Basis(Vector3.BACK, -a * 0.55 + rng.randf_range(-0.25, 0.25)), Vector3(sin(a) * 0.40, cos(a) * 0.36 + (0.0 if absf(a) < 1.6 else -0.16), -0.05 + rng.randf_range(-0.08, 0.1))), false, capelli)
	var occ := SphereMesh.new(); occ.radius = 0.235; occ.height = 0.47
	var mi := ShaderMaterial.new(); mi.shader = load("res://iride.gdshader"); mi.set_shader_parameter("rumore", rumore)
	BaseGola.pezzo(n, occ, Transform3D(Basis(), Vector3(0, -0.02, 0.21)), false, mi).name = "occhio"
	BaseGola.pezzo(n, BaseGola.capsula(0.17, 0.95), Transform3D(Basis(), Vector3(0, -0.72, -0.12)), false, pelle)
	for sg in [-1.0, 1.0]:
		var spalla := Vector3(0.22 * sg, -0.48, -0.08); var gomito: Vector3; var mano: Vector3
		if braccia == "aperte": gomito = Vector3(0.72 * sg, -0.42, 0.16); mano = Vector3(1.12 * sg, -0.10, 0.48)
		else: gomito = Vector3(0.48 * sg, -0.30 + 0.12 * sg, 0.30); mano = Vector3(0.50 * sg, -0.02 + 0.22 * sg, 0.86)
		for cc in [[spalla, gomito, 0.055], [gomito, mano, 0.045]]:
			var v: Vector3 = cc[1] - cc[0]; var m := BaseGola.capsula(cc[2], v.length() + 0.08)
			BaseGola.pezzo(n, m, Transform3D(Basis(Quaternion(Vector3.UP, v.normalized())), (cc[0] + cc[1]) * 0.5), false, pelle)
		var av := (mano - gomito).normalized()
		for i in 5:
			var w := (av + Vector3(-0.55 + 0.28 * i, 0.5 - 0.1 * absf(i - 2.0), 0.0) * 0.8).normalized(); var lung := 0.26 if i in [1, 2, 3] else 0.2
			BaseGola.pezzo(n, BaseGola.capsula(0.018, lung), Transform3D(Basis(Quaternion(Vector3.UP, w)), mano + w * lung * 0.55), false, pelle)
	return n

func spalle() -> void:
	env.volumetric_fog_density = 0.05
	var l: PackedVector3Array = linee["G3"]; var s := 72.0
	var tb := tubo(l, 40, 95, Color(0.10, 0.52, 0.55), Color(0.80, 0.78, 0.68)); var mt := tb.material_override as ShaderMaterial
	for d in [6.5, 2.4]:
		var sl: float = s - d; mt.set_shader_parameter("lei_s", sl - 0.8); mt.set_shader_parameter("lei_forza", 1.4)
		var lei := sagoma("tubo"); var f := BaseGola.telaio(l, sl); var c := BaseGola.punto(l, sl)
		lei.global_transform = Transform3D(Basis(-f.x, f.y, -f.z).scaled(Vector3.ONE * 0.98), c + f.y * 0.10)
		# la campana come un tappo di gelatina che riempie il tubo dietro di lei: e la sua luce
		var camp := MeshInstance3D.new(); var sf := SphereMesh.new(); sf.radius = 0.76; sf.height = 1.5; camp.mesh = sf
		var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.9, 0.3, 0.6); mc.emission_enabled = true; mc.emission = Color(1.0, 0.24, 0.55); mc.emission_energy_multiplier = 0.8; camp.material_override = mc
		camp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rad.add_child(camp); camp.global_position = BaseGola.punto(l, sl - 1.7)
		var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.24, 0.55); o.light_energy = 2.6; o.omni_range = 9; o.shadow_enabled = true; o.light_volumetric_fog_energy = 2.0; rad.add_child(o); o.global_position = BaseGola.punto(l, sl - 0.75) + f.y * 0.3
		metti_camera(l, s, 0.12, 0.62, 2.0, true)
		(lei.get_node("occhio") as MeshInstance3D).material_override.set_shader_parameter("luce", 0.35); (lei.get_node("occhio") as MeshInstance3D).material_override.set_shader_parameter("pupilla", 0.20)
		await scatto("spalle_%02d" % int(d), 7)
		lei.queue_free(); camp.queue_free(); o.queue_free()
	env.volumetric_fog_density = 0.02
	await pulisci()

func braccia() -> void:
	env.volumetric_fog_density = 0.008
	var l: PackedVector3Array = linee["G4"]; var fine := 174.0
	var tb := tubo(l, 120, fine, Color(0.80, 0.78, 0.68), Color(0.10, 0.52, 0.55)); var mt := tb.material_override as ShaderMaterial
	mt.set_shader_parameter("lei_forza", 0.0); mt.set_shader_parameter("fuori", 0.0); mt.set_shader_parameter("acqua", 0.45); mt.set_shader_parameter("v_acqua", 4.0)
	var f := BaseGola.telaio(l, fine - 0.5); var c := BaseGola.punto(l, fine)
	var lei := sagoma("aperte"); lei.global_transform = Transform3D(Basis(-f.x, f.y, -f.z).rotated(f.z, 0.22), c - f.z * 2.6 + f.y * 0.28)
	var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.30, 0.58); o.light_energy = 22.0; o.omni_range = 26; o.omni_attenuation = 0.7; o.shadow_enabled = true; o.light_volumetric_fog_energy = 2.2; rad.add_child(o); o.global_position = c - f.z * 4.4 + f.y * 0.35
	var fondo := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 1.9; q.height = 3.8; fondo.mesh = q
	var mf := StandardMaterial3D.new(); mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mf.albedo_color = Color(0.62, 0.10, 0.28); fondo.material_override = mf; fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rad.add_child(fondo); fondo.global_position = c - f.z * 7.0
	mt.set_shader_parameter("fine_s", fine); mt.set_shader_parameter("fine_forza", 0.55)
	(lei.get_node("occhio") as MeshInstance3D).material_override.set_shader_parameter("luce", 0.55)
	for v in [[147.0, 60.0], [160.0, 48.0], [168.5, 44.0]]:
		cam.fov = v[1]; metti_camera(l, v[0], 0.0, 0.62, 0.0)
		await scatto("braccia_%02d" % int(fine - v[0]), 7)
	cam.fov = 74
	env.volumetric_fog_density = 0.02
	await pulisci()

func fuori() -> void:
	var l: PackedVector3Array = linee["G1"]; var s := 120.0
	var tb := tubo(l, 96, 146, Color(0.80, 0.78, 0.68), Color(0.10, 0.52, 0.55)); var mt := tb.material_override as ShaderMaterial
	mt.set_shader_parameter("fuori", 0.0); mt.set_shader_parameter("gonfia", 0.16); mt.set_shader_parameter("rosa_avanti", 3.2); mt.set_shader_parameter("lei_forza", 2.6)
	mt.set_shader_parameter("lei_s", s)
	var f := BaseGola.telaio(l, s); var c := BaseGola.punto(l, s)
	var luce := SpotLight3D.new(); luce.light_color = Color(1.0, 0.66, 0.36); luce.light_energy = 10; luce.spot_range = 24; luce.spot_angle = 40; luce.shadow_enabled = true; rad.add_child(luce)
	luce.global_position = c + f.y * 5.0 + f.x * 5.0 - f.z * 5.0; luce.look_at(c - f.z * 2.0, Vector3.UP)
	cam.global_position = c + f.x * 5.2 + f.y * 0.4 - f.z * 5.5; cam.look_at(c + f.z * 0.4, Vector3.UP)
	await scatto("gola_fuori", 6)
	await pulisci()

func anello() -> void:
	var l: PackedVector3Array = linee["G2"]
	var cielo := ShaderMaterial.new(); cielo.shader = load("res://cielo_tempesta.gdshader")
	var sky := Sky.new(); sky.sky_material = cielo; sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.volumetric_fog_enabled = false
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var tb := MeshInstance3D.new(); tb.mesh = BaseGola.tubo(l, 128, 224); var mt := ShaderMaterial.new(); mt.shader = load("res://acrilico.gdshader"); mt.set_shader_parameter("rumore", rumore); tb.material_override = mt; rad.add_child(tb)
	var ps := BaseGola.punto(l, 196.0); var f := BaseGola.telaio(l, 196.0)
	var mare := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(700, 700); pm.subdivide_width = 220; pm.subdivide_depth = 220; mare.mesh = pm
	var mm := ShaderMaterial.new(); mm.shader = load("res://mare.gdshader"); mm.set_shader_parameter("rumore", rumore); mare.material_override = mm; rad.add_child(mare)
	mare.global_position = Vector3(ps.x, ps.y - 46.0, ps.z)
	var oc := ps - f.z * 46.0 + f.x * 40.0
	mm.set_shader_parameter("occhio", Vector2(oc.x, oc.z)); mm.set_shader_parameter("guarda", Vector2(ps.x - oc.x, ps.z - oc.z).limit_length(9.0))
	# lo scafo: un muro nero con le file di oblo accesi
	var sc := BaseGola.punto(l, 128.0); var fs := BaseGola.telaio(l, 128.0)
	var scafo := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(400, 110, 2); scafo.mesh = bx; var ms := StandardMaterial3D.new(); ms.albedo_color = Color(0.10, 0.12, 0.14); ms.roughness = 0.5; scafo.material_override = ms; rad.add_child(scafo)
	scafo.global_transform = Transform3D(Basis(fs.x, Vector3.UP, fs.x.cross(Vector3.UP)), Vector3(sc.x, ps.y - 6.0, sc.z) + fs.z * 1.2)
	var lampo := DirectionalLight3D.new(); lampo.light_color = Color(0.74, 0.82, 1.0); rad.add_child(lampo); lampo.look_at_from_position(Vector3.ZERO, Vector3(-0.35, -0.8, 0.45), Vector3.UP)
	metti_camera(l, 196.0, -0.5, 0.62, -20.0); cam.rotate(Vector3.UP, deg_to_rad(-24))
	for v in [["anello_buio", 0.0, 0.0], ["anello_lampo", 1.0, 0.0], ["anello_occhio", 0.45, 1.0]]:
		lampo.light_energy = 0.03 + 1.6 * v[1]; cielo.set_shader_parameter("lampo", v[1]); cielo.set_shader_parameter("lampo_dir", Vector3(0.35, 0.6, -0.45)); cielo.set_shader_parameter("fulmine", 1.0 if v[1] > 0.9 else 0.0)
		mm.set_shader_parameter("lampo", v[1]); mm.set_shader_parameter("apre", v[2]); mt.set_shader_parameter("lampo", v[1])
		await scatto(v[0], 5)
	env.background_mode = Environment.BG_COLOR; env.volumetric_fog_enabled = true
	await pulisci()

## Il gomito: un dritto e una curva stretta. La parete ti viene in faccia e porta la tua ombra (lei dietro, in alto).
func gomito() -> void:
	var l := PackedVector3Array(); var p := Vector3.ZERO; var h := 0.0
	for i in 60: l.append(p); p += Vector3(cos(h), -0.05, -sin(h)) * 0.5
	for i in 8: h += deg_to_rad(80.0 / 8.0); l.append(p); p += Vector3(cos(h), -0.05, -sin(h)) * 0.5
	for i in 40: l.append(p); p += Vector3(cos(h), -0.05, -sin(h)) * 0.5
	var tb := tubo(l, 1, 50, Color(0.80, 0.78, 0.68), Color(0.80, 0.78, 0.68)); var mt := tb.material_override as ShaderMaterial
	mt.set_shader_parameter("fuori", 0.0)
	var luce := faro_lei(20.0); luce.spot_attenuation = 0.2; var mani := BaseGola.mani(); rad.add_child(mani); var corpo := BaseGola.corpo(); rad.add_child(corpo)
	for v in [[20.0, 12.0, 0.0], [23.5, 7.0, 0.35], [26.0, 4.0, 0.42]]:
		var s: float = v[0]; var sl: float = s - v[1]
		var fr := BaseGola.telaio(l, s); corpo.global_transform = Transform3D(fr, BaseGola.punto(l, s) - fr.y * BaseGola.R)
		var fl := BaseGola.telaio(l, sl); var c := BaseGola.punto(l, sl); mt.set_shader_parameter("lei_s", sl); mt.set_shader_parameter("lei_forza", 0.7)
		luce.global_position = c + fl.y * 0.30; luce.look_at(BaseGola.punto(l, sl + 8.0) + fl.y * 0.1, Vector3.UP); mani.global_transform = Transform3D(fl, c + fl.y * v[2])
		metti_camera(l, s, 0.0, 0.62, 2.0); await scatto("gomito_%02d" % int(v[1]), 6)
	await pulisci()
