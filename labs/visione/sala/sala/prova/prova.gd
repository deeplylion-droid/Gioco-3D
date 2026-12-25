extends SceneTree
# Modello di prova della sala (volumi grigi con le misure vere) per controllare cartoline, tubi e cupola.
# uso: godot --path prova --rendering-driver vulkan --resolution 960x540 --script res://prova.gd -- <cartella> <modo,modo,...>
var root3: Node3D
var cam: Camera3D
var env: Environment
var attr: CameraAttributesPractical
var mats := {}
var luna: DirectionalLight3D
var lampo: DirectionalLight3D
var cielo: ShaderMaterial
var m_campana: ShaderMaterial
var m_membrana: ShaderMaterial
var m_vena_a: ShaderMaterial
var m_vena_b: ShaderMaterial
var m_acqua: ShaderMaterial
var m_pioggia: ShaderMaterial
var curva_a: Curve3D
var curva_b: Curve3D
var gruppi := {}

func _initialize() -> void:
	_run.call_deferred()

func mat(nome: String, c: Color, r := 0.6, m := 0.0, e := Color(0,0,0), en := 0.0) -> StandardMaterial3D:
	if mats.has(nome): return mats[nome]
	var s := StandardMaterial3D.new()
	s.albedo_color = c; s.roughness = r; s.metallic = m
	if en > 0.0:
		s.emission_enabled = true; s.emission = e; s.emission_energy_multiplier = en
	mats[nome] = s
	return s

func gruppo(n: String) -> Node3D:
	if not gruppi.has(n):
		var g := Node3D.new(); g.name = n; root3.add_child(g); gruppi[n] = g
	return gruppi[n]

