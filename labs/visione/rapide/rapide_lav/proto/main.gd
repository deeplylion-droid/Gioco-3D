extends Node3D
# Prototipo grigio delle rapide: tela del tramonto, specchi, anello bagnato, ombra dell'agnellino, vulcano di notte.
const C := Vector2(22.0, 11.0)
var d := {}
var m_tela: ShaderMaterial; var m_acqua: Array[ShaderMaterial] = []; var m_roccia: ShaderMaterial; var m_lava: ShaderMaterial
var sole: SpotLight3D; var cam: Camera3D; var ribalta: Array[OmniLight3D] = []; var luce_lei: OmniLight3D; var env: Environment
var luce_lava: Array[OmniLight3D] = []
var rng := RandomNumberGenerator.new()
var fuori := "/tmp/claude-0/s/039842774802/scratchpad/rapide_lav/"

func tex(p: String) -> ImageTexture:
	var im := Image.load_from_file(ProjectSettings.globalize_path(p)); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func glb(n: String) -> Node3D:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path("res://glb/" + n), st) != OK: push_error("glb " + n); return Node3D.new()
	return doc.generate_scene(st) as Node3D
func pol(t: float, r: float) -> Vector2: return C + r * Vector2(cos(deg_to_rad(t)), sin(deg_to_rad(t)))
func n2(x: float, y: float) -> float:
	var f := Vector2(x, y); var i := f.floor(); f -= i; f = f * f * (Vector2(3, 3) - 2.0 * f)
	var h := func(a: Vector2) -> float: return fposmod(sin(a.dot(Vector2(127.1, 311.7))) * 43758.5453, 1.0)
	return lerpf(lerpf(h.call(i), h.call(i + Vector2(1, 0)), f.x), lerpf(h.call(i + Vector2(0, 1)), h.call(i + Vector2(1, 1)), f.x), f.y)
func letto(t: float) -> float:      # quota del letto lungo il giro (gradi)
	var k := clampf((wrapf(t + 150.0, 0.0, 360.0)) / 270.0, 0.0, 1.0); return lerpf(-0.75, -3.2, k)

