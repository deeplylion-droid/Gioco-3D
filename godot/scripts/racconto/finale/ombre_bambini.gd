class_name OmbreBambini
extends RefCounted
## Corpi che non si vedono: fanno soltanto ombra. Sono quelli di allora, senza maschere: un berretto, due codini, una testa
## riccia. E il più piccolo, coi braccioli. Una mesh sola a testa, piedi nell'origine, faccia verso +Z.

## chi -> altezza (m)
const ALTI := {&"margherita": 1.10, &"berretto": 1.30, &"squalo": 1.24, &"aquilone": 1.28, &"ape": 1.36, &"balena": 1.02, &"treccia": 1.46, &"fiocco": 1.18}


## Com'erano vestiti: maglia, capelli.
const COLORI := {
	&"margherita": [Color(0.80, 0.62, 0.16), Color(0.50, 0.33, 0.13)], &"berretto": [Color(0.10, 0.14, 0.28), Color(0.05, 0.04, 0.04)],
	&"squalo": [Color(0.42, 0.62, 0.16), Color(0.72, 0.58, 0.30)], &"aquilone": [Color(0.30, 0.13, 0.46), Color(0.04, 0.03, 0.03)],
	&"ape": [Color(0.62, 0.48, 0.08), Color(0.04, 0.03, 0.03)], &"balena": [Color(0.74, 0.76, 0.78), Color(0.05, 0.04, 0.03)],
	&"treccia": [Color(0.08, 0.34, 0.38), Color(0.46, 0.17, 0.05)], &"fiocco": [Color(0.72, 0.36, 0.46), Color(0.04, 0.03, 0.04)]}


