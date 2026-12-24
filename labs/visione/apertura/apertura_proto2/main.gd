extends Node3D
const SAGOMA := 1 << 10
var vetro := ShaderMaterial.new()
var ap: AnimationPlayer
var squalo: Node3D
var cam: Camera3D
var riflessa: Camera3D
var sv: SubViewport
var rosse: Array[OmniLight3D] = []
var lampo: OmniLight3D
var viola: SpotLight3D
var testa: Node3D
var tv: Node3D
const OCCHIO := Vector3(14.5, 0.25, -1.3)
const SCHERMO := Vector3(13.98, 0.27, -1.60)

func box(misura: Vector3, pos: Vector3, col: Color, rough := 0.7) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misura
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	b.material = m
	mi.mesh = b
	add_child(mi)
	mi.position = pos
	return mi

func _ready() -> void:
	box(Vector3(22, 0.2, 2.8), Vector3(11, -0.1, -1.3), Color(0.10, 0.10, 0.11), 0.18)
	box(Vector3(22, 0.2, 2.8), Vector3(11, 2.55, -1.3), Color(0.05, 0.05, 0.05))
	for z in [-2.75, 0.15]:
		box(Vector3(22, 0.95, 0.1), Vector3(11, 0.47, z), Color(0.02, 0.09, 0.11), 0.4)
		box(Vector3(22, 1.55, 0.1), Vector3(11, 1.72, z), Color(0.42, 0.38, 0.30), 0.5)
		for i in 9:
			box(Vector3(0.12, 2.5, 0.16), Vector3(1.0 + i * 2.6, 1.25, z), Color(0.35, 0.31, 0.24), 0.5)
	for z in [-2.35, -0.4]:
		var t := box(Vector3(22, 0.12, 0.12), Vector3(11, 2.3, z), Color(0.25, 0.03, 0.02), 0.4)
		t.name = "tubo"
	box(Vector3(0.1, 2.5, 0.75), Vector3(22, 1.25, -2.4), Color(0.2, 0.2, 0.2))
	box(Vector3(0.1, 2.5, 0.75), Vector3(22, 1.25, -0.2), Color(0.2, 0.2, 0.2))
	for x in [20.5, 17.6, 12.5, 8.0]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.05, 0.03)
		o.light_energy = 2.8
		o.omni_range = 4.2
		o.omni_attenuation = 1.6
		o.shadow_enabled = true
		add_child(o)
		o.position = Vector3(x, 2.1, -0.15)
		rosse.append(o)
	lampo = OmniLight3D.new()
	lampo.light_color = Color(1.0, 0.32, 0.22)
	lampo.omni_range = 5.0
	add_child(lampo)
	viola = SpotLight3D.new()
	viola.light_color = Color(0.72, 0.36, 1.0)
	viola.spot_range = 11.0
	viola.spot_angle = 28.0
	viola.shadow_enabled = true
	viola.light_volumetric_fog_energy = 4.0
	add_child(viola)
	viola.position = Vector3(25.2, 1.75, -1.3)
	viola.look_at(Vector3(16, 0.9, -1.3))
	var gltf := GLTFDocument.new()
	var st := GLTFState.new()
	gltf.append_from_file(ProjectSettings.globalize_path("res://squalo.glb"), st)
	squalo = gltf.generate_scene(st)
	add_child(squalo)
	squalo.position = Vector3(16.05, 0, -1.3)
	squalo.rotation.y = -PI / 2
	ap = squalo.find_child("AnimationPlayer", true, false)
	print(ap.get_animation_list())
	ap.play(ap.get_animation_list()[0] if not ap.has_animation("risveglio") else "risveglio")
	ap.speed_scale = 0.0
	# il televisore: cassa e vetro
	var n := Vector3(0.95, 0.12, 0.29).normalized()
	tv = Node3D.new()
	add_child(tv)
	tv.look_at_from_position(SCHERMO, SCHERMO - n, Vector3.UP)    # +Z del nodo = fuori dal vetro
	for d in [[Vector3(0.44, 0.38, 0.30), Vector3(0, -0.015, -0.165), Color(0.75, 0.13, 0.10)], [Vector3(0.36, 0.015, 0.02), Vector3(0, 0.128, 0.0), Color(0.05, 0.05, 0.05)], [Vector3(0.36, 0.015, 0.02), Vector3(0, -0.128, 0.0), Color(0.05, 0.05, 0.05)],
			[Vector3(0.018, 0.26, 0.02), Vector3(0.172, 0, 0.0), Color(0.05, 0.05, 0.05)], [Vector3(0.018, 0.26, 0.02), Vector3(-0.172, 0, 0.0), Color(0.05, 0.05, 0.05)]]:
		var mi := box(d[0], Vector3.ZERO, d[2], 0.35)
		mi.reparent(tv, false)
		mi.position = d[1]
		mi.layers = 1 << 1
	sv = SubViewport.new()
	sv.size = Vector2i(512, 384)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	riflessa = Camera3D.new()
	riflessa.fov = 74.0
	riflessa.near = 0.03
	riflessa.cull_mask = 1 | SAGOMA
	sv.add_child(riflessa)
	var env2 := Environment.new()
	env2.background_mode = Environment.BG_COLOR
	env2.background_color = Color.BLACK
	env2.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env2.ambient_light_color = Color(0.1, 0.17, 0.19)
	env2.ambient_light_energy = 0.35
	env2.tonemap_mode = Environment.TONE_MAPPER_AGX
	riflessa.environment = env2
	riflessa.current = true
	vetro.shader = load("res://vetro_tv.gdshader")
	vetro.set_shader_parameter("riflesso", sv.get_texture())
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.335, 0.25)
	pm.subdivide_width = 24
	pm.subdivide_depth = 18
	pm.orientation = PlaneMesh.FACE_Y
	g.mesh = pm
	g.material_override = vetro
	g.rotation.x = PI / 2
	g.layers = 1 << 1
	tv.add_child(g)
	g.position.z = 0.012
	# la tua sagoma, solo nel riflesso
	testa = Node3D.new()
	add_child(testa)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.02, 0.02, 0.022)
	ms.roughness = 0.9
	for d in [[SphereMesh.new(), Vector3(0, 0, 0.06), Vector3(0.17, 0.23, 0.20)], [SphereMesh.new(), Vector3(0, 0.05, 0.09), Vector3(0.20, 0.20, 0.22)], [CylinderMesh.new(), Vector3(0, -0.15, 0.08), Vector3(0.11, 0.06, 0.11)], [CapsuleMesh.new(), Vector3(0, -0.34, 0.10), Vector3(0.44, 0.16, 0.24)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = d[0]
		mi.material_override = ms
		mi.layers = SAGOMA
		testa.add_child(mi)
		mi.position = d[1]
		mi.scale = d[2]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.1, 0.17, 0.19)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.2
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.near = 0.03
	cam.fov = 62.0
	add_child(cam)
	cam.current = true
	_mano_e_nastro()
	_scatti.call_deferred()

var nastro: Node3D
var luce_nastro: OmniLight3D
var mano: Node3D
func _mano_e_nastro() -> void:
	mano = Node3D.new()
	add_child(mano)
	var pelle := StandardMaterial3D.new()
	pelle.albedo_color = Color(0.62, 0.48, 0.44)
	pelle.roughness = 0.45
	for d in [[Vector3(0, 0.02, 0), Vector3(0.085, 0.03, 0.095)], [Vector3(-0.035, 0.012, -0.085), Vector3(0.018, 0.018, 0.075)], [Vector3(-0.012, 0.014, -0.095), Vector3(0.018, 0.018, 0.09)], [Vector3(0.012, 0.014, -0.09), Vector3(0.018, 0.018, 0.082)], [Vector3(0.034, 0.012, -0.078), Vector3(0.016, 0.016, 0.062)], [Vector3(-0.062, 0.014, -0.012), Vector3(0.022, 0.02, 0.07)], [Vector3(0, 0.03, 0.15), Vector3(0.055, 0.05, 0.22)]]:
		var mi := MeshInstance3D.new()
		var s := CapsuleMesh.new() if (d[1] as Vector3).z > 0.1 else (SphereMesh.new() as Mesh)
		mi.mesh = SphereMesh.new() if s is SphereMesh else s
		mi.material_override = pelle
		mano.add_child(mi)
		mi.position = d[0]
		if mi.mesh is CapsuleMesh:
			mi.rotation.x = PI / 2
			mi.scale = Vector3(d[1].x, d[1].z * 0.5, d[1].y)
		else:
			mi.scale = d[1]
	nastro = Node3D.new()
	add_child(nastro)
	var acceso := StandardMaterial3D.new()
	acceso.albedo_color = Color(0.4, 0.05, 0.2)
	acceso.emission_enabled = true
	acceso.emission = Color(1.0, 0.16, 0.5)
	acceso.emission_energy_multiplier = 1.6
	acceso.roughness = 0.08
	for i in 46:
		var u := i / 45.0
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.011
		sm.height = 0.022
		mi.mesh = sm
		mi.material_override = acceso
		nastro.add_child(mi)
		if u < 0.55:                     # tre giri attorno al polso
			var a := u / 0.55 * TAU * 2.4
			mi.position = Vector3(cos(a) * 0.036, 0.03 + sin(a) * 0.034, 0.07 + u * 0.12)
		else:                            # la coda che striscia via
			var v := (u - 0.55) / 0.45
			mi.position = Vector3(0.04 + v * 0.42, 0.008, 0.12 + sin(v * 7.0) * 0.05 + v * 0.10)
	luce_nastro = OmniLight3D.new()
	luce_nastro.light_color = Color(1.0, 0.32, 0.62)
	luce_nastro.omni_range = 1.6
	luce_nastro.light_energy = 0.0
	nastro.add_child(luce_nastro)
	luce_nastro.position = Vector3(0.02, 0.10, 0.08)

func stato(d: Dictionary) -> void:
	var occhio: Vector3 = d.get("occhio", OCCHIO)
	var mostra: float = d.get("nastro", 0.0)
	nastro.visible = mostra > 0.0
	mano.visible = d.get("mano", 0.0) > 0.0
	luce_nastro.light_energy = 0.9 * mostra
	mano.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(68.0)), Vector3(14.23, 0.0, -1.36))
	nastro.transform = mano.transform
	tv.look_at_from_position(d.get("tv", SCHERMO), d.get("tv", SCHERMO) - (d.get("n", Vector3(0.95, 0.12, 0.29)) as Vector3).normalized(), Vector3.UP)
	tv.rotate_object_local(Vector3.BACK, deg_to_rad(d.get("tv_giro", 0.0)))
	var schermo: Vector3 = d.get("tv", SCHERMO)
	var t: float = d["t"]
	ap.seek(t, true)
	var luce: float = d.get("luce", 1.0)
	for o in rosse:
		o.light_energy = 2.8 * luce
	viola.light_energy = 28.0 * float(d.get("viola", 0.0))
	lampo.light_energy = d.get("lampo", 0.0)
	lampo.position = squalo.position + Vector3(-0.7, 2.2, 0.35)
	vetro.set_shader_parameter("bagliore", d.get("bagliore", 0.0))
	vetro.set_shader_parameter("fiato", d.get("fiato", 0.0))
	var gira: float = deg_to_rad(d.get("sguardo", 0.0))
	cam.position = occhio
	cam.look_at(schermo + Vector3(0, 0.0, 0), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(d.get("fianco", 16.0)))
	cam.fov = d.get("fov", 44.0)
	# la testa allo specchio segue lo sguardo
	testa.global_transform = Transform3D(Basis.looking_at((schermo - occhio).normalized().rotated(Vector3.UP, gira), Vector3.UP), occhio + Vector3(0.0, 0.0, 0.0) + Vector3(0.05, 0, -0.08) * sin(gira))
	testa.rotate_object_local(Vector3.BACK, deg_to_rad(d.get("fianco", 18.0)))
	var v := (schermo - occhio).normalized()
	var n := tv.global_basis.z
	var r := (v - 2.0 * v.dot(n) * n).normalized()
	riflessa.global_transform = Transform3D(Basis.IDENTITY, schermo + n * 0.02).looking_at(schermo + r + (d.get("mira", Vector3(0, 0.16, -0.10)) as Vector3), Vector3.UP)
	if absf(float(d.get("tv_giro", 0.0))) > 1.0:
		riflessa.rotate_object_local(Vector3.BACK, deg_to_rad(-float(d.get("tv_giro", 0.0))))

