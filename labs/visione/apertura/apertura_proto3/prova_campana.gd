extends SceneTree
# La campana nella sala vera (solo scratchpad): pezzi veri della sala, cupola vera, lei vera, bambini veri. Bagliore spento come nel gioco.
var radice: Node3D
var env: Environment
const BUCHI := [Vector3(6.89, 15.65, -10.66), Vector3(1.04, 14.53, -15.60), Vector3(-3.24, 17.26, -8.95), Vector3(-3.95, 17.26, -8.24),
	Vector3(-12.20, 13.22, -3.80), Vector3(-6.76, 14.53, 3.24), Vector3(1.04, 14.53, 5.60), Vector3(1.96, 17.73, -2.61)]
const LASTRE := [1.75, 2.09, 1.0, 1.0, 2.41, 2.09, 2.09, 0.61]
var luna: DirectionalLight3D
var fulmine: DirectionalLight3D
var vetro: ShaderMaterial
var vetro2: ShaderMaterial
var overlay: ShaderMaterial
var guscio: MeshInstance3D
var luce_mare: SpotLight3D
var luce_lei: SpotLight3D
var pozza: OmniLight3D
var lampione: SpotLight3D
var rosse: Array[Light3D] = []
var neon: Array[Light3D] = []
var cascate: Array[ShaderMaterial] = []
var piogge: Array[Node3D] = []
var bimbi: Array[Node3D] = []
var cam: Camera3D
var nastro: Node3D
var luce_nastro: OmniLight3D
var sk: Skeleton3D
var riposo := {}

func _initialize() -> void:
	_run.call_deferred()

func glb(p: String) -> Node3D:
	var d := GLTFDocument.new()
	var st := GLTFState.new()
	d.append_from_file(p, st)
	var n := d.generate_scene(st) as Node3D
	for c in n.find_children("*", "Node3D", true, false):
		if String(c.name).contains("convcolonly") or String(c.name).contains("colonly"):
			c.queue_free()
	return n

func _run() -> void:
	root.size = Vector2i(1280, 720)
	radice = Node3D.new()
	root.add_child(radice)
	for n in ["sala_architettura", "sala_cupola", "sala_piscina", "sala_oggetti", "sala_vasca_centrale"]:
		var g := glb("res://glb/%s.glb" % n)
		g.name = n
		radice.add_child(g)
	await process_frame
	_materiali()
	_ambiente()
	_luci()
	_acqua()
	_lei()
	_bimbi()
	cam = Camera3D.new()
	radice.add_child(cam)
	cam.current = true
	RenderingServer.global_shader_parameter_set("nave_giu", Vector4(0.03, -1, 0, 0.5))
	var passi := {
		"1_soglia": {"da": Vector3(0, 1.6, 18.6), "a": Vector3(0, 4.6, 0), "fov": 78.0, "luna": 2.4, "pioggia": 1.0, "rosse": 0.35, "neon": 0.4, "lampione": 0.0, "su": 1.0},
		"2_sommersa": {"da": Vector3(0.6, 1.6, 17.0), "a": Vector3(0, 7.4, -3), "fov": 82.0, "luna": 0.0, "mare": 1.0, "luce_mare": 5.0, "cascate": 0.9, "rosse": 0.0, "neon": 0.0, "lampione": 1.0, "su": 1.0},
		"3_arriva": {"da": Vector3(0.6, 1.6, 17.0), "a": Vector3(0, 7.4, -3), "fov": 82.0, "luna": 0.0, "mare": 1.0, "luce_mare": 1.6, "cascate": 0.9, "lei_c": -21.0, "lei_forza": 1.0, "luce_lei": 9.0, "rosse": 0.0, "neon": 0.0, "lampione": 0.8, "su": 1.0},
		"4_passa": {"da": Vector3(0.6, 1.6, 17.0), "a": Vector3(0, 7.4, -3), "fov": 82.0, "luna": 0.0, "mare": 1.0, "luce_mare": 0.6, "cascate": 0.9, "lei_c": -2.0, "lei_forza": 1.0, "luce_lei": 17.0, "rosse": 0.0, "neon": 0.0, "lampione": 0.8, "su": 1.0, "bimbi": 1.0},
		"5_suona": {"da": Vector3(0.6, 1.6, 17.0), "a": Vector3(1.2, 6.8, -3), "fov": 82.0, "luna": 0.0, "mare": 1.0, "luce_mare": 0.8, "cascate": 0.9, "lei_c": 21.0, "lei_forza": 1.0, "luce_lei": 12.0, "rosse": 0.0, "neon": 0.0, "lampione": 0.8, "su": 1.0, "bimbi": 1.0},
		"6_bambola": {"da": Vector3(-0.7, 1.6, 15.3), "a": Vector3(0.2, 2.3, 9.6), "fov": 58.0, "luna": 0.0, "mare": 1.0, "luce_mare": 0.8, "cascate": 0.9, "lei_c": 30.0, "lei_forza": 0.8, "luce_lei": 4.0, "rosse": 0.0, "neon": 0.0, "lampione": 0.7, "su": 0.0, "nastro": 1.0},
	}
	var solo := OS.get_cmdline_user_args()
	for nome in passi:
		if not solo.is_empty() and not solo.has(nome):
			continue
		_stato(passi[nome])
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("res://scatti/%s.png" % nome)
		var k := img.duplicate() as Image
		k.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		print("SCATTO ", nome, " media ", snappedf(k.get_pixel(0, 0).get_luminance() * 255.0, 0.1), " t ", Time.get_ticks_msec() / 1000.0)
	quit()

