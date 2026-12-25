extends Node3D
const W := 16.8
const H := 6.2
const ZT := -2.6
var telo: MeshInstance3D
var mt: ShaderMaterial
var cam: Camera3D
var lampada: SpotLight3D
var segui: SpotLight3D
var lei: Node3D
var lei2: Node3D
var corpo: Node3D
var sv: SubViewport
var lastra: Node2D
func mat(c: Color, r := 0.8, e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = r
	if e > 0.0:
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func mesh(p: Node3D, me: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me; mi.position = pos; mi.rotation = rot; mi.scale = sc; mi.material_override = m
	p.add_child(mi); return mi
func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = s; return b
func sfera(r: float, mezza := false) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r if mezza else 2.0 * r; s.is_hemisphere = mezza; return s
func caps(r: float, h: float) -> CapsuleMesh:
	var s := CapsuleMesh.new(); s.radius = r; s.height = h; return s
func nastro(p: Node3D, da: Vector3, a: Vector3, pancia: Vector3, largo: float, m: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 28
	for i in n + 1:
		var t := float(i) / n
		var c := da.lerp(a, t) + pancia * sin(t * PI) + Vector3(0.06 * sin(t * 19.0), 0, 0)
		var l := largo * (1.0 - 0.75 * t) * (0.8 + 0.25 * sin(t * 31.0))
		st.set_normal(Vector3.BACK); st.add_vertex(c + Vector3(-l, 0, 0)); st.set_normal(Vector3.BACK); st.add_vertex(c + Vector3(l, 0, 0))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; p.add_child(mi)
func fai_lei(carezza := false) -> Node3D:
	var n := Node3D.new(); add_child(n)
	var pelle := mat(Color(0.45, 0.5, 0.85), 0.3)
	var cap := mat(Color(0.75, 0.6, 0.68), 0.5)
	var mag := mat(Color(0.75, 0.05, 0.35), 0.4); mag.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh(n, sfera(0.36), Vector3(0, 4.05, 0), pelle)
	mesh(n, sfera(0.25), Vector3(0, 4.05, 0.2), mat(Color(0.95, 0.9, 0.88), 0.2, 0.35))
	mesh(n, sfera(0.17), Vector3(0, 4.05, 0.31), mat(Color(0.95, 0.35, 0.6), 0.2, 0.9), Vector3.ZERO, Vector3(1, 1, 0.75))
	mesh(n, sfera(0.085), Vector3(0, 4.05, 0.40), mat(Color(0.12, 0.0, 0.05), 0.2), Vector3.ZERO, Vector3(1, 1, 0.75))
	for i in 11:
		var a := lerpf(-2.2, 2.2, i / 10.0)
		mesh(n, sfera(0.2), Vector3(sin(a) * 0.42, 4.05 + cos(a) * 0.36 - 0.05, -0.06), cap)
	for s in [-1.0, 1.0]:
		mesh(n, caps(0.17, 0.75), Vector3(s * 0.46, 3.78, -0.02), cap, Vector3(0, 0, s * 0.25))
	mesh(n, caps(0.075, 0.5), Vector3(0, 3.55, 0), pelle)
	mesh(n, caps(0.24, 1.15), Vector3(0, 2.95, 0), pelle)
	if carezza:
		mesh(n, caps(0.07, 0.8), Vector3(-0.5, 3.2, 0.12), pelle, Vector3(0, 0, -0.95))
		mesh(n, caps(0.06, 0.8), Vector3(-0.98, 3.62, 0.2), pelle, Vector3(0, 0, 0.45))
		mesh(n, sfera(0.1), Vector3(-1.16, 4.02, 0.2), pelle, Vector3.ZERO, Vector3(0.7, 1.2, 0.5))
		mesh(n, caps(0.07, 0.9), Vector3(0.42, 2.95, 0.1), pelle, Vector3(0, 0, 0.35))
	else:
		for s in [-1.0, 1.0]:
			mesh(n, caps(0.07, 0.85), Vector3(s * 0.52, 3.1, 0.12), pelle, Vector3(0.0, 0, s * 0.9))
			mesh(n, caps(0.06, 0.8), Vector3(s * 0.98, 3.02, 0.25), pelle, Vector3(0.0, 0, -s * 1.1))
	mesh(n, sfera(0.85, true), Vector3(0, 1.75, 0), mat(Color(0.9, 0.6, 0.75), 0.2, 0.25), Vector3.ZERO, Vector3(1, 0.9, 1))
	return n
func fai_corpo() -> Node3D:
	var n := Node3D.new(); add_child(n)
	var g := mat(Color.GRAY)
	mesh(n, caps(0.23, 1.0), Vector3(0, 1.05, 0), g)
	mesh(n, sfera(0.13), Vector3(0, 1.66, 0), g)
	mesh(n, box(Vector3(0.46, 0.56, 0.28)), Vector3(0, 1.22, 0.3), g)
	mesh(n, caps(0.1, 0.3), Vector3(0.12, 1.62, 0.3), g)
	for s in [-1.0, 1.0]:
		mesh(n, caps(0.09, 0.95), Vector3(s * 0.13, 0.45, 0), g, Vector3(0, 0, s * 0.05))
	mesh(n, caps(0.06, 0.6), Vector3(0.34, 1.2, -0.12), g, Vector3(0.9, 0, 0.3))
	mesh(n, caps(0.06, 0.85), Vector3(0.36, 1.12, -0.5), g, Vector3(1.45, 0.12, 0))
	for c in n.get_children():
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return n
func passerella(q: float) -> Vector2:
	if q < 2.6: return Vector2(5.2, q)
	if q < 2.6 + PI * 5.2:
		var a := (q - 2.6) / 5.2; return Vector2(5.2 * cos(a), 2.6 + 5.2 * sin(a))
	return Vector2(-5.2, 2.6 - (q - 2.6 - PI * 5.2))
func bagnato(centro: Vector2, r: float) -> ImageTexture:
	var img := Image.create_empty(692, 256, false, Image.FORMAT_R8)
	img.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var colate := []
	for i in 9:
		colate.append([rng.randf_range(-0.8, 0.8) * r, rng.randf_range(0.5, 2.0), rng.randf_range(0.03, 0.08)])
	var ru := FastNoiseLite.new(); ru.frequency = 0.05
	for y in 256:
		for x in 692:
			var p := Vector2(x / 692.0 * W, (1.0 - y / 256.0) * H)
			var d := p.distance_to(centro) + ru.get_noise_2d(x, y) * 0.25
			var v := 1.0 - smoothstep(r * 0.75, r, d)
			for c in colate:
				if p.y < centro.y and p.y > centro.y - r - c[1]:
					v = maxf(v, 1.0 - smoothstep(c[2] * 0.6, c[2], absf(p.x - centro.x - c[0])))
			img.set_pixel(x, y, Color(v, 0, 0))
	return ImageTexture.create_from_image(img)
func _ready() -> void:
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.25, 0.3, 0.5); env.ambient_light_energy = 0.03
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.016; env.volumetric_fog_length = 24.0
	env.ssr_enabled = true; env.ssr_max_steps = 64; env.ssr_fade_in = 0.05; env.ssr_fade_out = 1.0; env.ssr_depth_tolerance = 0.6
	env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_bloom = 0.05
	we.environment = env; add_child(we)
	var legno := mat(Color(0.17, 0.095, 0.05), 0.35)
	var nero := mat(Color(0.05, 0.042, 0.045), 0.9)
	var acqua := mat(Color(0.012, 0.014, 0.02), 0.03); acqua.metallic_specular = 0.9
	mesh(self, box(Vector3(17, 0.2, 2.7)), Vector3(0, -0.1, -1.35), legno)                       # proscenio
	mesh(self, box(Vector3(17, 0.1, 9.4)), Vector3(0, -0.5, 4.7), acqua)
	mesh(self, box(Vector3(17, 0.3, 7)), Vector3(0, -0.51, 12.9), nero)                          # platea piatta a -0,36
	for sx in [-1.0, 1.0]: mesh(self, box(Vector3(0.3, 9, 20)), Vector3(sx * 8.6, 3.5, 6), mat(Color(0.09, 0.05, 0.055), 0.85))
	mesh(self, box(Vector3(17, 2.0, 0.4)), Vector3(0, 7.2, -2.3), mat(Color(0.22, 0.03, 0.04), 0.7))
	mesh(self, box(Vector3(17, 0.2, 20)), Vector3(0, 7.9, 6), nero)
	# la passerella a ferro di cavallo con le lampadine
	var giallo := mat(Color(1.0, 0.72, 0.38), 0.3, 1.6); var spenta := mat(Color(0.25, 0.2, 0.14), 0.3)
	for i in 44:
		var sp := 21.5 * (i + 0.5) / 44.0; var q := passerella(sp); var q2 := passerella(sp + 0.05)
		var dir := Vector3(q2.x - q.x, 0, q2.y - q.y).normalized()
		var asse := mesh(self, box(Vector3(0.50, 0.12, 1.6)), Vector3(q.x, -0.06, q.y), legno); asse.look_at(asse.position + dir.cross(Vector3.UP), Vector3.UP); 
		var fuori := Vector3(q.x, 0.04, q.y) + dir.cross(Vector3.UP) * 0.74
		mesh(self, sfera(0.04), fuori, giallo if sp > 7.0 and sp < 9.4 else spenta)
	# leggii e sedie nella fossa
	for i in 7:
		var a := -1.1 + i * 0.37
		var pv := Vector3(sin(a) * 3.3, 0.0, 1.4 + cos(a) * 2.6)
		mesh(self, caps(0.02, 1.5), pv + Vector3(0, -0.1, 0), nero); mesh(self, box(Vector3(0.45, 0.32, 0.03)), pv + Vector3(0, 0.62, 0), nero, Vector3(-0.35, a, 0))
	# le seggioline da bambini e le teste di gommapiuma
	for r in 3:
		for i in 11:
			if r == 1 and i == 5: continue
			var c := Vector3((i - 5) * 0.72, 0, 10.35 + r * 1.0)
			mesh(self, box(Vector3(0.34, 0.04, 0.32)), c + Vector3(0, -0.06, 0), mat(Color(0.5, 0.12, 0.08), 0.6))
			mesh(self, box(Vector3(0.34, 0.3, 0.03)), c + Vector3(0, 0.1, 0.16), mat(Color(0.5, 0.12, 0.08), 0.6))
			if (r * 11 + i) % 4 == 1: mesh(self, sfera(0.27), c + Vector3(0, 0.36, 0), mat([Color(0.3, 0.45, 0.6), Color(0.6, 0.5, 0.3), Color(0.55, 0.3, 0.3)][i % 3], 0.9), Vector3.ZERO, Vector3(1, 0.9, 1))
	# il telo
	sv = SubViewport.new(); sv.size = Vector2i(1680, 620); sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	lastra = load("res://lastra.gd").new(); sv.add_child(lastra); add_child(sv)
	telo = MeshInstance3D.new(); var q := PlaneMesh.new(); q.orientation = PlaneMesh.FACE_Z; q.size = Vector2(W, H); q.subdivide_width = 170; q.subdivide_depth = 85
	telo.mesh = q; telo.position = Vector3(0, H * 0.5 + 0.02, ZT); telo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mt = ShaderMaterial.new(); mt.shader = load("res://telo.gdshader"); mt.set_shader_parameter("proiezione", sv.get_texture())
	telo.material_override = mt; add_child(telo)
	# la lampada della lavagna luminosa, dietro
	lampada = SpotLight3D.new(); lampada.position = Vector3(0, 1.9, -9.4); lampada.rotation = Vector3(0.12, PI, 0)
	lampada.light_color = Color(1.0, 0.86, 0.62); lampada.light_energy = 26.0; lampada.spot_range = 22.0; lampada.spot_angle = 52.0; lampada.spot_attenuation = 0.8
	lampada.shadow_enabled = true; lampada.light_size = 0.05; lampada.light_volumetric_fog_energy = 0.0; lampada.shadow_bias = 0.04
	add_child(lampada)
	# il seguipersona, dal fondo della platea
	segui = SpotLight3D.new(); segui.position = Vector3(0, 0.9, 15.2); add_child(segui); segui.look_at(Vector3(0, 1.6, -2.6))
	segui.light_color = Color(1.0, 0.84, 0.55); segui.light_energy = 30.0; segui.spot_range = 24.0; segui.spot_angle = 7.5; segui.spot_attenuation = 0.6; segui.spot_angle_attenuation = 0.25
	segui.shadow_enabled = true; segui.light_size = 0.03; segui.visible = false
	lei2 = fai_lei(true); lei2.visible = false
	lei = fai_lei()
	var mag := mat(Color(0.75, 0.05, 0.35), 0.4); mag.cull_mode = BaseMaterial3D.CULL_DISABLED
	var xs := [-3.65, -2.35, -1.15, 1.15, 2.4, 3.65]
	for i in 6:
		nastro(lei, Vector3(signf(xs[i]) * 0.6, 1.75, 0), Vector3(xs[i] * 0.69, 0.98, 0.1), Vector3(0, 0.5 + 0.12 * absf(xs[i]), 0), 0.075, mag)
	nastro(lei, Vector3(0.0, 1.75, 0.0), Vector3(0.05, 0.35, 0.1), Vector3(0.12, 0, 0), 0.085, mag)
	for i in 8:
		nastro(lei, Vector3((i - 3.5) * 0.17, 1.72, -0.1), Vector3((i - 3.5) * 0.22, 0.2 + 0.05 * i, -0.1), Vector3(0.08 * sin(i * 2.0), 0, 0), 0.03, mag)
	corpo = fai_corpo()
	cam = Camera3D.new(); cam.fov = 62.0; add_child(cam); cam.current = true
	var a := OS.get_cmdline_user_args()
	_scatti.call_deferred(a[0] if a.size() > 0 else "/tmp")
func _scatto(f: String, n := 14) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(f, 0.92)
	print("scatto ", f)
func _proietta(m: String) -> void:
	lastra.set("modo", m); lastra.queue_redraw(); sv.render_target_update_mode = SubViewport.UPDATE_ONCE
func _palle_mano(cx: float, cy: float, spinta: float, girata := 0.0) -> Array:
	# palmo e cinque dita sul telo (coordinate del telo in metri)
	var out := [Vector4(cx, cy, 0.12, spinta)]
	for j in 5:
		var a := girata + deg_to_rad(-58.0 + j * 27.0)
		var l := 0.20 if j > 0 else 0.17
		out.append(Vector4(cx + sin(a) * l, cy + cos(a) * l, 0.042, spinta * 0.9))
		out.append(Vector4(cx + sin(a) * (l + 0.09), cy + cos(a) * (l + 0.09), 0.036, spinta * 0.8))
	while out.size() < 13: out.append(Vector4(0, -9, 0.1, 0))
	return out.slice(0, 13)
func _scatti(dir: String) -> void:
	var rimbalzo := OmniLight3D.new(); rimbalzo.position = Vector3(0, 2.4, 2.0); rimbalzo.omni_range = 18.0; rimbalzo.omni_attenuation = 1.0
	rimbalzo.light_color = Color(1.0, 0.62, 0.62); rimbalzo.light_energy = 0.35; add_child(rimbalzo)
	_proietta("vuoto")
	# due lampade: davanti calda, dietro rosa. La tua ombra resta rosa, la sua resta d'oro, dove si toccano e' nero
	lampada.light_color = Color(1.0, 0.24, 0.50); lampada.light_energy = 5.0
	segui.visible = true; segui.light_color = Color(1.0, 0.76, 0.42); segui.light_energy = 13.0; segui.spot_angle = 9.5; segui.spot_range = 26.0
	corpo.visible = true; lei.visible = false; lei2.visible = true
	var q := passerella(9.4)
	corpo.position = Vector3(q.x, 0, q.y)
	var xo: float = q.x * (17.8 / (15.2 - q.y))            # dove cade la tua ombra
	var xl: float = (xo + 1.15) / 1.36
	lei2.position = Vector3(xl, -2.2, -4.4); lei2.rotation.y = 0.0
	segui.look_at(Vector3(xo * 0.98, 1.5, ZT))
	mt.set_shader_parameter("palle", _palle_mano(W * 0.5 + xo + 0.30, 2.35, 0.16, -0.5)); mt.set_shader_parameter("quante_palle", 13)
	cam.position = Vector3(q.x, 1.6, q.y) + Vector3(0, 0, 0.1); cam.look_at(Vector3(xo * 0.8, 1.2, ZT))
	await _scatto(dir + "/7_ombre_colorate.jpg", 18)
	cam.fov = 45.0
	await _scatto(dir + "/7b_ombre_colorate_vicino.jpg", 6)
	cam.fov = 62.0
	# dal centro del ferro di cavallo, la sfilata
	q = passerella(10.8); corpo.position = Vector3(q.x, 0, q.y); xo = 0.0; xl = 0.9 / 1.36
	lei2.position = Vector3(xl, -2.2, -4.4); segui.look_at(Vector3(0, 1.5, ZT))
	mt.set_shader_parameter("palle", _palle_mano(W * 0.5 + 0.62, 1.25, 0.13, -0.9))
	cam.position = Vector3(q.x, 1.6, q.y + 0.1); cam.look_at(Vector3(0, 1.1, ZT))
	await _scatto(dir + "/8_sfilata.jpg", 16)
	# il sipario bagnato, piu' buio
	lei2.visible = false; lei.visible = true
	lampada.light_energy = 0.0; segui.light_energy = 1.5; segui.light_color = Color(1.0, 0.84, 0.6); segui.spot_angle = 7.0; rimbalzo.light_energy = 0.04
	corpo.position = Vector3(0, 0, -0.9); segui.look_at(Vector3(0, 1.4, ZT))
	lei.position = Vector3(0.0, 1.85 - 4.05, ZT - 0.66)
	mt.set_shader_parameter("bagnato", bagnato(Vector2(W * 0.5, 1.9), 0.5))
	var pal := [Vector4(W * .5 - 0.78, 1.62, 0.15, 0.17), Vector4(W * .5 + 0.78, 1.62, 0.15, 0.17)]
	for sg in [-1.0, 1.0]:
		for j in 4: pal.append(Vector4(W * .5 + sg * (0.78 + (j - 1.5) * 0.085), 1.86 + 0.02 * (1.5 - absf(j - 1.5)), 0.05, 0.15))
	while pal.size() < 13: pal.append(Vector4(0, -9, 0.1, 0))
	mt.set_shader_parameter("palle", pal)
	var rosa := OmniLight3D.new(); rosa.light_color = Color(1.0, 0.35, 0.62); rosa.omni_range = 3.2; rosa.light_energy = 0.7; rosa.position = Vector3(0.5, 2.5, ZT - 0.45); add_child(rosa)
	cam.position = Vector3(0, 1.6, -0.9); cam.look_at(Vector3(0, 1.75, ZT))
	await _scatto(dir + "/9_bagnato_buio.jpg", 16)
	get_tree().quit()