func _scatti() -> void:
	var basso := {"luce": 1.0, "viola": 0.5, "lampo": 1.0, "mano": 1.0, "occhio": Vector3(14.52, 0.13, -1.30), "tv": Vector3(13.96, 0.20, -1.60), "n": Vector3(0.95, 0.20, 0.29), "fov": 50.0}
	var passi := {
		"a_fianco78_nastro": {"t": 0.0, "luce": 0.10, "bagliore": 0.10, "viola": 0.0, "nastro": 1.0, "fianco": 78.0},
		"b_fianco78_lampo": {"t": 1.4, "fianco": 78.0, "nastro": 0.0},
		"c_fianco78_tv_coricata": {"t": 1.4, "fianco": 78.0, "tv_giro": 90.0},
		"d_fianco38_nastro": {"t": 0.0, "luce": 0.10, "bagliore": 0.10, "viola": 0.0, "nastro": 1.0, "fianco": 38.0},
		"e_fianco38_lampo": {"t": 1.4, "fianco": 38.0},
		"f_fianco38_lampo3": {"t": 2.1, "fianco": 38.0},
	}
	for k in passi:
		for c in basso:
			if not passi[k].has(c):
				passi[k][c] = basso[c]
	for nome in passi:
		stato(passi[nome])
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://scatto_%s.png" % nome)
		print("SCATTO ", nome)
	get_tree().quit()
