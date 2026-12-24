class_name OmbreBambini
extends RefCounted
## Corpi che non si vedono: fanno soltanto ombra. Sono quelli di allora, senza maschere: un berretto, due codini, una testa
## riccia. E il più piccolo, coi braccioli. Una mesh sola a testa, piedi nell'origine, faccia verso +Z.

## chi -> altezza (m)
const ALTI := {&"margherita": 1.10, &"berretto": 1.30, &"squalo": 1.24, &"aquilone": 1.28, &"ape": 1.36, &"balena": 1.02, &"treccia": 1.46, &"fiocco": 1.18}


## [param mani]: quanto sono larghe le braccia, dal centro alla mano (m), e a che altezza.
static func crea(chi: StringName, mani := Vector2(0.36, 0.60)) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = ALTI[chi]
	var t := h * 0.115
	var spalla := h - t * 2.0 - 0.07
	for s: float in [-1.0, 1.0]:
		_osso(st, Vector3(s * 0.06, 0.04, 0), Vector3(s * 0.055, h * 0.44, 0), 0.040, 0.052)
		_osso(st, Vector3(s * 0.06, 0.03, 0), Vector3(s * 0.075, 0.03, 0.10), 0.034, 0.030)
		var gomito := Vector3(s * lerpf(0.13, mani.x, 0.5), lerpf(spalla, mani.y, 0.62), 0.0)
		_osso(st, Vector3(s * 0.11, spalla, 0), gomito, 0.034, 0.028)
		_osso(st, gomito, Vector3(s * mani.x, mani.y, 0), 0.028, 0.024)
		_palla(st, Vector3(s * mani.x, mani.y - 0.02, 0), Vector3.ONE * 0.036)
		if chi == &"balena":
			# i braccioli: due ciambelle grosse, più larghe della testa
			_ciambella(st, Vector3(s * 0.135, spalla - 0.075, 0).lerp(gomito, 0.35), (gomito - Vector3(s * 0.11, spalla, 0)).normalized(), 0.062, 0.042)
		if chi in [&"aquilone", &"fiocco"]:
			_palla(st, Vector3(s * t * (1.15 if chi == &"aquilone" else 1.05), h - t * 0.55, -0.01), Vector3.ONE * (0.062 if chi == &"aquilone" else 0.036))
			if chi == &"fiocco":
				_osso(st, Vector3(s * t * 1.15, h - t * 0.6, 0), Vector3(s * t * 1.55, h - t * 1.9, 0), 0.030, 0.014)
	_osso(st, Vector3(0, h * 0.42, 0), Vector3(0, spalla, 0), 0.094, 0.098)
	_osso(st, Vector3(0, spalla, 0), Vector3(0, h - t * 1.6, 0), 0.040, 0.036)
	_palla(st, Vector3(0, h - t, 0), Vector3(t * 0.88, t, t * 0.95))
	match chi:
		&"berretto":
			_palla(st, Vector3(0, h - t * 0.72, 0), Vector3(t * 0.98, t * 0.80, t * 1.02))
			_osso(st, Vector3(-0.05, h - t * 0.78, t * 0.9), Vector3(0.05, h - t * 0.78, t * 0.9), 0.03, 0.03)
			_osso(st, Vector3(0, h - t * 0.78, t * 0.5), Vector3(t * 0.9, h - t * 0.82, t * 1.3), 0.05, 0.03)
		&"margherita":
			for i in 11:
				var a := TAU * i / 11.0
				_palla(st, Vector3(cos(a) * t * 1.02, h - t * 0.95 + sin(a) * t * 1.02, -0.01), Vector3.ONE * 0.048)
		&"treccia":
			for i in 5:
				_palla(st, Vector3(t * (0.9 + 0.12 * i), h - t * (1.5 + 0.62 * i), -0.02), Vector3(0.036, 0.046, 0.036) * (1.0 - 0.09 * i))
	if chi in [&"margherita", &"aquilone", &"treccia", &"fiocco"]:
		_osso(st, Vector3(0, h * 0.50, 0), Vector3(0, h * 0.33, 0), 0.10, 0.165)
	var m := MeshInstance3D.new()
	m.name = "Ombra" + String(chi).capitalize()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m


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
	c.radial_segments = 10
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