func _stato(d: Dictionary) -> void:
	for m: ShaderMaterial in [vetro, vetro2]:
		for k in ["mare", "scola", "lampo", "lei_forza"]:
			m.set_shader_parameter(k, d.get(k, 0.0))
		m.set_shader_parameter("lei_c", d.get("lei_c", -60.0))
	guscio.visible = d.get("mare", 0.0) > 0.0
	var lampo: float = d.get("lampo", 0.0)
	env.sky.sky_material.set_shader_parameter("lampo", lampo)
	luna.light_energy = d.get("luna", 0.3)
	luna.visible = luna.light_energy > 0.0
	fulmine.visible = lampo > 0.0
	fulmine.light_energy = 7.0 * lampo
	luce_mare.light_energy = d.get("luce_mare", 0.0)
	luce_lei.light_energy = d.get("luce_lei", 0.0)
	# la sua luce passa sopra la cupola con lei: le ombre delle costole girano per la stanza
	var e := Vector2(0.96, -0.28).normalized()
	var c: float = d.get("lei_c", -60.0)
	luce_lei.position = Vector3(e.x * c, 25.0, -5.0 + e.y * c)
	luce_lei.look_at(Vector3(e.x * c * 0.12, 0.0, -2.0), Vector3.FORWARD)
	pozza.light_energy = d.get("pozza", 0.0)
	nastro.visible = d.get("nastro", 0.0) > 0.0
	luce_nastro.light_energy = 1.6 * float(d.get("nastro", 0.0))
	_testa(d.get("su", 0.0))
	lampione.light_energy = 1.1 * float(d.get("lampione", 0.0))
	RenderingServer.global_shader_parameter_set("nave_cielo", Vector4(lampo, 0.0, d.get("pioggia", 0.0), 0.6))
	RenderingServer.global_shader_parameter_set("nave_moto", Vector4(0, 0, 0, 3.3))
	for p in piogge:
		p.visible = d.get("pioggia", 0.0) > 0.0
	for m in cascate:
		m.set_shader_parameter("forza", d.get("cascate", 0.0))
		m.set_shader_parameter("lei", 0.10 * float(d.get("lei_forza", 0.0)))
	cascate[6].set_shader_parameter("lei", 0.9 if d.get("nastro", 0.0) > 0.0 else 0.10 * float(d.get("lei_forza", 0.0)))
	cascate[6].set_shader_parameter("battito_giu", 0.93 if d.get("nastro", 0.0) > 0.0 else -1.0)
	for l in rosse:
		l.light_energy = 5.5 * float(d.get("rosse", 1.0))
	for l in neon:
		l.light_energy = 1.2 * float(d.get("neon", 1.0))
	for b in bimbi:
		b.visible = d.get("bimbi", 0.0) > 0.0
	env.ambient_light_color = Color(0.06, 0.1, 0.11).lerp(Color(0.02, 0.07, 0.075), d.get("mare", 0.0))
	cam.fov = d.get("fov", 75.0)
	cam.look_at_from_position(d["da"], d["a"])