## Solo l'ombra. [param mani]: quanto sono larghe le braccia, dal centro alla mano (m), e a che altezza.
static func crea(chi: StringName, mani := Vector2(0.36, 0.60), alza := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_corpo(chi, mani, {"maglia": st, "pelle": st, "capelli": st, "arancio": st}, alza)
	var m := MeshInstance3D.new()
	m.name = "Ombra" + String(chi).capitalize()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m


## Lo stesso corpo, vestito: solo per la foto di allora, da lontano e mezzo in ombra. Senza viso.
static func vestito(chi: StringName, mani := Vector2(0.17, 0.50)) -> Node3D:
	var n := Node3D.new()
	var parti := {}
	for p: String in ["maglia", "pelle", "capelli", "arancio"]:
		parti[p] = SurfaceTool.new()
		(parti[p] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	_corpo(chi, mani, parti)
	var pelle: Color = {&"ape": Color(0.24, 0.13, 0.08), &"aquilone": Color(0.27, 0.15, 0.09), &"balena": Color(0.36, 0.21, 0.13)}.get(chi, Color(0.66, 0.46, 0.36))
	for p: String in parti:
		var m := MeshInstance3D.new()
		m.mesh = (parti[p] as SurfaceTool).commit()
		if m.mesh.get_surface_count() == 0:
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_color = {"maglia": COLORI[chi][0], "pelle": pelle, "capelli": COLORI[chi][1], "arancio": Color(0.80, 0.24, 0.03)}[p]
		mat.roughness = 0.35 if p == "arancio" else 0.85
		m.material_override = mat
		n.add_child(m)
	return n


static func _corpo(chi: StringName, mani: Vector2, st: Dictionary, alza := false) -> void:
	var h: float = ALTI[chi]
	var piccolo := 1.0 if chi == &"balena" else 0.0
	# (cinque anni: la testa è un quarto dell'altezza e le gambe sono corte)
	var t := h * (0.115 + 0.027 * piccolo)
	var spalla := h - t * 2.0 - 0.045 + 0.018 * piccolo
	var anca := h * (0.42 - 0.085 * piccolo)
	for s: float in [-1.0, 1.0]:
		_osso(st.pelle, Vector3(s * 0.065, 0.04, 0), Vector3(s * 0.058, anca * 0.52, 0), 0.040 + 0.006 * piccolo, 0.045)
		_osso(st.maglia, Vector3(s * 0.060, anca * 0.55, 0), Vector3(s * 0.052, anca * 0.95, 0), 0.068, 0.072)
		_osso(st.pelle, Vector3(s * 0.07, 0.03, -0.01), Vector3(s * 0.085, 0.03, 0.10), 0.036, 0.032)
		var mano := Vector3(s * mani.x, mani.y, 0)
		var gomito := Vector3(s * lerpf(0.13, mani.x, 0.5), lerpf(spalla, mani.y, 0.62), 0.0)
		if piccolo > 0.0 and s > 0.0 and alza:
			# una mano appena alzata, come chi saluta e non è sicuro
			gomito = Vector3(0.235, spalla - 0.055, 0.0)
			mano = Vector3(0.300, spalla + 0.115, 0.0)
		_osso(st.maglia, Vector3(s * 0.095, spalla - 0.02, 0), Vector3(s * 0.095, spalla - 0.02, 0).lerp(gomito, 0.55), 0.045, 0.044)
		_osso(st.pelle, Vector3(s * 0.10, spalla - 0.02, 0), gomito, 0.032, 0.029)
		_osso(st.pelle, gomito, mano, 0.029, 0.023)
		_palla(st.pelle, mano + (mano - gomito).normalized() * 0.025, Vector3(0.036, 0.040, 0.026))
		if mano.y > spalla:
			for i in 4:
				var d := Vector3(0.42 * (i - 1.5) * 0.62 + 0.25, 1.0, 0).normalized()
				_osso(st.pelle, mano + d * 0.045, mano + d * 0.085, 0.0125, 0.010)
		_palla(st.pelle, Vector3(s * t * 0.92 + (0.042 if alza else 0.0), h - t * 1.08 - (0.012 + 0.022 * s if alza else 0.0), 0), Vector3(0.018, 0.026, 0.016), 8)
		if chi == &"balena":
			# i braccioli: due cuscinetti gonfi, larghi quasi come la testa
			var c := Vector3(s * 0.10, spalla - 0.02, 0).lerp(gomito, 0.62)
			var asse := (gomito - Vector3(s * 0.10, spalla - 0.02, 0)).normalized()
			_osso(st.arancio, c - asse * 0.018, c + asse * 0.018, 0.088, 0.088)
		if chi in [&"aquilone", &"fiocco"]:
			_palla(st.capelli, Vector3(s * t * (1.15 if chi == &"aquilone" else 1.05), h - t * 0.55, -0.01), Vector3.ONE * (0.062 if chi == &"aquilone" else 0.036))
			if chi == &"fiocco":
				_osso(st.capelli, Vector3(s * t * 1.15, h - t * 0.6, 0), Vector3(s * t * 1.55, h - t * 1.9, 0), 0.030, 0.014)
	# il busto: più largo in basso, come i piccoli
	_osso(st.maglia, Vector3(0, anca + 0.01, 0), Vector3(0, spalla - 0.045, 0), 0.112 + 0.016 * piccolo, 0.088)
	if chi != &"balena":
		_osso(st.arancio, Vector3(0, h * 0.50, 0.012), Vector3(0, spalla - 0.05, 0.012), 0.118, 0.102)
	# (il più piccolo tiene la testa un po' piegata, verso la mano che alza)
	var testa := Vector3(0.042 if alza else 0.0, h - t - (0.012 if alza else 0.0), 0)
	_osso(st.pelle, Vector3(0, spalla - 0.03, 0), testa - Vector3(0, t * 0.7, 0), 0.040, 0.040)
	_palla(st.pelle, testa, Vector3(t * 0.90, t, t * 0.92), 18)
	_palla(st.capelli, testa + Vector3(0, t * 0.10, -t * 0.12), Vector3(t * 0.95, t * 0.98, t * 0.92), 18)
	match chi:
		&"balena":
			for i in 5:
				var a := (i - 2) * 0.38 + (0.24 if alza else 0.0)
				_palla(st.capelli, testa + Vector3(sin(a), cos(a), 0) * t * 0.90, Vector3.ONE * t * [0.20, 0.27, 0.24, 0.29, 0.19][i], 10)
		&"berretto":
			_palla(st.arancio, Vector3(0, h - t * 0.72, 0), Vector3(t * 0.98, t * 0.80, t * 1.02))
			_osso(st.arancio, Vector3(0, h - t * 0.78, t * 0.5), Vector3(t * 0.9, h - t * 0.82, t * 1.3), 0.05, 0.03)
		&"margherita":
			for i in 13:
				var a := TAU * i / 13.0
				_palla(st.capelli, Vector3(cos(a) * t * 1.02, h - t * 0.95 + sin(a) * t * 1.02, -t * 0.25), Vector3.ONE * 0.048)
		&"treccia":
			for i in 5:
				_palla(st.capelli, Vector3(t * (0.9 + 0.12 * i), h - t * (1.5 + 0.62 * i), -0.02), Vector3(0.036, 0.046, 0.036) * (1.0 - 0.09 * i))
	if chi in [&"margherita", &"aquilone", &"treccia", &"fiocco"]:
		_osso(st.maglia, Vector3(0, h * 0.50, 0), Vector3(0, h * 0.33, 0), 0.10, 0.165)


## Una mano grande che scende dall'alto, aperta: palmo e cinque dita lunghe, le dita verso -Y. Alta circa 34 cm.
static func mano_grande() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_osso(st, Vector3(0, 0.60, 0), Vector3(0, 0.10, 0), 0.036, 0.030)
	_osso(st, Vector3(-0.02, 0.05, 0), Vector3(0.02, -0.02, 0), 0.050, 0.046)
	for d: Array in [[-0.045, 0.52, 0.10], [-0.020, 0.16, 0.155], [0.004, 0.0, 0.17], [0.028, -0.14, 0.155], [0.048, -0.34, 0.12]]:
		var base := Vector3(float(d[0]), -0.03 if float(d[0]) > -0.04 else 0.03, 0)
		var verso := Vector3(-sin(float(d[1])), -cos(float(d[1])), 0)
		var nocca := base + verso * float(d[2]) * 0.5
		_osso(st, base, nocca, 0.0125, 0.0105)
		_osso(st, nocca, nocca + (verso + Vector3(0.10 * signf(-float(d[1]) - 0.01), 0, 0)).normalized() * float(d[2]) * 0.55, 0.0105, 0.006)
	var m := MeshInstance3D.new()
	m.name = "OmbraMano"
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m


static func _osso(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = ra
	c.top_radius = rb
	c.height = maxf(a.distance_to(b), 0.001)
	c.radial_segments = 14
	c.rings = 0
	var v := (b - a).normalized()
	var base := Basis.IDENTITY if v.is_equal_approx(Vector3.UP) else (Basis(Vector3.RIGHT, PI) if v.is_equal_approx(Vector3.DOWN) else Basis(Quaternion(Vector3.UP, v)))
	st.append_from(c, 0, Transform3D(base, (a + b) * 0.5))
	_palla(st, a, Vector3.ONE * ra, 8)
	_palla(st, b, Vector3.ONE * rb, 8)


static func _palla(st: SurfaceTool, c: Vector3, r: Vector3, giri := 12) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = giri
	s.rings = giri / 2
	st.append_from(s, 0, Transform3D(Basis.from_scale(r), c))


static func _ciambella(st: SurfaceTool, c: Vector3, asse: Vector3, r: float, spesso: float) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - spesso * 0.5
	t.outer_radius = r + spesso
	t.rings = 14
	t.ring_segments = 8
	st.append_from(t, 0, Transform3D(Basis(Quaternion(Vector3.UP, asse)), c))