func box(g: String, c: Vector3, s: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m
	mi.position = c; mi.rotation_degrees = rot; gruppo(g).add_child(mi); return mi

func cil(g: String, c: Vector3, r: float, hh: float, m: Material, r2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := CylinderMesh.new(); b.bottom_radius = r; b.top_radius = r if r2 < 0.0 else r2; b.height = hh; b.radial_segments = 28
	mi.mesh = b; mi.material_override = m; mi.position = c; gruppo(g).add_child(mi); return mi

func sfera(g: String, c: Vector3, r: float, m: Material, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = r; b.height = 2.0 * r; b.radial_segments = 24; b.rings = 12
	mi.mesh = b; mi.material_override = m; mi.position = c; mi.scale = s; gruppo(g).add_child(mi); return mi

func asta(g: String, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r; cm.bottom_radius = r; cm.height = a.distance_to(b); cm.radial_segments = 8; cm.rings = 1
	mi.mesh = cm; mi.material_override = m
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	gruppo(g).add_child(mi)

func omni(g: String, p: Vector3, c: Color, e: float, r: float, att := 1.0, ombra := false, neb := 1.0) -> OmniLight3D:
	var o := OmniLight3D.new(); o.light_color = c; o.light_energy = e; o.omni_range = r; o.omni_attenuation = att; o.shadow_enabled = ombra; o.light_volumetric_fog_energy = neb
	o.position = p; gruppo(g).add_child(o); return o

func spot(g: String, p: Vector3, mira: Vector3, c: Color, e: float, r: float, ang: float, ombra := false, neb := 1.0) -> SpotLight3D:
	var s := SpotLight3D.new(); s.light_color = c; s.light_energy = e; s.spot_range = r; s.spot_angle = ang; s.shadow_enabled = ombra; s.light_volumetric_fog_energy = neb
	gruppo(g).add_child(s)
	s.look_at_from_position(p, mira, Vector3.UP if absf((mira - p).normalized().y) < 0.98 else Vector3.FORWARD)
	return s

const C := Vector3(0, 0, -5)
const RS := 18.1136
const YC := -0.1136
func P_c(phi: float, th: float) -> Vector3:
	return Vector3(RS * sin(phi) * cos(th), YC + RS * cos(phi), C.z + RS * sin(phi) * sin(th))

func costruisci() -> void:
	var pav := mat("pavimento", Color(0.24, 0.26, 0.26), 0.22)
	var vasca := mat("vasca", Color(0.10, 0.24, 0.30), 0.35)
	var pia := mat("piastrelle", Color(0.55, 0.56, 0.52), 0.35)
	var into := mat("intonaco", Color(0.30, 0.33, 0.29), 0.85)
	var ferro := mat("ferro", Color(0.09, 0.10, 0.10), 0.6, 0.3)
	var bordo := mat("bordo", Color(0.62, 0.64, 0.62), 0.35)
	# pavimento a strisce attorno alle vasche
	var buchi := [Rect2(-7, -13, 14, 18), Rect2(-16, -3, 7, 10)]
	for zi in range(-24, 20):
		var x0 := -20.0
		var seg := []
		var z := zi + 0.5
		for xi in range(-20, 20):
			var x := xi + 0.5
			var dentro := false
			for b in buchi: if (b as Rect2).has_point(Vector2(x, z)): dentro = true
			if dentro:
				if x0 < xi: seg.append([x0, float(xi)])
				x0 = xi + 1.0
		if x0 < 20.0: seg.append([x0, 20.0])
		for s in seg: box("arch", Vector3((s[0] + s[1]) * 0.5, -0.1, z), Vector3(s[1] - s[0], 0.2, 1.0), pav)
	# piscina a onde: spiaggia a nord, 2 m a sud
	box("arch", Vector3(0, -2.35, 0.35), Vector3(14, 0.2, 9.3), vasca)
	var ang := rad_to_deg(atan2(2.25, 8.7))
	box("arch", Vector3(0, -1.22, -8.65), Vector3(14, 0.2, 9.1), vasca, Vector3(ang, 0, 0))
	for s in [[Vector3(-7.05, -1.1, -4), Vector3(0.1, 2.3, 18)], [Vector3(7.05, -1.1, -4), Vector3(0.1, 2.3, 18)], [Vector3(0, -1.1, 5.05), Vector3(14, 2.3, 0.1)]]:
		box("arch", s[0], s[1], vasca)
	box("arch", Vector3(-7.15, 0.02, -4), Vector3(0.35, 0.06, 18.4), bordo); box("arch", Vector3(7.15, 0.02, -4), Vector3(0.35, 0.06, 18.4), bordo); box("arch", Vector3(0, 0.02, 5.15), Vector3(14.6, 0.06, 0.35), bordo)
	# vasca d'arrivo
	box("arch", Vector3(-12.5, -1.2, 2), Vector3(7, 0.2, 10), vasca)
	for s in [[Vector3(-16.05, -0.6, 2), Vector3(0.1, 1.2, 10)], [Vector3(-8.95, -0.6, 2), Vector3(0.1, 1.2, 10)], [Vector3(-12.5, -0.6, 7.05), Vector3(7, 1.2, 0.1)], [Vector3(-12.5, -0.6, -3.05), Vector3(7, 1.2, 0.1)]]:
		box("arch", s[0], s[1], vasca)
	var nera := mat("acqua_nera", Color(0.01, 0.016, 0.02), 0.04)
	box("acqua_arrivo", Vector3(-12.5, -0.24, 2), Vector3(7, 0.04, 10), nera)
	m_acqua = ShaderMaterial.new(); m_acqua.shader = load("res://acqua_viva.gdshader")
	var pm := PlaneMesh.new(); pm.size = Vector2(14, 18); pm.subdivide_width = 40; pm.subdivide_depth = 120
	var ma := MeshInstance3D.new(); ma.mesh = pm; ma.material_override = m_acqua; ma.position = Vector3(0, -0.14, -4); gruppo("acqua_onde").add_child(ma)
	m_pioggia = ShaderMaterial.new(); m_pioggia.shader = load("res://pioggia_col.gdshader")
	for q in [Vector3(1.0, 7.25, 5.6), Vector3(-6.8, 7.25, 3.2), Vector3(1.0, 7.25, -15.6)]:
		var cc := CylinderMesh.new(); cc.top_radius = 0.35; cc.bottom_radius = 0.5; cc.height = 14.5; cc.radial_segments = 24; cc.rings = 1; cc.cap_top = false; cc.cap_bottom = false
		var mc := MeshInstance3D.new(); mc.mesh = cc; mc.material_override = m_pioggia; mc.position = q; mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gruppo("pioggia").add_child(mc)
	# muri: piastrelle fino a 2,2 e intonaco sopra
	for w in [[Vector3(-20.1, 0, -2), Vector3(0.2, 1, 44)], [Vector3(20.1, 0, -2), Vector3(0.2, 1, 44)], [Vector3(0, 0, -24.1), Vector3(40, 1, 0.2)], [Vector3(-10.3, 0, 20.1), Vector3(19.4, 1, 0.2)], [Vector3(10.3, 0, 20.1), Vector3(19.4, 1, 0.2)]]:
		var p: Vector3 = w[0]; var s: Vector3 = w[1]
		box("arch", Vector3(p.x, 1.1, p.z), Vector3(s.x, 2.2, s.z), pia)
		box("arch", Vector3(p.x, 6.85, p.z), Vector3(s.x, 9.3, s.z), into)
	box("arch", Vector3(0, 6.85, 20.1), Vector3(1.4, 9.3, 0.2), into)
	# soffitto col foro
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 96
	for i in N:
		var t0 := TAU * i / N; var t1 := TAU * (i + 1) / N
		var a := Vector3(cos(t0) * 13, 11.5, -5 + sin(t0) * 13); var b := Vector3(cos(t1) * 13, 11.5, -5 + sin(t1) * 13)
		var a2 := _bordo(t0); var b2 := _bordo(t1)
		for v in [a, a2, b2, a, b2, b]:
			st.set_normal(Vector3.DOWN); st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var ms := (into as StandardMaterial3D).duplicate(); ms.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = ms; gruppo("arch").add_child(mi)
	for i in N:  # tamburo
		var t := TAU * (i + 0.5) / N
		var bb := box("arch", Vector3(cos(t) * 13.05, 12.0, -5 + sin(t) * 13.05), Vector3(0.06, 1.0, 0.88), ferro); bb.rotation.y = -t
	# travi
	for zi in range(-21, 19, 3):
		var dy := absf(zi - C.z); var x1 := 20.0
		if dy < 13.3:
			var dx := sqrt(13.3 * 13.3 - dy * dy)
			box("arch", Vector3(-(20 + dx) / 2, 11.2, zi), Vector3(20 - dx, 0.56, 0.26), ferro); box("arch", Vector3((20 + dx) / 2, 11.2, zi), Vector3(20 - dx, 0.56, 0.26), ferro)
		else:
			box("arch", Vector3(0, 11.2, zi), Vector3(40, 0.56, 0.26), ferro)
	# cupola: costoloni, anelli, vetro
	m_campana = ShaderMaterial.new(); m_campana.shader = load("res://campana.gdshader")
	m_membrana = ShaderMaterial.new(); m_membrana.shader = load("res://membrana.gdshader")
	var phi0 := asin(13.0 / RS); var phio := asin(1.3 / RS)
	var sr := SurfaceTool.new(); sr.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 32:
		var th := TAU * k / 32
		var pts := []
		for i in 25: pts.append(P_c(phi0 - (phi0 - phio) * i / 24.0, th))
		_striscia(sr, pts, 0.10, 0.17)
	for j in range(1, 7):
		var phi := phi0 * (1.0 - j / 7.0)
		var pts := []
		for i in 97: pts.append(P_c(phi, TAU * i / 96.0))
		_striscia(sr, pts, 0.08, 0.15)
	var mr := MeshInstance3D.new(); mr.mesh = sr.commit(); mr.material_override = m_campana; gruppo("cupola").add_child(mr)
	var sv := SurfaceTool.new(); sv.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rotte := {Vector2i(3,2):1, Vector2i(11,4):1, Vector2i(12,4):1, Vector2i(20,1):1, Vector2i(27,5):1, Vector2i(7,1):1, Vector2i(24,1):1, Vector2i(16,0):1}
	for k in 32:
		for j in 7:
			if rotte.has(Vector2i((32 - k) % 32, j)): continue
			var a := phi0 * (1.0 - j / 7.0); var b := phi0 * (1.0 - (j + 1) / 7.0) if j < 6 else phio
			var q := [P_c(a, TAU * k / 32), P_c(a, TAU * (k + 1) / 32), P_c(b, TAU * (k + 1) / 32), P_c(b, TAU * k / 32)]
			var nn := -((q[0] + q[2]) * 0.5 - Vector3(0, YC, C.z)).normalized() as Vector3
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				sv.set_normal(nn); sv.add_vertex(v)
	var mv := MeshInstance3D.new(); mv.mesh = sv.commit(); mv.material_override = m_membrana; mv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gruppo("cupola").add_child(mv)
	# vasca sollevata e lei (sagoma)
	var scac := mat("scacchi", Color(0.42, 0.42, 0.40), 0.3)
	for s in [[Vector3(0, 0.5, 12.1), Vector3(6, 1, 0.3)], [Vector3(0, 0.5, 7.9), Vector3(6, 1, 0.3)], [Vector3(-2.85, 0.5, 10), Vector3(0.3, 1, 4.5)], [Vector3(2.85, 0.5, 10), Vector3(0.3, 1, 4.5)]]:
		box("vasca_c", s[0], s[1], scac)
	box("vasca_c", Vector3(0, 0.86, 10), Vector3(5.5, 0.04, 4), nera)
	var pelle := mat("pelle", Color(0.42, 0.45, 0.68), 0.25); var cap := mat("capelli", Color(0.80, 0.62, 0.66), 0.35)
	cil("lei", Vector3(0, 1.35, 11.75), 0.22, 1.0, pelle, 0.30); sfera("lei", Vector3(0, 2.28, 11.8), 0.42, pelle); sfera("lei", Vector3(0, 2.42, 11.66), 0.56, cap, Vector3(1.05, 1.0, 0.9))
	sfera("lei", Vector3(0, 2.26, 12.14), 0.20, mat("occhio", Color(0.95, 0.9, 0.9), 0.1, 0, Color(1, .6, .75), 0.25))
	for x in [-0.45, 0.45]: asta("lei", Vector3(x * 0.6, 1.75, 11.8), Vector3(x, 1.02, 12.1), 0.07, pelle)
	# lampione
	asta("arredi", Vector3(2.8, 0, 13.2), Vector3(2.8, 4.7, 13.2), 0.07, ferro); asta("arredi", Vector3(2.8, 4.7, 13.2), Vector3(1.6, 4.6, 13.2), 0.05, ferro)
	# teli
	var telo := mat("telo", Color(0.20, 0.26, 0.18), 0.8)
	for x in [-5.3, 5.3]: box("arredi", Vector3(x, 6.3, 9.6), Vector3(2.4, 3.4, 0.06), telo)
	# struttura bimbi
	var blu := mat("blu", Color(0.05, 0.10, 0.28), 0.4); var ros := mat("ros", Color(0.45, 0.05, 0.04), 0.4); var gia := mat("gia", Color(0.5, 0.33, 0.04), 0.4)
	for t in [[-17.2, -18.4, 1.4, 3.4], [-14.4, -18.4, 2.6, 4.6], [-14.4, -21.2, 3.8, 7.4], [-17.2, -21.2, 2.6, 4.6]]:
		for d in [Vector2(-1.2, -1.2), Vector2(1.2, -1.2), Vector2(1.2, 1.2), Vector2(-1.2, 1.2)]: cil("bimbi", Vector3(t[0] + d.x, t[3] / 2, t[1] + d.y), 0.07, t[3], blu)
		box("bimbi", Vector3(t[0], t[2], t[1]), Vector3(2.4, 0.1, 2.4), gia)
		if t[3] < 7.0:
			var tt := cil("bimbi", Vector3(t[0], t[3] + 0.5, t[1]), 1.9, 1.0, ros, 0.02); (tt.mesh as CylinderMesh).radial_segments = 4; tt.rotation_degrees.y = 45
	cil("bimbi", Vector3(-14.4, 7.1, -21.2), 0.95, 1.5, ros, 1.2)
	for f in [[-17.8, -12.2, 1.0], [-12.2, -14.4, 0.75]]:
		cil("bimbi", Vector3(f[0], 0.9 * f[2], f[1]), 0.28 * f[2], 1.8 * f[2], bordo); sfera("bimbi", Vector3(f[0], 1.9 * f[2], f[1]), 1.1 * f[2], ros, Vector3(1, 0.55, 1))
	# vasca bimbi e fossa
	for s in [[Vector3(-12.6, 0.22, -11.35), Vector3(5, 0.45, 0.3)], [Vector3(-10.25, 0.22, -9.6), Vector3(0.3, 0.45, 3.8)], [Vector3(-14.95, 0.22, -9), Vector3(0.3, 0.45, 4.4)], [Vector3(-13.4, 0.22, -5.85), Vector3(2.6, 0.45, 0.3)], [Vector3(-12.15, 0.22, -6.8), Vector3(0.3, 0.45, 2.2)], [Vector3(-11.2, 0.22, -7.85), Vector3(2.0, 0.45, 0.3)]]:
		box("bimbi", s[0], s[1], scac)
	box("bimbi", Vector3(-12.6, 0.3, -8.8), Vector3(4.6, 0.04, 5.6), nera)
	# acquari e portone
	for a in [[16.9, Color(0.95, 0.62, 0.05), "giallo"], [5.7, Color(0.02, 0.12, 0.85), "bluac"]]:
		cil("acquari", Vector3(a[0], 1.07, -22.3), 1.3, 2.15, ros); cil("acquari", Vector3(a[0], 6.1, -22.3), 1.3, 0.9, ros)
		cil("acquari", Vector3(a[0], 3.9, -22.3), 1.05, 3.5, mat("ac_" + a[2], a[1], 0.1, 0, a[1], 1.0))
	cil("acquari", Vector3(11.3, 0.8, -21.6), 1.6, 1.6, ferro)
	box("portone", Vector3(19.85, 2.5, -15), Vector3(0.25, 5, 6.3), gia)
	# pile negli angoli
	var pal := mat("palle", Color(0.35, 0.30, 0.26), 0.4)
	for l in 7:
		for i in (7 - l):
			for j in (7 - l):
				if i + j < 8 - l: sfera("pile", Vector3(19.2 - i * 1.15, 0.6 + l * 1.05, 19.2 - j * 1.15), 0.6, pal)
	var sca := mat("scatole", Color(0.35, 0.22, 0.12), 0.9)
	for l in 9:
		for i in 3: box("pile", Vector3(-19.2 + i * 1.1 * (1.0 - l * 0.06), 0.55 + l * 1.08, 19.0 - (i % 2) * 0.5), Vector3(1.0, 1.05, 1.0), sca, Vector3(0, i * 13 + l * 7, 0))
	# lettini
	var let := mat("lettino", Color(0.6, 0.6, 0.58), 0.5)
	for p in [[-5.2, 6.6, 20], [5.4, 6.4, -25], [-6.0, 14.6, 10], [9.2, -2.0, 80], [9.4, 4.0, 95], [-8.4, 9.2, 60]]:
		box("lettini_prima", Vector3(p[0], 0.32, p[1]), Vector3(0.65, 0.08, 1.3), let, Vector3(0, p[2], 0)); 
	# (platea) due file verso la vasca di lei, viste dalla serranda
	for r in 2:
		for i in 6:
			var px := -11.6 + r * -1.9; var pz := 7.9 + i * 1.25
			box("platea", Vector3(px, 0.32, pz), Vector3(1.3, 0.08, 0.62), let); box("platea", Vector3(px - 0.72, 0.62, pz), Vector3(0.08, 0.72, 0.62), let, Vector3(0, 0, 28))
			if not (r == 0 and i == 3): sfera("platea", Vector3(px + 0.0, 0.62, pz), 0.26, [pal, ros, gia, blu][(i + r) % 4])
	_fila([pal, ros, gia, blu])
	_grandi()
	# palme finte (sagome)
	var fog := mat("foglia", Color(0.07, 0.10, 0.05), 0.7); fog.cull_mode = BaseMaterial3D.CULL_DISABLED
	for p in [Vector3(-8.2, 0, -13.4), Vector3(8.6, 0, -13.6), Vector3(13.6, 0, 10.0), Vector3(-4.6, 0, 16.6)]:
		_palma(p, fog, ferro)
	# tubi
	curva_a = _curva([Vector3(20.0, 8.6, -8.0), Vector3(15.0, 8.5, -8.4), Vector3(10.0, 8.2, -6.4), Vector3(5.6, 7.7, -1.8), Vector3(1.6, 7.1, 1.9), Vector3(-3.4, 6.4, 3.3), Vector3(-7.8, 5.5, 2.7), Vector3(-10.9, 4.5, 1.0), Vector3(-12.6, 3.5, -0.4)])
	curva_b = _curva([Vector3(-20.0, 8.9, 10.8), Vector3(-18.2, 8.6, 9.6), Vector3(-17.2, 7.9, 6.5), Vector3(-17.0, 7.1, 2.5), Vector3(-17.0, 6.2, -1.2), Vector3(-16.6, 5.4, -4.0), Vector3(-15.7, 4.6, -5.6), Vector3(-14.7, 3.9, -6.6)])
	m_vena_a = ShaderMaterial.new(); m_vena_a.shader = load("res://vena.gdshader")
	m_vena_b = m_vena_a.duplicate(); m_vena_b.set_shader_parameter("tinta", Color(0.05, 0.16, 0.42))
	_tubo("tubi", curva_a, 0.86, 28, m_vena_a); _tubo("tubi", curva_b, 0.62, 24, m_vena_b)
	for k in [[Vector3(15, 9.3, -9), Vector3(15, 10.95, -9)], [Vector3(-17.2, 8.4, 6), Vector3(-17.2, 10.95, 6)], [Vector3(-17, 7.6, 3), Vector3(-17, 10.95, 3)], [Vector3(-17, 6.9, 0), Vector3(-17, 10.95, 0)], [Vector3(-16.7, 6.1, -3), Vector3(-16.7, 10.95, -3)], [Vector3(-15.6, 4.9, -6), Vector3(-15.6, 10.95, -6)]]:
		asta("tubi", k[0], k[1], 0.02, ferro)
	for k in [[9.6, 50], [9.6, -20], [1.6, 95], [1.6, 60], [-7.8, 150], [-7.8, 118]]:
		var s := _s_di_x(curva_a, k[0]); var c0 := curva_a.sample_baked(s) + Vector3.UP * 0.86
		var tt := deg_to_rad(k[1]); asta("tubi", c0, Vector3(cos(tt) * 12.9, 11.6, -5 + sin(tt) * 12.9), 0.02, ferro)

func _fila(col: Array) -> void:
	var pts := [Vector3(-0.62,0,12.33), Vector3(-1,0,12.75), Vector3(-1.8,0,13), Vector3(-2.8,0,12.95), Vector3(-3.6,0,12.7), Vector3(-4.6,0,12.55), Vector3(-6,0,12.5), Vector3(-7.5,0,12.55), Vector3(-9,0,12.5), Vector3(-10.5,0,12.45), Vector3(-12,0,12.5), Vector3(-13.5,0,12.45), Vector3(-15,0,12.4), Vector3(-16.3,0,12.2), Vector3(-17.4,0,11.7), Vector3(-18.2,0,10.8), Vector3(-18.3,0,9.25), Vector3(-18.3,0,6), Vector3(-18.3,0,2.9), Vector3(-18.3,0,-0.5), Vector3(-18.3,0,-4.1), Vector3(-17.3,0,-4.9), Vector3(-16.3,0,-5.5), Vector3(-15.3,0,-5.95)]
	var c := _curva(pts); var L := c.get_baked_length()
	var bava := mat("bava", Color(0.4, 0.05, 0.2), 0.1, 0.0, Color(1.0, 0.36, 0.72), 0.55)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(L / 0.25)
	for i in n:
		var a := c.sample_baked(L * i / n); var b := c.sample_baked(L * (i + 1) / n); var t := (b - a).normalized(); var l := Vector3(t.z, 0, -t.x)
		var wa := 0.10 + 0.06 * sin(i * 0.9) + 0.04 * sin(i * 2.3); var wb := 0.10 + 0.06 * sin((i + 1) * 0.9) + 0.04 * sin((i + 1) * 2.3); var u := Vector3(0, 0.006, 0)
		for v in [a - l * wa + u, b + l * wb + u, a + l * wa + u, a - l * wa + u, b - l * wb + u, b + l * wb + u]: st.set_normal(Vector3.UP); st.add_vertex(v)
	bava.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mb := MeshInstance3D.new(); mb.mesh = st.commit(); mb.material_override = bava; gruppo("scia").add_child(mb)
	var giallo := mat("papera", Color(0.75, 0.52, 0.06), 0.35); var arancio := mat("becco", Color(0.8, 0.25, 0.04), 0.4)
	for i in 14:
		var s := 3.0 + i * 2.35; if s > L - 0.6: break
		var p := c.sample_baked(s); var t := (c.sample_baked(minf(s + 0.2, L)) - p).normalized()
		match [0, 0, 1, 0, 2, 0, 3, 0, 0, 1, 0, 2, 0, 0][i]:
			0:
				sfera("fila", p + Vector3(0, 0.15, 0), 0.17, giallo, Vector3(1.0, 0.85, 1.0)); sfera("fila", p + Vector3(0, 0.34, 0) + t * 0.09, 0.105, giallo); sfera("fila", p + Vector3(0, 0.33, 0) + t * 0.20, 0.04, arancio, Vector3(1.2, 0.5, 1.2)); sfera("fila", p + Vector3(0, 0.20, 0) - t * 0.17, 0.05, giallo)
			1: sfera("fila", p + Vector3(0, 0.24, 0), 0.24, col[1])
			2:
				var mi := MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = 0.24; to.outer_radius = 0.42; mi.mesh = to; mi.material_override = col[3]; mi.position = p + Vector3(0, 0.09, 0); gruppo("fila").add_child(mi)
			3:
				var orso := mat("orso", Color(0.30, 0.17, 0.09), 0.95)
				sfera("fila", p + Vector3(0, 0.18, 0), 0.17, orso); sfera("fila", p + Vector3(0, 0.42, 0) + t * 0.03, 0.13, orso)
				for q in [-1.0, 1.0]: sfera("fila", p + Vector3(0, 0.54, 0) + Vector3(t.z, 0, -t.x) * q * 0.10, 0.05, orso); sfera("fila", p + Vector3(0, 0.07, 0) + Vector3(t.z, 0, -t.x) * q * 0.12 + t * 0.14, 0.07, orso)

func _grandi() -> void:
	var giallo := mat("papera", Color(0.75, 0.52, 0.06), 0.35); var arancio := mat("becco", Color(0.8, 0.25, 0.04), 0.4)
	var rosso := mat("pallone_g", Color(0.5, 0.05, 0.04), 0.35); var orso := mat("orso", Color(0.30, 0.17, 0.09), 0.95); var bianco := mat("lettino", Color(0.6, 0.6, 0.58), 0.5)
	var P := [[-14.4, 15.7, 0], [-16.6, 13.0, 1], [-13.3, 12.2, 2], [-17.6, 10.2, 3], [-18.2, 7.2, 0], [-18.2, 4.0, 1], [-18.3, 0.9, 0]]
	for i in P.size():
		var p := Vector3(P[i][0], 0, P[i][1]); var q: Array = P[mini(i + 1, P.size() - 1)]; var t := (Vector3(q[0], 0, q[1]) - p).normalized()
		if i == P.size() - 1: t = Vector3(0.5, 0, -0.86)
		match P[i][2]:
			0:
				sfera("grandi", p + Vector3(0, 0.42, 0), 0.50, giallo, Vector3(1.0, 0.84, 1.0)); sfera("grandi", p + Vector3(0, 0.98, 0) + t * 0.26, 0.31, giallo); sfera("grandi", p + Vector3(0, 0.95, 0) + t * 0.58, 0.12, arancio, Vector3(1.2, 0.5, 1.2)); sfera("grandi", p + Vector3(0, 0.60, 0) - t * 0.50, 0.14, giallo)
			1: sfera("grandi", p + Vector3(0, 0.55, 0), 0.55, rosso)
			2: box("grandi", p + Vector3(0, 0.36, 0), Vector3(1.9, 0.68, 0.10), bianco, Vector3(0, 24, 0)); box("grandi", p + Vector3(0.1, 0.36, 0.28), Vector3(0.07, 0.68, 0.5), bianco, Vector3(0, 24, 0))
			3:
				sfera("grandi", p + Vector3(0, 0.44, 0), 0.42, orso); sfera("grandi", p + Vector3(0, 1.04, 0) + t * 0.05, 0.32, orso)
				for k in [-1.0, 1.0]: sfera("grandi", p + Vector3(0, 1.32, 0) + Vector3(t.z, 0, -t.x) * k * 0.24, 0.12, orso); sfera("grandi", p + Vector3(0, 0.16, 0) + Vector3(t.z, 0, -t.x) * k * 0.30 + t * 0.36, 0.17, orso)
	# lei affacciata nella vasca d'arrivo: capelli, testa, occhio
	var pelle := mat("pelle", Color(0.42, 0.45, 0.68), 0.25); var cap := mat("capelli", Color(0.80, 0.62, 0.66), 0.35)
	var c := Vector3(-12.4, 0.0, 2.2); var v := (Vector3(-18.2, 0.3, 7.2) - c).normalized()
	sfera("lei_acqua", c + Vector3(0, 0.62, 0), 0.42, pelle); sfera("lei_acqua", c + Vector3(0, 0.76, 0) - v * 0.12, 0.56, cap, Vector3(1.05, 1.0, 0.9)); cil("lei_acqua", c + Vector3(0, 0.0, 0), 0.2, 0.6, pelle, 0.16)
	sfera("lei_acqua", c + Vector3(0, 0.62, 0) + v * 0.33, 0.20, mat("occhio_acceso", Color(1, 0.9, 0.95), 0.1, 0, Color(1, .5, .78), 7.0))
	var f := spot("faro", c + Vector3(0, 0.72, 0) + v * 0.55, Vector3(-18.0, 0.55, 7.0), Color(1.0, 0.52, 0.78), 26.0, 26.0, 25.0, true, 1.6); f.spot_attenuation = 0.9; f.spot_angle_attenuation = 0.35; f.light_size = 0.12

func _s_di_x(c: Curve3D, x: float) -> float:
	var L := c.get_baked_length(); var m := 0.0; var d := 1e9
	for i in 400:
		var s := L * i / 399.0; var q := absf(c.sample_baked(s).x - x)
		if q < d: d = q; m = s
	return m

func _bordo(t: float) -> Vector3:
	var d := Vector2(cos(t), sin(t)); var tx := 1e9; var tz := 1e9
	if absf(d.x) > 1e-5: tx = 20.0 / absf(d.x)
	if d.y > 1e-5: tz = 25.0 / d.y
	elif d.y < -1e-5: tz = 19.0 / -d.y
	var k := minf(tx, tz); return Vector3(d.x * k, 11.5, -5 + d.y * k)

func _striscia(st: SurfaceTool, pts: Array, largo: float, alto: float) -> void:
	var cen := Vector3(0, YC, C.z)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
		var n := ((a + b) * 0.5 - cen).normalized(); var t := (b - a).normalized(); var l := t.cross(n).normalized() * largo * 0.5
		var giu := -n * alto
		var q := [[a - l + giu, a + l + giu, b + l + giu, b - l + giu, -n], [a - l, a - l + giu, b - l + giu, b - l, -l.normalized()], [a + l + giu, a + l, b + l, b + l + giu, l.normalized()], [a + l, a - l, b - l, b + l, n]]
		for f in q:
			var ord := [f[0], f[1], f[2], f[0], f[2], f[3]]
			if ((ord[1] - ord[0]) as Vector3).cross(ord[2] - ord[0]).dot(f[4]) > 0.0: ord = [f[0], f[2], f[1], f[0], f[3], f[2]]
			for v in ord: st.set_normal(f[4]); st.add_vertex(v)

func _palma(p: Vector3, fog: Material, tronco: Material) -> void:
	cil("palme", p + Vector3(0, 0.3, 0), 0.55, 0.6, tronco, 0.65)
	var top := p + Vector3(0.35, 5.0, 0.1)
	asta("palme", p + Vector3(0, 0.5, 0), top, 0.12, tronco)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := TAU * k / 9 + p.x; var dir := Vector3(cos(a), 0, sin(a)); var lat := Vector3(-sin(a), 0, cos(a))
		var L := 2.0 + 0.5 * sin(k * 2.7); var pr := top; var wpr := 0.05
		for i in range(1, 9):
			var t := i / 8.0; var q := top + dir * L * (t - 0.25 * t * t) + Vector3.UP * (0.55 * t - 2.6 * t * t); var w := 0.36 * sin(PI * minf(t + 0.08, 1.0)) + 0.02
			for v in [pr - lat * wpr, pr + lat * wpr, q + lat * w, pr - lat * wpr, q + lat * w, q - lat * w]: st.set_normal(Vector3.UP); st.add_vertex(v)
			pr = q; wpr = w
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = fog; gruppo("palme").add_child(mi)

func _curva(pp: Array) -> Curve3D:
	var c := Curve3D.new(); c.bake_interval = 0.1
	for i in pp.size():
		var a: Vector3 = pp[maxi(i - 1, 0)]; var b: Vector3 = pp[mini(i + 1, pp.size() - 1)]; var t := (b - a) / 6.0
		c.add_point(pp[i], -t, t)
	return c

func _tubo(g: String, c: Curve3D, r: float, seg: int, m: Material) -> void:
	var L := c.get_baked_length(); var n := int(L / 0.35) + 1
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var an := []
	for i in n + 1:
		var s := L * i / n; var p := c.sample_baked(s); var t := (c.sample_baked(minf(s + 0.05, L)) - c.sample_baked(maxf(s - 0.05, 0.0))).normalized()
		var up := (Vector3.UP - t * t.y).normalized(); var rr := t.cross(up).normalized(); var riga := []
		for k in seg + 1:
			var a := TAU * k / seg; var d := -up * cos(a) + rr * sin(a); riga.append([p + d * r, d, Vector2(s, float(k) / seg)])
		an.append(riga)
	for i in n:
		for k in seg:
			var q := [an[i][k], an[i][k + 1], an[i + 1][k + 1], an[i + 1][k]]
			var ord := [q[0], q[1], q[2], q[0], q[2], q[3]]
			if ((ord[1][0] - ord[0][0]) as Vector3).cross(ord[2][0] - ord[0][0]).dot(q[0][1]) > 0.0: ord = [q[0], q[2], q[1], q[0], q[3], q[2]]
			for v in ord: st.set_normal(v[1]); st.set_uv(v[2]); st.add_vertex(v[0])
	st.generate_tangents()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; gruppo(g).add_child(mi)
	print("tubo %s: %.1f m, %d triangoli" % [g, L, n * seg * 2])

func lut(freddo: float) -> ImageTexture3D:
	var fette: Array[Image] = []
	for b in 32:
		var img := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
		for g in 32:
			for r in 32:
				var c := Vector3(r / 31.0, g / 31.0, b / 31.0); var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				var v := c.lerp(Vector3(l, l, l), 0.18 if freddo > 0.9 else 0.08)
				v += Vector3(-0.025, 0.006, 0.035) * (1.0 - smoothstep(0.0, 0.55, l)) * freddo
				v = (v - Vector3.ONE * 0.5) * 1.06 + Vector3.ONE * 0.5 if freddo > 0.9 else (v - Vector3.ONE * 0.18) * 1.05 + Vector3.ONE * 0.18
				img.set_pixel(r, g, Color(clampf(v.x, 0, 1), clampf(v.y, 0, 1), clampf(v.z, 0, 1)))
		fette.append(img)
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGB8, 32, 32, 32, false, fette); return t

func ambiente() -> void:
	env = Environment.new(); cielo = ShaderMaterial.new(); cielo.shader = load("res://cielo_tempesta.gdshader")
	var sky := Sky.new(); sky.sky_material = cielo; sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = 4; env.set("tonemap_agx_contrast", 1.15); env.adjustment_enabled = true
	env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 2.4; env.ssao_power = 1.7
	env.ssr_enabled = true
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 56.0; env.volumetric_fog_anisotropy = 0.3; env.volumetric_fog_sky_affect = 0.0
	var we := WorldEnvironment.new(); we.environment = env; attr = CameraAttributesPractical.new(); we.camera_attributes = attr; root3.add_child(we)

func luci_fisse() -> void:
	# come LookSala oggi: 29 neon (bianche al 40%), 20 rosse, 4 calde, luna, lampione
	var neon := [[19.7,16],[-19.7,16],[-19.7,12],[19.7,8],[-19.7,8],[19.7,4],[-19.7,4],[19.7,0],[19.7,-4],[-19.7,-4],[-19.7,-12],[19.7,-20],[-19.7,-20],[-16,19.7],[-16,-23.7],[-12,19.7],[-12,-23.7],[-8,19.7],[-8,-23.7],[-4,19.7],[-4,-23.7],[4,19.7],[8,19.7],[8,-23.7],[12,19.7],[12,-23.7],[16,19.7],[16,-23.7]]
	var mn := mat("tubo_neon", Color(1,1,1), 0.5, 0, Color(0.8,1,0.93), 2.4)
	for i in neon.size():
		var p := Vector3(neon[i][0], 3.88, neon[i][1])
		var s := spot("neon_oggi", p, p + Vector3.DOWN, Color(0.78,1,0.9), 1.2, 8.0, 62.0, false, 0.6); s.spot_attenuation = 1.3; s.spot_angle_attenuation = 1.2
		box("neon_oggi", p, Vector3(0.06, 0.06, 1.2) if absf(p.x) > 19 else Vector3(1.2, 0.06, 0.06), mn)
	var ros := [[19.9,2.9,6],[19.9,2.9,-5],[-19.9,2.9,4],[-19.9,2.9,-8],[-19.9,2.9,-20],[-6,2.9,-23.9],[8,2.9,-23.9],[-5,2.9,19.9],[5,2.9,19.9],[19.9,8.6,0],[-19.9,8.6,-12],[-12,8.6,-23.9],[12,8.6,19.9],[2,8.6,-23.9],[19.9,8.6,-14],[-19.9,8.6,6],[19.9,2.9,14],[-19.9,2.9,16],[19.9,8.6,12],[-14,8.6,19.9]]
	var mr := mat("lampada_rossa", Color(1,0.1,0.05), 0.5, 0, Color(1,0.05,0.02), 6.0)
	for r in ros:
		var p := Vector3(r[0], r[1], r[2]); omni("rosse_oggi", p * Vector3(0.985, 1, 0.985), Color(1.0,0.035,0.02), 5.5, 7.0, 1.8, false, 2.5); sfera("rosse_oggi", p, 0.1, mr)
	# nuove: poche, con un perché
	for r in [[-19.9,2.9,16],[-6,2.9,-23.9],[19.9,8.6,-14],[19.9,2.9,6],[5,2.9,19.9]]:
		var p := Vector3(r[0], r[1], r[2]); omni("rosse_nuove", p * Vector3(0.985, 1, 0.985), Color(1.0,0.035,0.02), 5.0, 8.0, 1.6, false, 2.0); sfera("rosse_nuove", p, 0.1, mr)
	for n in [[-12,-23.7],[-8,-23.7],[8,-23.7],[12,-23.7],[-19.7,-12],[19.7,4]]:
		var p := Vector3(n[0], 3.88, n[1]); var s := spot("neon_nuovi", p, p + Vector3.DOWN, Color(0.72,0.95,0.86), 3.2, 9.0, 66.0, false, 1.0); s.spot_attenuation = 1.1
		box("neon_nuovi", p, Vector3(0.06, 0.06, 1.2) if absf(p.x) > 19 else Vector3(1.2, 0.06, 0.06), mn)
	luna = DirectionalLight3D.new(); luna.shadow_enabled = true; luna.directional_shadow_max_distance = 60; root3.add_child(luna); luna.rotation_degrees = Vector3(-62, 25, 0)
	lampo = DirectionalLight3D.new(); lampo.shadow_enabled = true; lampo.directional_shadow_max_distance = 60; lampo.light_color = Color(0.74,0.82,1); lampo.visible = false; root3.add_child(lampo)
	# lampione sul viso
	spot("lampione", Vector3(1.6, 4.45, 13.2), Vector3(0, 1.9, 11.9), Color(1.0,0.66,0.36), 9.0, 8.0, 30.0, true, 2.0); sfera("lampione", Vector3(1.6, 4.5, 13.2), 0.09, mat("lampadina", Color(1,1,1), .5, 0, Color(1,.75,.45), 8.0))
	omni("festone", Vector3(-14.4, 3.6, -21.2), Color(1.0,0.74,0.42), 2.4, 10.0, 1.2, false, 1.2)
	omni("insegne", Vector3(-3.0, 7.4, -23.2), Color(1.0,0.35,0.7), 2.6, 8.0, 1.2, false, 2.0)
	var pesce := mat("neon_rosa", Color(1,.5,.8), .5, 0, Color(1,.35,.7), 5.0)
	for i in 14:
		var a := TAU * i / 14; asta("insegne", Vector3(-3.0 + 1.3 * cos(a), 7.6 + 0.55 * sin(a), -23.8), Vector3(-3.0 + 1.3 * cos(a + TAU / 14), 7.6 + 0.55 * sin(a + TAU / 14), -23.8), 0.03, pesce)
	# acquari e portone (dopo il ritorno)
	spot("vetrate", Vector3(16.9, 4.2, -21.0), Vector3(14.6, 0, -15.5), Color(1.0,0.66,0.10), 7.0, 14.0, 34.0, false, 1.6); spot("vetrate", Vector3(5.7, 4.2, -21.0), Vector3(5.2, 0, -15.2), Color(0.10,0.28,1.0), 9.0, 14.0, 34.0, false, 1.6)
	for i in 22: sfera("vetrate", Vector3(19.7, 0.3 + (i % 11) * 0.48, -11.7 if i < 11 else -18.3), 0.06, mat("lampadina", Color(1,1,1)))
	for i in 13: sfera("vetrate", Vector3(19.7, 5.2, -11.7 - i * 0.55), 0.06, mat("lampadina", Color(1,1,1)))
	omni("vetrate", Vector3(18.6, 3.0, -15), Color(1.0,0.72,0.42), 1.4, 7.0)
	# la campana: un faro rosa largo dall'alto, che batte con la cupola
	var f := spot("campana", Vector3(0, 17.2, -5), Vector3(0, 0, -5), Color(1.0,0.46,0.74), 5.0, 30.0, 58.0, true, 1.4); f.spot_attenuation = 0.6; f.spot_angle_attenuation = 0.8; f.light_size = 0.5

func accendi(nomi: Array) -> void:
	for g in ["neon_oggi","rosse_oggi","rosse_nuove","neon_nuovi","lampione","festone","insegne","vetrate","campana","tubi","palme","platea","lettini_prima","lei","acqua_onde","pioggia","fila","scia","grandi","lei_acqua","faro"]:
		gruppo(g).visible = g in nomi

func modo(m: String) -> void:
	lampo.visible = false; cielo.set_shader_parameter("lampo", 0.0); cielo.set_shader_parameter("fulmine", 0.0); m_membrana.set_shader_parameter("lampo", 0.0)
	for x in [m_campana, m_membrana]: x.set_shader_parameter("apre", 0.0); x.set_shader_parameter("iride", 0.0)
	for v in [m_vena_a, m_vena_b]: v.set_shader_parameter("luce_energia", 0.0); v.set_shader_parameter("acqua", 0.0)
	env.fog_enabled = false
	var oggi := m.begins_with("oggi")
	if oggi:
		env.ambient_light_color = Color(0.06,0.1,0.11); env.ambient_light_energy = 0.7; env.volumetric_fog_density = 0.015; env.volumetric_fog_albedo = Color(0.7,0.78,0.8)
		env.adjustment_color_correction = lut(1.0); _luna(Vector3(0.25, -1.0, 0.18), Color(0.55,0.66,1.0), 0.3, 1.3, 0.75); m_pioggia.set_shader_parameter("forza", 0.0)
		attr.dof_blur_far_enabled = true; attr.dof_blur_far_distance = 14; attr.dof_blur_far_transition = 10; attr.dof_blur_amount = 0.04
	else:
		env.ambient_light_color = Color(0.085,0.095,0.10); env.ambient_light_energy = 0.42; env.volumetric_fog_density = 0.012; env.volumetric_fog_albedo = Color(0.74,0.78,0.79)
		env.adjustment_color_correction = lut(0.25); _luna(Vector3(0.12, -1.0, 0.80), Color(0.66,0.78,0.90), 1.5, 0.5); m_pioggia.set_shader_parameter("forza", 0.10); m_pioggia.set_shader_parameter("colore", Color(0.6,0.75,0.9)); m_acqua.set_shader_parameter("rosa_e", 0.0); m_acqua.set_shader_parameter("fase", 0.0)
		attr.dof_blur_far_enabled = false
		env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_light_color = Color(0.040,0.052,0.060); env.fog_light_energy = 1.0; env.fog_depth_begin = 9.0; env.fog_depth_end = 46.0; env.fog_depth_curve = 1.1; env.fog_density = 0.72; env.fog_sky_affect = 0.0
	match m:
		"oggi_accese": accendi(["neon_oggi","rosse_oggi","lampione","festone","insegne","lettini_prima","lei"])
		"oggi_buio": accendi(["rosse_oggi","lettini_prima","vetrate"])
		"nuovo_accese", "nuovo_girata":
			accendi(["neon_nuovi","rosse_nuove","lampione","festone","insegne","lettini_prima","lei","tubi","palme","pioggia"])
			gruppo("lei").transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 20)) if m == "nuovo_girata" else Transform3D.IDENTITY
		"nuovo_lampo":
			accendi(["neon_nuovi","rosse_nuove","lampione","festone","insegne","lettini_prima","lei","tubi","palme","pioggia"])
			_lampo(0.9)
		"scivolo", "respiro", "faro", "vena", "fossa", "vetrate", "specchio", "occhio", "palpebra":
			accendi(["tubi","palme","acqua_onde","pioggia","grandi","scia"] + (["campana"] if m in ["respiro", "vena", "fossa", "vetrate", "specchio", "occhio", "palpebra"] else []) + (["vetrate"] if m == "vetrate" else []) + (["lei_acqua", "faro"] if m == "faro" else []))
			var pieno := 0.0 if m in ["scivolo", "faro"] else (0.45 if m in ["vena", "vetrate"] else 1.0)
			env.ambient_light_color = Color(0.085,0.092,0.10).lerp(Color(0.13,0.075,0.115), pieno); env.fog_light_color = Color(0.030,0.038,0.046).lerp(Color(0.080,0.038,0.066), pieno)
			_luna(Vector3(0.12, -1.0, 0.80), Color(0.66,0.78,0.90).lerp(Color(1.0,0.42,0.72), minf(pieno * 2.0, 1.0)), lerpf(0.30, 1.6, pieno), 0.5)
			var f: SpotLight3D = gruppo("campana").get_child(0); f.light_energy = 8.0 * pieno; f.spot_range = 48.0; f.shadow_enabled = false
			m_pioggia.set_shader_parameter("colore", Color(1.0, 0.55, 0.8) if pieno > 0.0 else Color(0.6,0.75,0.9)); m_pioggia.set_shader_parameter("forza", 0.06 + 0.22 * pieno)
			for x in [m_campana, m_membrana]:
				x.set_shader_parameter("apre", 1.0 if pieno > 0.0 else 0.0); x.set_shader_parameter("battito", 0.80); x.set_shader_parameter("energia", 2.6 * maxf(pieno, 0.4)); 
			m_campana.set_shader_parameter("attenta", 0.0)
			m_acqua.set_shader_parameter("fase", 0.0); m_acqua.set_shader_parameter("altezza", 0.05)
			for v in [m_vena_a, m_vena_b]: v.set_shader_parameter("acqua", 1.0)
			if m in ["occhio", "palpebra"]:
				_luna(Vector3(0.12, -1.0, 0.80), Color(1.0,0.42,0.72), 0.5, 0.5); f.light_energy = 10.0
				for x in [m_campana, m_membrana]:
					x.set_shader_parameter("iride", 1.0); x.set_shader_parameter("pupilla_c", Vector2(1.6, -0.9)); x.set_shader_parameter("pupilla_r", 3.1); x.set_shader_parameter("palpebra", 0.0 if m == "occhio" else 0.62); x.set_shader_parameter("energia", 2.6)
			if m == "scivolo":
				var s := curva_a.get_baked_length() * 0.52; m_vena_a.set_shader_parameter("luce_s", s); m_vena_a.set_shader_parameter("luce_energia", 7.0); _luce_vena(curva_a.sample_baked(s) + Vector3(0, -1.15, 0)); _lv.light_energy = 16.0; _lv.omni_range = 26.0; _lv.omni_attenuation = 0.8; _lv.shadow_enabled = true
			elif m == "vena":
				var s := curva_b.get_baked_length() * 0.42; m_vena_b.set_shader_parameter("luce_s", s); m_vena_b.set_shader_parameter("luce_energia", 7.0); _luce_vena(curva_b.sample_baked(s) + Vector3(0.0, -0.9, 0)); _lv.light_energy = 11.0; _lv.omni_range = 16.0; _lv.omni_attenuation = 1.0; _lv.shadow_enabled = true
				m_campana.set_shader_parameter("attenta", 0.7); m_campana.set_shader_parameter("punto", curva_b.sample_baked(s))
			elif m == "fossa":
				var s2 := curva_b.get_baked_length() * 0.93; m_vena_b.set_shader_parameter("luce_s", s2); m_vena_b.set_shader_parameter("luce_energia", 7.0); _luce_vena(curva_b.sample_baked(s2) + Vector3(0, -0.7, 0)); _lv.light_energy = 11.0; _lv.omni_range = 16.0; _lv.omni_attenuation = 1.0; _lv.shadow_enabled = true
				m_campana.set_shader_parameter("attenta", 1.0); m_campana.set_shader_parameter("punto", Vector3(-13.5, 0, -7))
	if _lv: _lv.visible = m in ["scivolo", "vena", "fossa"]

func _lampo(q: float) -> void:
	var az := PI * 0.97; var v := Vector3(sin(az) * cos(0.95), sin(0.95), cos(az) * cos(0.95))
	lampo.visible = true; lampo.light_energy = 2.9 * q; lampo.light_angular_distance = 0.2; lampo.look_at_from_position(Vector3.ZERO, -v)
	cielo.set_shader_parameter("lampo", q); cielo.set_shader_parameter("lampo_dir", v); cielo.set_shader_parameter("fulmine", 0.6); m_membrana.set_shader_parameter("lampo", q); m_pioggia.set_shader_parameter("forza", 0.5); m_pioggia.set_shader_parameter("colore", Color(0.8,0.9,1.0))

func _luna(dir: Vector3, c: Color, e: float, ang: float, op := 1.0) -> void:
	luna.look_at_from_position(Vector3.ZERO, dir.normalized()); luna.light_color = c; luna.light_energy = e; luna.light_angular_distance = ang; luna.shadow_opacity = op

var _probe: ReflectionProbe
var _lv: OmniLight3D
func _luce_vena(p: Vector3) -> void:
	if _lv == null: _lv = OmniLight3D.new(); _lv.light_color = Color(1.0,0.45,0.75); _lv.omni_range = 11.0; _lv.omni_attenuation = 1.3; _lv.light_volumetric_fog_energy = 2.0; gruppo("tubi").add_child(_lv)
	_lv.light_energy = 7.0; _lv.position = p

const CARTOLINE := {
	"1_soglia": [Vector3(0, 1.6, 19.0), Vector3(0, 3.0, 0)],
	"1b_soglia_vicino": [Vector3(0.6, 1.6, 16.4), Vector3(0, 2.6, 8)],
	"2_spiaggia": [Vector3(1.0, 1.6, -15.5), Vector3(0, 2.4, 8)],
	"3_fondo": [Vector3(0.6, -0.65, -2.0), Vector3(-1.5, 3.2, 10)],
	"4_serranda": [Vector3(-15.0, 1.6, 18.2), Vector3(-5.5, 3.6, 0)],
	"5_fossa": [Vector3(-18.0, 1.6, -0.5), Vector3(-13.2, 2.6, -8.5)],
	"5b_ovest": [Vector3(-18.2, 1.6, 9.5), Vector3(-14.5, 3.2, -6)],
	"6_vetrate": [Vector3(3.0, 1.6, -13.8), Vector3(14.5, 2.8, -19.5)],
	"7_riva": [Vector3(0.0, 1.6, -13.7), Vector3(0.6, -1.2, -8.0)],
	"9_portone": [Vector3(17.6, 1.6, -14.4), Vector3(1.5, 10.6, -5.4)],
	"9b_centro": [Vector3(4.5, 1.6, -14.5), Vector3(-0.6, 12.0, -3.4)],
	"8_faro": [Vector3(-19.2, 1.05, 9.2), Vector3(-16.2, 1.15, 5.1)],
}

func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var lista := a[1].split(",")
	if a.size() < 3: lista = PackedStringArray(["oggi_accese:1_soglia", "nuovo_accese:1_soglia", "nuovo_lampo:1_soglia", "nuovo_girata:3_fondo", "scivolo:4_serranda", "respiro:4_serranda", "faro:8_faro", "vena:5b_ovest", "fossa:5_fossa", "vetrate:6_vetrate", "specchio:7_riva", "occhio:9_portone", "palpebra:9_portone", "occhio:9b_centro"])
	DirAccess.make_dir_recursive_absolute(out)
	root3 = Node3D.new(); root.add_child(root3)
	ambiente(); costruisci(); luci_fisse()
	var probe := ReflectionProbe.new(); probe.size = Vector3(40, 18, 44); probe.position = Vector3(0, 5, -2); probe.box_projection = true; probe.interior = true; probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; probe.intensity = 0.8; probe.update_mode = ReflectionProbe.UPDATE_ONCE; root3.add_child(probe); _probe = probe
	cam = Camera3D.new(); cam.fov = 62; cam.near = 0.05; cam.far = 200; root3.add_child(cam); cam.make_current()
	for v in lista:
		var p := v.split(":"); modo(p[0])
		var q: Array = CARTOLINE[p[1]]; cam.look_at_from_position(q[0], q[1])
		if _probe: _probe.position = _probe.position + Vector3(0, 0.001, 0)
		for i in 14: await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image(); var f := out.path_join("%s__%s.png" % [p[1], p[0]]); im.save_png(f)
		print("scatto %s  draw %d  prim %d" % [f.get_file(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