func _materiali() -> void:
	vetro = ShaderMaterial.new()
	vetro.shader = load("res://cupola_sommersa.gdshader")
	overlay = ShaderMaterial.new()
	overlay.shader = load("res://costole_accese.gdshader")
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m == null:
				continue
			if m.resource_name == "M_amb_vetro_cupola":
				mi.set_surface_override_material(i, vetro)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif m.resource_name == "M_amb_pavimento" and m is BaseMaterial3D:
				(m as BaseMaterial3D).roughness = 0.3
	guscio = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 13.0
	sm.height = 13.0
	sm.is_hemisphere = true
	sm.radial_segments = 64
	sm.rings = 48
	guscio.mesh = sm
	vetro2 = vetro.duplicate()
	vetro2.set_shader_parameter("guscio", true)
	guscio.material_override = vetro2
	guscio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(guscio)
	guscio.scale = Vector3(1.0, 5.75 / 13.0, 1.0)
	guscio.position = Vector3(0, 12.55, -5)
	for i in BUCHI.size():
		var b: Vector3 = BUCHI[i]
		var y := 0.0
		if absf(b.x) < 7.0 and b.z > -13.0 and b.z < 5.0:
			y = -1.6 if b.z > -6.0 else -0.8
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.cap_top = false
		cm.cap_bottom = false
		cm.top_radius = 0.2 + 0.09 * float(LASTRE[i])
		cm.bottom_radius = 0.32 + 0.12 * float(LASTRE[i])
		cm.height = b.y - y + 0.3
		cm.radial_segments = 20
		cm.rings = 40
		mi.mesh = cm
		var m := ShaderMaterial.new()
		m.shader = load("res://cascata.gdshader")
		m.set_shader_parameter("seme", b.x * 3.1 + b.z)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(mi)
		mi.position = Vector3(b.x, (b.y + y) * 0.5 + 0.15, b.z)
		cascate.append(m)
		# la pioggia di atmosfera, dagli stessi buchi
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		mm.mesh = q
		mm.instance_count = 260
		for k in mm.instance_count:
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3.ZERO))
			mm.set_instance_custom_data(k, Color(randf(), randf(), randf(), randf()))
		var pi := MultiMeshInstance3D.new()
		pi.multimesh = mm
		radice.add_child(pi)
		pi.position = b
		var pm := ShaderMaterial.new()
		pm.shader = load("res://nave/pioggia_buco.gdshader")
		pm.set_shader_parameter("lastra", Vector2(LASTRE[i], 1.6))
		pm.set_shader_parameter("fino_a", y)
		pi.material_override = pm
		pi.extra_cull_margin = 30.0
		piogge.append(pi)

func _ambiente() -> void:
	env = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate(true)
	env.glow_enabled = false                      # come nel gioco: impostazioni_grafiche.gd, bagliore spento di serie
	env.volumetric_fog_temporal_reprojection_enabled = false
	env.ssil_enabled = false
	env.sky.sky_material.set_shader_parameter("lampo_dir", Vector3(-0.35, 0.75, -0.75).normalized())
	var we := WorldEnvironment.new()
	we.environment = env
	radice.add_child(we)

func _faro(c: Color) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = c
	s.light_energy = 0.0
	s.spot_range = 60.0
	s.spot_angle = 52.0
	s.spot_attenuation = 0.4
	s.spot_angle_attenuation = 0.6
	s.shadow_enabled = true
	s.light_size = 0.3
	s.light_volumetric_fog_energy = 1.6
	radice.add_child(s)
	s.position = Vector3(0, 36, -5)
	s.rotation_degrees = Vector3(-90, 0, 0)
	return s