func mesh_da(verts: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts: st.add_vertex(v)
	for i in idx: st.add_index(i)
	st.generate_normals(); return st.commit()
func griglia(nu: int, nv: int, f: Callable, giro := false) -> ArrayMesh:
	var v := PackedVector3Array(); var ix := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1: v.append(f.call(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i; var b := a + 1; var c := a + nu + 1; var e := c + 1
			if giro: ix.append_array([a, c, b, b, c, e])
			else: ix.append_array([a, b, c, b, e, c])
	return mesh_da(v, ix)
func metti(m: Mesh, mat: Material, pos := Vector3.ZERO, ombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi
func masso(r: float, alto: float, seme: float, piatto := 0.8) -> ArrayMesh:
	return griglia(20, 12, func(u: float, w: float) -> Vector3:
		var a := u * TAU; var b := w * PI
		var p := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
		var k := 1.0 + 0.30 * (n2(cos(a) * 1.7 + seme + 5.0, sin(a) * 1.7 + w * 2.4 + seme) - 0.5) + 0.14 * (n2(a * 2.6 + seme, w * 6.0) - 0.5) * sin(b)
		var y := minf(p.y * 1.25, piatto) / piatto
		return Vector3(p.x * r * k, y * alto * (1.0 if y < 0.99 else 1.0), p.z * r * k), true)

func _ready() -> void:
	rng.seed = 7
	d = JSON.parse_string(FileAccess.get_file_as_string("res://pianta.json"))
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.10, 0.12, 0.15); env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.25
	env.glow_enabled = true; env.glow_intensity = 0.6; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.0
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.012; env.volumetric_fog_albedo = Color(0.8, 0.78, 0.74); env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 48.0; env.volumetric_fog_ambient_inject = 0.0; env.volumetric_fog_temporal_reprojection_enabled = false
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	cam = Camera3D.new(); cam.fov = 68.0; cam.far = 90.0; add_child(cam)
	# materiali
	m_tela = ShaderMaterial.new(); m_tela.shader = load("res://tela.gdshader")
	m_roccia = ShaderMaterial.new(); m_roccia.shader = load("res://roccia.gdshader")
	var tc := tex("res://tex/roccia_ocra_col.jpg"); var tn := tex("res://tex/roccia_ocra_nrm.jpg"); var to := tex("res://tex/roccia_ocra_orh.jpg")
	m_roccia.set_shader_parameter("col", tc); m_roccia.set_shader_parameter("nrm", tn); m_roccia.set_shader_parameter("orh", to)
	m_lava = ShaderMaterial.new(); m_lava.shader = load("res://lava.gdshader"); m_lava.set_shader_parameter("col", tc); m_lava.set_shader_parameter("orh", to)
	var pz := PackedVector4Array()
	for k in d["FONDE"]: var f = d["FONDE"][k]; pz.append(Vector4(f[0][0], f[0][1], 3.0 if k != "B" else 5.1, f[2]))
	for k in d["PICC"]: var f = d["PICC"][k]; pz.append(Vector4(f[0], f[1], 1.25, 0.0))
	m_roccia.set_shader_parameter("pozze", pz); m_roccia.set_shader_parameter("n_pozze", pz.size())
	# il cielo
	metti(griglia(240, 14, func(u, w) -> Vector3: var p := pol(lerpf(-58.0, 205.0, u), 21.5); return Vector3(p.x, lerpf(-4.0, 9.4, w), p.y)), m_tela, Vector3.ZERO, false)
	# il letto delle rapide
	metti(griglia(220, 34, func(u, w) -> Vector3:
		var t := lerpf(-180.0, 180.0, u); var r := lerpf(7.6, 21.6, w); var p := pol(t, r)
		var y := letto(t) + 0.45 * (n2(p.x * 0.55, p.y * 0.55) - 0.5) + 0.16 * (n2(p.x * 2.1, p.y * 2.1) - 0.5)
		y += 1.5 * smoothstep(17.6, 20.4, r) + 1.2 * smoothstep(11.0, 9.2, r)
		for k in d["FONDE"]:
			var f = d["FONDE"][k]; var q := Vector2((p.x - f[0][0]) / f[1][0], (p.y - f[0][1]) / f[1][1]).length()
			y = lerpf(minf(y, f[2] + 0.10) if q > 1.0 and q < 1.35 else y, f[2] - 1.8, smoothstep(1.03, 0.93, q))
		return Vector3(p.x, y, p.y), true), m_roccia)
	# vulcano
	metti(griglia(96, 26, func(u, w) -> Vector3:
		var t := u * 360.0; var y := lerpf(-3.4, 8.0, w); var r := lerpf(9.6, 1.9, pow(w, 0.82))
		r *= 1.0 + 0.16 * (n2(cos(deg_to_rad(t)) * 3.0 + 4.0, sin(deg_to_rad(t)) * 3.0 + y * 0.35) - 0.5) + 0.07 * sin(deg_to_rad(t) * 9.0 + y * 0.6)
		var p := pol(t, r); return Vector3(p.x, y - 0.5 * float(w > 0.99) + 0.7 * (n2(t * 0.09, 3.0) - 0.5) * w, p.y)), m_lava)
	# scogli della strada, uno sotto ogni punto dei due percorsi
	var i := 0
	for nome in ["CUBO", "ALTA", "BASSA", "GOLA"]:
		for q in d[nome]:
			i += 1
			if String(q[0]) in ["porta", "curva1", "curva2", "pedana", "bordo", "S1", "S2", "S3", "S4"] or nome == "GOLA" and q[0] != "F1": continue
			if nome == "BASSA" and String(q[0]).begins_with("b"): continue
			var r := rng.randf_range(1.05, 1.3) if nome != "ALTA" else rng.randf_range(0.95, 1.15)
			metti(masso(r, 1.6, i * 3.7), m_roccia, Vector3(q[1], q[3] - 1.6, q[2]))
			_segno(Vector3(q[1], q[3] + 0.012, q[2]), rng.randf() * TAU, nome != "BASSA")
	# massi ai bordi: sagome contro il cielo
	for k in 46:
		var t := rng.randf_range(-128.0, 150.0); var est := k % 3 != 0
		var p := pol(t, rng.randf_range(18.8, 20.6) if est else rng.randf_range(9.0, 10.4)); var r := rng.randf_range(0.7, 1.9)
		if est and absf(t + 5.0) < 13.0: r *= 0.45
		metti(masso(r, r * rng.randf_range(0.7, 1.35), k * 1.9 + 40.0, rng.randf_range(0.75, 1.2)), m_roccia, Vector3(p.x, letto(t) + 0.6, p.y))
	# la gola: due file di roccia
	var g := [Vector2(35.8, 17.6), Vector2(33.0, 21.8), Vector2(31.0, 24.2), Vector2(28.7, 25.5), Vector2(25.3, 26.7), Vector2(22.4, 27.2)]
	for k in g.size() - 1:
		var a: Vector2 = g[k]; var b: Vector2 = g[k + 1]; var dir := (b - a).normalized(); var lat := Vector2(-dir.y, dir.x); var n := int(ceil(a.distance_to(b) / 1.25))
		for j in n:
			for s in [-1.0, 1.0]:
				var q: Vector2 = a.lerp(b, (j + 0.5) / n) + lat * s * rng.randf_range(2.15, 2.6)
				var alt: float = rng.randf_range(2.6, 4.2)
				metti(masso(rng.randf_range(1.0, 1.4), alt * 0.5, k * 5.0 + j + s, 1.05), m_roccia, Vector3(q.x, letto(lerpf(25.0, 90.0, (k + 0.5) / 5.0)) + alt * 0.45, q.y))
	# muro nord e nastro
	metti(griglia(90, 12, func(u, w) -> Vector3: return Vector3(lerpf(0.0, 34.5, u), lerpf(-3.0, 6.0, w), -7.0 + 1.1 * (n2(u * 26.0, w * 5.0) - 0.5) + 0.4 * (n2(u * 80.0, w * 16.0) - 0.5)), true), m_roccia)
	# pozze
	var ac := load("res://pozza.gdshader")
	for k in d["FONDE"]:
		var f = d["FONDE"][k]; var m := ShaderMaterial.new(); m.shader = ac; m.set_meta("nome", k); m_acqua.append(m)
		var cx: float = f[0][0]; var cz: float = f[0][1]; var ra: float = f[1][0] * 1.03; var rb: float = f[1][1] * 1.03; var py: float = f[2]
		metti(griglia(40, 6, func(u, w) -> Vector3: return Vector3(cx + cos(u * TAU) * ra * w, py, cz + sin(u * TAU) * rb * w), true), m, Vector3.ZERO, false)
	for k in d["PICC"]:
		var f = d["PICC"][k]; var m := ShaderMaterial.new(); m.shader = ac; m.set_meta("nome", k); m_acqua.append(m)
		var pm := PlaneMesh.new(); pm.size = Vector2(1.0, 1.0); var t := rad_to_deg(atan2(f[1] - C.y, f[0] - C.x))
		var y := letto(t) + 0.30
		metti(pm, m, Vector3(f[0], y - 0.05, f[1]), false)
		var bd := StandardMaterial3D.new(); bd.albedo_color = Color(0.16, 0.13, 0.11); bd.roughness = 0.25
		for s in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
			var bm := BoxMesh.new(); bm.size = Vector3(0.2, 0.24, 1.4) if s.x != 0.0 else Vector3(1.4, 0.24, 0.2); metti(bm, bd, Vector3(f[0], y - 0.12, f[1]) + s)
	_pedana(); _gommone(Vector3(29.6, -1.05, -1.6), Color(0.95, 0.42, 0.10), 0.0); _gommone(Vector3(20.2, -0.35, 1.6), Color(0.95, 0.78, 0.15), 0.35)
	_gommone(Vector3(17.4, -2.75, 25.2), Color(0.9, 0.20, 0.10), 0.05)
	# giungla di plastica (modelli del gioco)
	var palma := glb("palma_finta.glb")
	for q in [[-104.0, 18.9, 1.25, 0.4], [-62.0, 19.6, 1.5, 0.0], [-34.0, 19.4, 1.35, 1.2], [14.0, 19.7, 1.55, 2.1], [30.0, 19.0, 1.2, 0.7], [58.0, 19.8, 1.6, 0.2], [96.0, 19.5, 1.4, 1.0], [128.0, 18.8, 1.5, 0.3], [-121.0, 10.6, 1.1, 2.0]]:
		var pp := pol(q[0], q[1]); var c := palma.duplicate() as Node3D; add_child(c); var su := _alla_misura(c, 3.6 * q[2]); c.position = Vector3(pp.x, letto(q[0]) + 1.0 + su, pp.y); c.rotation = Vector3(rng.randf_range(-0.10, 0.10), q[3], rng.randf_range(-0.12, 0.12))
	var tot := glb("totem_tiki.glb"); add_child(tot); var st := _alla_misura(tot, 3.4); var pt := pol(-79.0, 19.2); tot.position = Vector3(pt.x, -0.2 + st, pt.y); tot.rotation = Vector3(0.0, 0.6, 0.10)
	var sc := glb("scimmia.glb"); add_child(sc); _alla_misura(sc, 1.5); sc.position = Vector3(31.0, 0.9, 5.4) + Vector3(-1.9, 0.5, 0.6); sc.rotation.y = 0.9
	# il sole
	sole = SpotLight3D.new(); sole.shadow_enabled = true; sole.spot_range = 55.0; sole.spot_angle = 58.0; sole.spot_attenuation = 0.35; sole.shadow_bias = 0.03; sole.shadow_normal_bias = 1.2
	sole.light_volumetric_fog_energy = 1.6; add_child(sole)
	for t in [-46.0, -26.0, 14.0, 34.0, 58.0, 86.0, 118.0, 150.0, 180.0]:
		var o := OmniLight3D.new(); var p := pol(t, 20.4); o.position = Vector3(p.x, 0.9, p.y); o.omni_range = 9.0; o.omni_attenuation = 1.1; o.light_volumetric_fog_energy = 0.3; add_child(o); ribalta.append(o)
	luce_lei = OmniLight3D.new(); luce_lei.light_color = Color(1.0, 0.28, 0.62); luce_lei.omni_range = 5.5; luce_lei.visible = false; add_child(luce_lei)
	for q in [[Vector3(22, 6.6, 11), 9.0, 16.0], [Vector3(13.2, -0.2, 19.6), 5.0, 9.0]]:
		var o := OmniLight3D.new(); o.position = q[0]; o.light_color = Color(1.0, 0.24, 0.06); o.omni_range = q[2]; o.set_meta("e", q[1]); o.visible = false; add_child(o); luce_lava.append(o)
	_agnello()
	await _scatti()
	get_tree().quit()

func _alla_misura(n: Node3D, alto: float) -> float:
	var b := AABB(); var primo := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var q: AABB = (n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform) * (m as MeshInstance3D).get_aabb()
		b = q if primo else b.merge(q); primo = false
	var k := alto / maxf(b.size.y, 0.01); n.scale = Vector3.ONE * k; return -b.position.y * k

var _m_segno: ShaderMaterial
func _segno(p: Vector3, giro: float, si: bool) -> void:
	if not si: return
	var q := PlaneMesh.new(); q.size = Vector2(0.44, 0.44)
	if _m_segno:
		var gia := metti(q, _m_segno, p, false); gia.rotation.y = giro; return
	var m := ShaderMaterial.new(); var s := Shader.new()
	s.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; float n(vec2 p){return fract(sin(dot(floor(p),vec2(12.9,78.2)))*43758.5);} void fragment(){ vec2 u=UV*2.0-1.0; float b=max(abs(u.x),abs(u.y)); float l=smoothstep(0.10,0.05,abs(b-0.78)); l=max(l,smoothstep(0.10,0.05,length(u-vec2(-0.28,-0.18)))); l=max(l,smoothstep(0.10,0.05,length(u-vec2(0.28,-0.18)))); float r=length(u-vec2(0.0,0.02)); l=max(l,smoothstep(0.08,0.03,abs(r-0.42))*step(0.16,u.y)); l*=0.55+0.45*step(0.28,n(UV*46.0)); ALBEDO=vec3(0.18,0.95,0.86)*0.85; ALPHA=l*0.95; }"
	m.shader = s; _m_segno = m; var mi := metti(q, m, p, false); mi.rotation.y = giro

func _pedana() -> void:
	var legno := StandardMaterial3D.new(); legno.albedo_color = Color(0.20, 0.13, 0.08); legno.roughness = 0.7
	for k in 24:
		var b := BoxMesh.new(); b.size = Vector3(0.185, 0.06, 7.2); metti(b, legno, Vector3(7.0 + k * 0.198, 0.57, 1.1))
	for z in [-2.4, -0.7, 2.9, 4.6]:
		var c := CylinderMesh.new(); c.top_radius = 0.05; c.bottom_radius = 0.06; c.height = 1.0; metti(c, legno, Vector3(11.5, 1.1, z))
	for y in [1.05, 1.55]:
		for z in [[-2.4, -0.7], [2.9, 4.6]]:
			var c := CylinderMesh.new(); c.top_radius = 0.035; c.bottom_radius = 0.035; c.height = z[1] - z[0]; var mi := metti(c, legno, Vector3(11.5, y, (z[0] + z[1]) * 0.5)); mi.rotation.x = PI * 0.5

func _gommone(p: Vector3, col: Color, inclina: float) -> void:
	var n := Node3D.new(); n.position = p; n.rotation = Vector3(inclina, 0.7, inclina * 0.6); add_child(n)
	var g := StandardMaterial3D.new(); g.albedo_color = col; g.roughness = 0.42
	var t := TorusMesh.new(); t.inner_radius = 0.95; t.outer_radius = 1.6; t.rings = 40; t.ring_segments = 14
	for y in [0.32, 0.74]:
		var mi := MeshInstance3D.new(); mi.mesh = t; mi.material_override = g; mi.position.y = y; n.add_child(mi)
	var s := StandardMaterial3D.new(); s.albedo_color = Color(0.05, 0.05, 0.06); s.roughness = 0.5
	for k in 7:
		var a := TAU * k / 7.0; var b := BoxMesh.new(); b.size = Vector3(0.52, 0.62, 0.14) if k < 6 else Vector3(0.62, 0.92, 0.14)
		var mi := MeshInstance3D.new(); mi.mesh = b; mi.material_override = s; mi.position = Vector3(cos(a) * 1.0, 0.86, sin(a) * 1.0); mi.rotation.y = -a + PI * 0.5; n.add_child(mi)

func _agnello() -> void:
	var a := Vector3(d["agnellino"][0], 0.30, d["agnellino"][1]); var f = d["ALTA"][0]
	metti(masso(0.95, 1.7, 91.0), m_roccia, a - Vector3(0, 1.7, 0))
	for nome in ["bambino_agnello_calmo.glb", "agnello_occhio.glb"]:
		var n := glb(nome); add_child(n); n.position = a; n.rotation.y = atan2(f[1] - a.x, f[2] - a.z); n.name = nome.get_basename()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if nome.begins_with("agnello_occhio"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for s in mi.mesh.get_surface_count():
					var mt := mi.get_active_material(s)
					if mt is BaseMaterial3D: var c := mt.duplicate() as BaseMaterial3D; c.emission_enabled = true; c.emission = Color(1.0, 0.18, 0.55); c.emission_texture = c.albedo_texture; c.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; c.emission_energy_multiplier = 0.9; mi.set_surface_override_material(s, c)

func ora(o: float, h: float, forza_sole: float, lampo := 0.0) -> void:
	var S = d["SOLE"]; var ang := atan2(S[1] - C.y, S[0] - C.x)
	RenderingServer.global_shader_parameter_set("rap_ora", o); RenderingServer.global_shader_parameter_set("rap_lampo", lampo)
	RenderingServer.global_shader_parameter_set("rap_sole", Vector4(ang, h, 2.5, forza_sole))
	var p := C + 22.3 * Vector2(cos(ang), sin(ang)); sole.position = Vector3(p.x, h, p.y)
	sole.look_at(Vector3(24.0, -0.4, 5.0)); sole.light_color = Color(1.0, 0.62, 0.30).lerp(Color(1.0, 0.33, 0.10), clampf(o * 1.5, 0, 1)); sole.light_energy = 9.0 * forza_sole; sole.visible = forza_sole > 0.02
	for l in ribalta: l.light_color = Color(1.0, 0.58, 0.26).lerp(Color(1.0, 0.30, 0.10), clampf(o * 1.6, 0, 1)); l.light_energy = 1.5 * maxf(0.0, 1.0 - o * 1.1)

func lei(q: Vector3, k: float) -> void:
	for m in m_acqua: m.set_shader_parameter("lei", q); m.set_shader_parameter("rosa", k); m.set_shader_parameter("mosso", clampf(k, 0, 1))
	m_roccia.set_shader_parameter("lei", q); m_roccia.set_shader_parameter("rosa", k)
	luce_lei.position = q + Vector3(0, 0.75, 0); luce_lei.light_energy = 1.6 * k; luce_lei.visible = k > 0.0

func scatto(nome: String, da: Vector3, a: Vector3, fov: float) -> void:
	cam.fov = fov; cam.look_at_from_position(da, a); var t := Time.get_ticks_msec()
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.save_jpg(fuori + "s_" + nome + ".jpg", 0.9)
	print(nome, " ", Time.get_ticks_msec() - t, " ms")

func _scatti() -> void:
	var F = d["FONDE"]; var ped := Vector3(9.1, 2.2, 2.0)
	var solo := OS.get_cmdline_user_args(); var va := func(n: String) -> bool: return solo.is_empty() or n in solo
	ora(0.06, 4.2, 1.0); lei(Vector3(F["A"][0][0], F["A"][2] - 0.5, F["A"][0][1]), 0.0)
	if va.call("cart1"): await scatto("cart1", ped, Vector3(30.0, 1.7, 9.6), 66.0)
	ora(0.20, 3.2, 1.0, 1.0)
	if va.call("lampo"): await scatto("lampo", ped, Vector3(30.0, 2.6, 9.0), 58.0)
	ora(0.20, 3.2, 1.0); lei(Vector3(F["A"][0][0], F["A"][2] - 0.5, F["A"][0][1]), 1.0)
	if va.call("posaA"): await scatto("posaA", Vector3(12.2, 1.75, 0.6), Vector3(18.5, -0.9, -2.2), 66.0)
	lei(Vector3(0, -50, 0), 0.0); ora(0.42, 1.8, 1.0); var f = d["ALTA"][0]
	if va.call("agnello"): await scatto("agnello", Vector3(f[1] - 0.6, 1.1, f[2] - 0.4), Vector3(41.4, 0.55, 7.4), 58.0)
	if va.call("ombra"): await scatto("ombra", Vector3(f[1] - 0.9, 1.15, f[2] - 0.7), Vector3(36.0, -0.95, 3.4), 72.0)
	ora(0.52, 1.3, 1.0); lei(Vector3(F["D1"][0][0], F["D1"][2] - 0.5, F["D1"][0][1]), 1.0)
	if va.call("anello"): await scatto("anello", Vector3(32.0, 2.5, 10.2), Vector3(35.4, -1.3, 5.6), 66.0)
	ora(0.72, 0.1, 0.9); var s2 = d["PICC"]["S2"]; lei(Vector3(s2[0], -2.6, s2[1]), 1.0)
	if va.call("gola"): await scatto("gola", Vector3(30.7, -0.55, 24.5), Vector3(43.0, 0.2, 9.6), 64.0)
	ora(1.0, -4.0, 0.0); lei(Vector3(0, -50, 0), 0.0); m_lava.set_shader_parameter("eruzione", 1.0)
	for l in luce_lava: l.visible = true; l.light_energy = l.get_meta("e")
	if va.call("notte"): await scatto("notte", Vector3(23.5, -1.0, 27.6), Vector3(18.4, 2.6, 13.0), 68.0)
