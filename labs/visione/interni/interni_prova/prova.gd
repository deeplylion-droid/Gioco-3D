extends Node3D
## Prova del reparto interni: corridoio 1 a due pareti (ferro a sud, carta a nord), oblo' sul mare, velo d'acqua che
## pende, cancelletto con la luce calda, neon storto, cigno di asciugamano, torsione del fondo. Tutto da codice.
var M := {}
var cam: Camera3D
var torsione: ShaderMaterial
var strato: CanvasLayer
var spot_freddi: Array[SpotLight3D] = []
var oblo: Array[ShaderMaterial] = []
var pav: ShaderMaterial
var neon: Node3D
var cigno: Node3D
var mucchio: Node3D
var env: Environment

func sm(file: String, par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/" + file)
	for k in par: m.set_shader_parameter(k, par[k])
	return m

func std(c: Color, r := 0.5, met := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = met; return m

func box(size: Vector3, pos: Vector3, m: Material, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; mi.mesh = b; mi.material_override = m
	mi.position = pos; padre.add_child(mi); return mi

func cil(a: Vector3, b: Vector3, r: float, m: Material, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r
	c.height = a.distance_to(b); c.radial_segments = 14; c.rings = 1; mi.mesh = c; mi.material_override = m
	var y := (b - a).normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5); padre.add_child(mi); return mi

## Un tubo di stoffa lungo i punti, coi raggi e lo schiacciamento.
func stoffa(punti: Array, raggi: Array, m: Material, padre: Node3D, schiaccia := 1.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var lati := 18; var anelli := []
	var curva := Curve3D.new()
	for p in punti: curva.add_point(p)
	for i in punti.size():
		var a: Vector3 = punti[maxi(i - 1, 0)]; var b: Vector3 = punti[mini(i + 1, punti.size() - 1)]
		curva.set_point_in(i, (a - b) * 0.18); curva.set_point_out(i, (b - a) * 0.18)
	var n := punti.size() * 8; var L := curva.get_baked_length()
	for i in n + 1:
		var u := float(i) / n; var p := curva.sample_baked(u * L, true); var q := curva.sample_baked(minf(u + 0.01, 1.0) * L, true); var q0 := curva.sample_baked(maxf(u - 0.01, 0.0) * L, true)
		var tt := (q - q0).normalized(); var x := tt.cross(Vector3.FORWARD if absf(tt.z) < 0.9 else Vector3.UP).normalized(); var y := x.cross(tt)
		var fi := u * (raggi.size() - 1); var k := mini(int(fi), raggi.size() - 2); var r: float = lerpf(raggi[k], raggi[k + 1], fi - k)
		var an := []
		for j in lati:
			var a := TAU * j / lati; var pieghe := 1.0 + 0.07 * sin(a * 5.0 + u * 9.0) + 0.05 * sin(a * 9.0 - u * 21.0)
			an.append(p + (x * cos(a) + y * sin(a) * schiaccia) * r * pieghe)
		anelli.append(an)
	for i in n:
		for j in lati:
			var j2 := (j + 1) % lati
			for v in [anelli[i][j], anelli[i + 1][j], anelli[i + 1][j2], anelli[i][j], anelli[i + 1][j2], anelli[i][j2]]: st.add_vertex(v)
	st.index(); st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; padre.add_child(mi)

func fa_cigno() -> Node3D:
	var c := Node3D.new(); add_child(c); var s: Material = M.stoffa
	# il corpo: due falde piegate, la coda in alto; il collo a S; la testa
	stoffa([Vector3(-0.30, 0.20, 0), Vector3(-0.16, 0.11, 0), Vector3(0.02, 0.10, 0), Vector3(0.20, 0.10, 0)], [0.015, 0.10, 0.13, 0.06], s, c, 1.15)
	for z in [-1.0, 1.0]:
		stoffa([Vector3(0.16, 0.09, 0.05 * z), Vector3(0.0, 0.12, 0.13 * z), Vector3(-0.18, 0.16, 0.11 * z), Vector3(-0.31, 0.24, 0.05 * z)], [0.04, 0.085, 0.07, 0.012], s, c, 0.55)
	stoffa([Vector3(0.14, 0.09, 0), Vector3(0.24, 0.17, 0), Vector3(0.21, 0.30, 0), Vector3(0.13, 0.40, 0), Vector3(0.17, 0.49, 0), Vector3(0.27, 0.48, 0), Vector3(0.33, 0.44, 0)], [0.075, 0.058, 0.046, 0.040, 0.044, 0.034, 0.008], s, c)
	return c

func _ready() -> void:
	M = {"ferro": sm("pelle_nave.gdshader", {"modo": 0, "tinta": Color(0.30, 0.36, 0.33), "usura": 0.50}),
		"carta": sm("pelle_nave.gdshader", {"modo": 1, "usura": 0.42}), "legno": sm("pelle_nave.gdshader", {"modo": 2, "usura": 0.25}),
		"scuro": std(Color(0.05, 0.055, 0.055), 0.7, 0.3), "tubo": std(Color(0.23, 0.13, 0.08), 0.6, 0.5), "rosso": std(Color(0.34, 0.035, 0.025), 0.4, 0.2),
		"ottone": std(Color(0.52, 0.36, 0.14), 0.28, 0.85), "acciaio": std(Color(0.36, 0.38, 0.38), 0.35, 0.8), "stoffa": std(Color(0.80, 0.80, 0.76), 0.95), "verde": std(Color(0.12, 0.30, 0.26), 0.45, 0.3)}
	var rum := FastNoiseLite.new(); rum.frequency = 0.35; rum.fractal_octaves = 3
	var nt := NoiseTexture2D.new(); nt.noise = rum; nt.as_normal_map = true; nt.seamless = true; nt.bump_strength = 5.0; nt.width = 256; nt.height = 256
	var ms := M.stoffa as StandardMaterial3D; ms.normal_enabled = true; ms.normal_texture = nt; ms.uv1_triplanar = true; ms.uv1_scale = Vector3(5, 5, 5); ms.rim_enabled = true; ms.rim = 0.35
	pav = sm("pavimento_velo.gdshader", {"velo": Vector4(-0.0105, 0.0, 0.072, 0.0)})
	# --- guscio
	var pm := PlaneMesh.new(); pm.size = Vector2(22.4, 3.0); var pmi := MeshInstance3D.new(); pmi.mesh = pm; pmi.material_override = pav; pmi.position = Vector3(11, 0, -1.2); add_child(pmi)
	box(Vector3(22.4, 0.1, 3.2), Vector3(11, 2.76, -1.2), M.scuro)
	box(Vector3(22, 2.8, 0.05), Vector3(11, 1.38, 0.275), M.ferro)             # fasciame, 25 cm dietro le ordinate
	for i in range(0, 18):
		var x := 0.02 + i * 1.25
		if x > 13.8 and x < 16.2: continue
		box(Vector3(0.018, 2.7, 0.22), Vector3(x, 1.35, 0.14), M.ferro); box(Vector3(0.11, 2.7, 0.018), Vector3(x, 1.35, 0.02), M.ferro)
	for y in [0.62, 2.02]: box(Vector3(22, 0.012, 0.13), Vector3(11, y, 0.19), M.ferro)
	box(Vector3(2.4, 2.7, 0.04), Vector3(15.0, 1.35, 0.03), M.ferro)
	# parete della festa: boiserie, corrimano, carta, cornice; il varco del cancelletto fra 6 e 7,6
	for seg in [[0.0, 5.92], [7.68, 22.0]]:
		var a: float = seg[0]; var b: float = seg[1]; var c := (a + b) * 0.5; var l := b - a
		box(Vector3(l, 2.7, 0.06), Vector3(c, 1.35, -2.64), M.carta); box(Vector3(l, 0.84, 0.03), Vector3(c, 0.53, -2.595), M.legno)
		box(Vector3(l, 0.045, 0.05), Vector3(c, 0.965, -2.585), M.legno); box(Vector3(l, 0.11, 0.035), Vector3(c, 0.055, -2.59), M.scuro); box(Vector3(l, 0.09, 0.07), Vector3(c, 2.36, -2.58), M.legno)
		cil(Vector3(a + 0.1, 1.06, -2.50), Vector3(b - 0.1, 1.06, -2.50), 0.022, M.ottone)
		var x := a + 0.4
		while x < b - 0.2:
			cil(Vector3(x, 1.06, -2.50), Vector3(x, 1.02, -2.60), 0.010, M.ottone); box(Vector3(0.012, 0.66, 0.012), Vector3(x + 0.6, 0.52, -2.575), M.legno); x += 1.25
	box(Vector3(1.76, 0.5, 0.06), Vector3(6.8, 2.46, -2.64), M.carta)
	# strisce di carta staccate
	for s in [[3.3, 0.34, 2.28, 1.15], [9.2, 0.28, 2.28, 0.9], [10.4, 0.40, 2.28, 1.25], [12.1, 0.26, 2.28, 0.7], [16.6, 0.36, 2.28, 1.3]]: striscia(s[0], s[1], s[2], s[3])
	# soffitto
	cil(Vector3(0, 2.38, -2.32), Vector3(22, 2.38, -2.32), 0.085, M.tubo); cil(Vector3(0, 2.52, -2.10), Vector3(22, 2.52, -2.10), 0.05, M.rosso); cil(Vector3(0, 2.46, -0.12), Vector3(22, 2.46, -0.12), 0.06, M.acciaio)
	box(Vector3(22, 0.2, 0.38), Vector3(11, 2.58, -0.62), M.acciaio)
	for i in 9: box(Vector3(0.10, 0.12, 2.6), Vector3(1.25 + i * 2.5, 2.64, -1.3), M.ferro)
	# testata ovest: porta stagna con mastra, lampada rossa
	box(Vector3(0.1, 2.8, 3.2), Vector3(-0.05, 1.35, -1.2), M.ferro); box(Vector3(0.06, 1.92, 0.92), Vector3(0.06, 1.12, -1.3), M.verde); box(Vector3(0.14, 0.17, 1.2), Vector3(0.07, 0.085, -1.3), M.acciaio)
	for z in [-0.80, -1.80]: box(Vector3(0.12, 2.1, 0.09), Vector3(0.05, 1.1, z), M.acciaio)
	box(Vector3(0.12, 0.09, 1.1), Vector3(0.05, 2.13, -1.3), M.acciaio)
	toro(Vector3(0.12, 1.05, -1.3), Vector3.RIGHT, 0.17, 0.018, M.acciaio); toro(Vector3(0.10, 1.62, -1.3), Vector3.RIGHT, 0.13, 0.022, M.ottone)
	var lr := std(Color(0.9, 0.1, 0.05)); lr.emission_enabled = true; lr.emission = Color(1, 0.09, 0.05); lr.emission_energy_multiplier = 3.0
	box(Vector3(0.10, 0.10, 0.18), Vector3(0.08, 2.36, -1.3), lr); luce(Vector3(0.35, 2.28, -1.3), Color(1.0, 0.05, 0.03), 1.7, 3.4, false)
	# oblo': cerchio d'ottone, vetro col mare, fascio freddo
	for x in [3.75 - 0.62, 11.25 - 0.62, 19.4]:
		toro(Vector3(x, 1.52, 0.235), Vector3.BACK, 0.255, 0.035, M.ottone)
		for k in 8: cil(Vector3(x + cos(TAU * k / 8.0) * 0.315, 1.52 + sin(TAU * k / 8.0) * 0.315, 0.25), Vector3(x + cos(TAU * k / 8.0) * 0.315, 1.52 + sin(TAU * k / 8.0) * 0.315, 0.225), 0.013, M.ottone)
		var mo := sm("oblo_mare.gdshader", {"pelo": -0.05}); oblo.append(mo)
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.48, 0.48); q.mesh = qm; q.material_override = mo; q.position = Vector3(x, 1.52, 0.238); q.rotation.y = PI; add_child(q)
		var s := SpotLight3D.new(); s.light_color = Color(0.42, 0.60, 0.95); s.light_energy = 5.0; s.spot_range = 6.5; s.spot_angle = 24.0; s.spot_angle_attenuation = 0.7; s.shadow_enabled = true; s.light_volumetric_fog_energy = 2.2
		add_child(s); s.position = Vector3(x, 1.62, 0.20); s.look_at(Vector3(x + 0.35, 0.25, -2.3)); spot_freddi.append(s)
	cancelletto()
	# il neon storto, appeso da un lato
	neon = Node3D.new(); neon.position = Vector3(10.0, 2.50, -1.3); add_child(neon); neon.rotation.z = -0.20
	box(Vector3(1.24, 0.06, 0.16), Vector3(0, -0.12, 0), M.acciaio, neon); var tn := std(Color(0.9, 1, 0.96)); tn.emission_enabled = true; tn.emission = Color(0.76, 0.98, 0.90); tn.emission_energy_multiplier = 2.6
	cil(Vector3(-0.56, -0.165, 0), Vector3(0.56, -0.165, 0), 0.014, tn, neon); cil(Vector3(-0.5, -0.1, 0), Vector3(-0.5, 0.28, 0), 0.005, M.scuro, neon)
	var ln := luce(Vector3(0, -0.32, 0), Color(0.76, 0.98, 0.90), 1.5, 5.6, true, neon); ln.light_volumetric_fog_energy = 0.5
	# stoffa
	mucchio = Node3D.new(); add_child(mucchio); mucchio.position = Vector3(9.8, 0, -0.62)
	stoffa([Vector3(-0.28, 0.05, 0.08), Vector3(-0.08, 0.13, 0), Vector3(0.12, 0.10, -0.06), Vector3(0.32, 0.04, 0.05)], [0.05, 0.17, 0.14, 0.03], M.stoffa, mucchio, 0.75)
	stoffa([Vector3(-0.1, 0.05, 0.22), Vector3(0.05, 0.12, 0.05), Vector3(0.02, 0.06, -0.24)], [0.04, 0.13, 0.03], M.stoffa, mucchio, 0.7)
	cigno = fa_cigno(); cigno.position = Vector3(3.95, 0.0, -1.35); cigno.rotation.y = PI * 0.93; cigno.visible = false
	ambiente()
	cam = Camera3D.new(); cam.fov = 62.0; cam.near = 0.05; add_child(cam); cam.current = true
	strato = CanvasLayer.new(); strato.layer = 1; add_child(strato); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); torsione = sm("torsione.gdshader"); cr.material = torsione; strato.add_child(cr); strato.visible = false
	scatti.call_deferred()

func toro(p: Vector3, asse: Vector3, r: float, t: float, m: Material) -> void:
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = r - t; tm.outer_radius = r + t; tm.rings = 40; tm.ring_segments = 12; mi.mesh = tm; mi.material_override = m
	var y := asse.normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized(); mi.transform = Transform3D(Basis(x, y, x.cross(y)), p); add_child(mi)

func luce(p: Vector3, c: Color, e: float, r: float, ombre: bool, padre: Node3D = self) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.4; l.shadow_enabled = ombre; l.shadow_blur = 1.4; l.light_volumetric_fog_energy = 0.7; l.position = p; padre.add_child(l); return l

func striscia(x: float, w: float, y1: float, lung: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	var pt := func(i: int, s: float) -> Vector3:
		var u := float(i) / n; var a := u * u * 2.7; var fuori := 0.02 + 0.16 * (1.0 - cos(a)) + 0.05 * u; return Vector3(x + w * (s - 0.5) + 0.03 * sin(u * 5.0 + s), y1 - lung * u * (1.0 - 0.18 * u), -2.60 + fuori + 0.02 * sin(s * 6.0 + u * 7.0))
	for i in n:
		for k in 4:
			var s0 := k / 4.0; var s1 := (k + 1) / 4.0
			for v in [pt.call(i, s0), pt.call(i, s1), pt.call(i + 1, s1), pt.call(i, s0), pt.call(i + 1, s1), pt.call(i + 1, s0)]: st.add_vertex(v)
	st.index(); st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := std(Color(0.42, 0.37, 0.28), 0.8); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.12, 0.09, 0.05); mi.material_override = m; add_child(mi)

func cancelletto() -> void:
	var n := 9; var z := -2.62
	for i in n:
		var x0 := 6.02 + i * 1.56 / (n - 1); cil(Vector3(x0, 0.03, z), Vector3(x0, 2.18, z), 0.009, M.acciaio)
	for r in 5:
		for i in n - 1:
			var x0 := 6.02 + i * 1.56 / (n - 1); var x1 := x0 + 1.56 / (n - 1); var y0 := 0.12 + r * 0.42; var y1 := y0 + 0.36
			cil(Vector3(x0, y0, z + 0.012), Vector3(x1, y1, z + 0.012), 0.007, M.acciaio); cil(Vector3(x0, y1, z - 0.012), Vector3(x1, y0, z - 0.012), 0.007, M.acciaio)
	# di la': gli spogliatoi, con una luce calda che proietta le losanghe nel corridoio
	box(Vector3(8, 0.1, 8), Vector3(7, -0.05, -7.0), M.scuro); box(Vector3(8, 2.9, 0.1), Vector3(7, 1.45, -11.0), M.legno)
	for i in 10: box(Vector3(0.5, 1.9, 0.38), Vector3(10.7, 0.96, -3.6 - i * 0.4), M.verde)
	var s := SpotLight3D.new(); s.light_color = Color(1.0, 0.66, 0.34); s.light_energy = 16.0; s.spot_range = 9.0; s.spot_angle = 30.0; s.shadow_enabled = true; s.shadow_blur = 0.6; s.light_volumetric_fog_energy = 1.6
	add_child(s); s.position = Vector3(7.6, 2.15, -6.6); s.look_at(Vector3(6.5, 0.25, -0.9))
	luce(Vector3(9.2, 1.9, -7.5), Color(1.0, 0.66, 0.34), 1.2, 5.0, false)

func ambiente() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.1, 0.17, 0.19); env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssr_enabled = true; env.ssr_max_steps = 64; env.ssr_fade_out = 2.0; env.ssao_enabled = true; env.ssao_radius = 0.9; env.ssil_enabled = false
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.012; env.volumetric_fog_albedo = Color(0.7, 0.75, 0.78); env.volumetric_fog_anisotropy = 0.45; env.volumetric_fog_length = 24.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func guarda(da: Vector3, a: Vector3) -> void: cam.position = da; cam.look_at(a)

func lampo(k: float) -> void:
	for s in spot_freddi: s.light_energy = 5.0 + 30.0 * k
	for m in oblo: m.set_shader_parameter("lampo", k)

func scatta(nome: String, attesa := 14) -> void:
	for i in attesa:
		await get_tree().process_frame
		print(nome, " fotogramma ", i, " ", Time.get_ticks_msec())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://" + nome + ".png"); print("salvato ", nome)

func scatti() -> void:
	var W := Vector3(0, 1.2, -1.35); var fuga_mondo := Vector3(0, 1.35, -1.3)
	guarda(Vector3(13.4, 1.55, -1.22), W); await scatta("1_cartolina", 9)
	# il rollio opposto: la marea si ritira, il neon pende dall'altra parte; il lampo; il fondo si torce
	neon.rotation.z = 0.16; pav.set_shader_parameter("velo", Vector4(-0.0060, 0.0, 0.062, 0.0)); lampo(1.0)
	strato.visible = true; torsione.set_shader_parameter("fuga", cam.unproject_position(fuga_mondo) / Vector2(get_viewport().get_visible_rect().size)); torsione.set_shader_parameter("angolo", deg_to_rad(6.0)); torsione.set_shader_parameter("spinta", Vector2(0.28, -0.20)); torsione.set_shader_parameter("fondo", 13.4)
	await scatta("2_lampo_e_torsione", 6)
	lampo(0.0); strato.visible = false; neon.rotation.z = -0.20; pav.set_shader_parameter("velo", Vector4(-0.0105, 0.0, 0.072, 0.0))
	mucchio.visible = false; cigno.visible = true
	guarda(Vector3(0.75, 1.55, -1.3), Vector3(6.0, 0.62, -1.32)); await scatta("3_ti_volti", 7)
	# la lingua rosa da est e i passi
	pav.set_shader_parameter("velo", Vector4(0.0085, 0.0, -0.105, 0.0)); pav.set_shader_parameter("rosa_da_x", 14.4)
	var p := PackedVector4Array(); for i in 8: p.append(Vector4(16.6 - i * 0.85, -1.15 - 0.22 * (i % 2), 0.15 + 0.32 * (7 - i) if false else 0.12 + 0.30 * i, 1.0))
	pav.set_shader_parameter("passi", p)
	guarda(Vector3(12.0, 1.55, -1.3), Vector3(20.0, 0.75, -1.3)); await scatta("4_lingua_rosa", 7)
	get_tree().quit()