func _luci() -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sala_dati.json"))
	for l in dati["luci"]:
		var nome: String = l["nome"]
		if not l.has("godot"):
			continue
		var g: Array = l["godot"]
		var p := Vector3(g[0], g[1], g[2])
		if nome.begins_with("luce_emergenza"):
			var o := OmniLight3D.new()
			radice.add_child(o)
			o.position = p
			o.light_color = Color(1.0, 0.035, 0.02)
			o.omni_range = 7.0
			o.omni_attenuation = 1.8
			o.light_volumetric_fog_energy = 2.5
			rosse.append(o)
		elif nome.begins_with("luce_neon"):
			var s := SpotLight3D.new()
			radice.add_child(s)
			s.position = p
			s.rotation_degrees.x = -90
			s.light_color = Color(0.78, 1.0, 0.9)
			s.spot_range = 8.0
			s.spot_angle = 62.0
			s.spot_angle_attenuation = 1.2
			s.light_volumetric_fog_energy = 0.6
			neon.append(s)
	luna = DirectionalLight3D.new()
	radice.add_child(luna)
	luna.light_color = Color(0.55, 0.66, 1.0)
	luna.shadow_enabled = true
	luna.light_angular_distance = 0.6
	luna.directional_shadow_max_distance = 60.0
	luna.light_volumetric_fog_energy = 0.5
	luna.look_at_from_position(Vector3.ZERO, Vector3(0.12, -1.0, 0.80).normalized(), Vector3.FORWARD)    # la luna di «sala», 3.1
	fulmine = DirectionalLight3D.new()
	radice.add_child(fulmine)
	fulmine.light_color = Color(0.74, 0.82, 1.0)
	fulmine.shadow_enabled = true
	fulmine.light_angular_distance = 0.2
	fulmine.directional_shadow_max_distance = 60.0
	fulmine.light_volumetric_fog_energy = 1.0
	fulmine.look_at_from_position(Vector3.ZERO, Vector3(0.22, -1.0, 0.70).normalized(), Vector3.FORWARD)
	luce_mare = _faro(Color(0.25, 0.85, 0.78))
	luce_mare.light_projector = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://caustica.png")))
	luce_lei = _faro(Color(1.0, 0.2, 0.55))
	pozza = OmniLight3D.new()
	radice.add_child(pozza)
	pozza.position = Vector3(0.0, -0.75, -1.5)
	pozza.light_color = Color(1.0, 0.22, 0.56)
	pozza.omni_range = 13.0
	pozza.omni_attenuation = 0.9
	pozza.light_energy = 0.0
	lampione = SpotLight3D.new()
	radice.add_child(lampione)
	lampione.light_color = Color(1.0, 0.66, 0.36)
	lampione.spot_range = 8.0
	lampione.spot_angle = 26.0
	lampione.spot_attenuation = 0.9
	lampione.shadow_enabled = true
	lampione.position = Vector3(2.0, 3.7, 13.6)
	lampione.look_at(Vector3(0, 1.75, 11.8))

func _acqua() -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(13.8, 0.02, 10.4)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.035, 0.04)
	m.roughness = 0.05
	m.metallic_specular = 0.9
	b.material = m
	mi.mesh = b
	radice.add_child(mi)
	mi.position = Vector3(0, -1.05, -0.2)

func _lei() -> void:
	var m := glb("res://medusa.glb")
	radice.add_child(m)
	m.position = Vector3(0, 0, 10.15)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.play("affacciata")
	ap.seek(0.6, true)
	ap.pause()
	sk = m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n in ["collo", "testa"]:
		riposo[n] = sk.get_bone_pose_rotation(sk.find_bone(n))
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(i) as BaseMaterial3D
			if mt:
				mt.roughness = minf(mt.roughness, 0.35)
	var ot := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio")).origin
	print("OCCHIO ", ot)
	# l'ultimo nastro: giu' nella colonna di mare dietro di lei, poi sopra il bordo, fino alla guancia
	var c := Curve3D.new()
	c.add_point(Vector3(1.04, 13.6, 5.6), Vector3.ZERO, Vector3(0.10, -4.0, 0))
	c.add_point(Vector3(1.06, 2.6, 5.7), Vector3(-0.05, 3.0, 0), Vector3(0.0, -1.6, 0.2))
	c.add_point(Vector3(1.05, 1.5, 7.4), Vector3(0, -0.9, -0.9), Vector3(0.0, 0.9, 0.9))
	c.add_point(ot + Vector3(0.62, 0.55, -0.25), Vector3(0.15, 0.35, -0.7), Vector3(-0.08, -0.18, 0.28))
	c.add_point(ot + Vector3(0.20, 0.02, 0.10), Vector3(0.16, 0.12, 0.06), Vector3.ZERO)
	nastro = Node3D.new()
	radice.add_child(nastro)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lungo := c.get_baked_length()
	var n := 160
	var prec: Array = []
	for i in n + 1:
		var u := float(i) / n
		var p := c.sample_baked(lungo * u, true)
		var p2 := c.sample_baked(minf(lungo * u + 0.05, lungo), true)
		var p1 := c.sample_baked(maxf(lungo * u - 0.05, 0.0), true)
		var tg := (p2 - p1).normalized()
		var lato := tg.cross(Vector3(0.25, 0.1, 1.0).normalized()).normalized().rotated(tg, sin(u * 9.0) * 0.5)
		var w := lerpf(0.15, 0.022, pow(u, 1.6)) * (1.0 + 0.12 * sin(u * 70.0))
		var nn := lato.cross(tg).normalized()
		if i > 0:
			for v in [[prec[0], prec[2], Vector2(0, u)], [prec[1], prec[2], Vector2(1, u)], [p + lato * w, nn, Vector2(1, u)], [prec[0], prec[2], Vector2(0, u)], [p + lato * w, nn, Vector2(1, u)], [p - lato * w, nn, Vector2(0, u)]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
		prec = [p - lato * w, p + lato * w, nn]
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://nastro_lei.gdshader")
	mi.material_override = sm
	nastro.add_child(mi)
	luce_nastro = OmniLight3D.new()
	luce_nastro.light_color = Color(1.0, 0.28, 0.60)
	luce_nastro.omni_range = 3.4
	luce_nastro.shadow_enabled = true
	nastro.add_child(luce_nastro)
	luce_nastro.position = ot + Vector3(0.75, 0.45, 0.15)

# 1 = guarda in su, verso la cupola; 0 = l'hanno voltata verso la porta, con la testa inclinata a sinistra di 14 gradi
func _testa(su: float) -> void:
	for n in ["collo", "testa"]:
		sk.set_bone_pose_rotation(sk.find_bone(n), riposo[n])
	for n in ["collo", "testa"]:
		var i := sk.find_bone(n)
		var gp := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		var bi := sk.global_basis.get_rotation_quaternion().inverse()
		var r := Quaternion((bi * Vector3.RIGHT).normalized(), deg_to_rad(-21.0 * su)) * Quaternion((bi * Vector3.BACK).normalized(), deg_to_rad(8.0 * (1.0 - su)))
		sk.set_bone_pose_rotation(i, (gp.inverse() * r * gp * sk.get_bone_pose_rotation(i)).normalized())

func _bimbi() -> void:
	var tinte := [Color(0.5, 0.06, 0.05), Color(0.06, 0.4, 0.1), Color(0.3, 0.1, 0.45), Color(0.08, 0.15, 0.5)]
	var posti := [1.7, 0.7, -0.3, -2.3, -3.3, -4.3]       # il posto a -1,3 resta vuoto
	for i in 6:
		var agnello := i == 1
		var b := glb("res://bambino_agnello_calmo.glb" if agnello else "res://bambino_cubo_calmo.glb")
		radice.add_child(b)
		b.position = Vector3(7.75, 0.0, posti[i])
		b.rotation.y = -PI / 2.0
		var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var an := "fermo" if agnello else "guarda_su"
		if ap and ap.has_animation(an):
			ap.play(an)
			ap.seek(ap.get_animation(an).length * 0.6, true)
			ap.pause()
		if i > 1:
			for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				var sm := StandardMaterial3D.new()
				sm.albedo_color = tinte[i - 2]
				sm.roughness = 0.6
				mi.material_override = sm
		b.visible = false
		bimbi.append(b)
