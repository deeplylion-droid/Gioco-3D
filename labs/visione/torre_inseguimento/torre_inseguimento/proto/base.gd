
extends RefCounted
## Attrezzi del prototipo: linee dei tubi (coordinate di Blender come nel gioco), mesh, corpo d'ombra.
const R := 0.78
static func b(v: Array) -> Vector3: return Vector3(v[0], v[2], -v[1])

static func linee() -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://gola.json"))
	var out := {}
	for k in d:
		var p := PackedVector3Array()
		for q in d[k]["punti"]: p.append(b(q))
		out[k] = p
	return out

static func tratti() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://gola.json"))

static func punto(l: PackedVector3Array, s: float) -> Vector3:
	var x := clampf(s / 0.5, 0.0, l.size() - 1.001); var i := int(x)
	return l[i].lerp(l[i + 1], x - i)
static func tang(l: PackedVector3Array, s: float) -> Vector3:
	return (punto(l, s + 0.6) - punto(l, s - 0.6)).normalized()
static func telaio(l: PackedVector3Array, s: float) -> Basis:
	var t := tang(l, s); var lato := t.cross(Vector3.UP).normalized(); var su := lato.cross(t).normalized()
	return Basis(lato, su, -t)

static func tubo(l: PackedVector3Array, s0: float, s1: float, r := R, col := 40, passo := 0.4) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var tg := PackedFloat32Array()
	var m := int(ceil((s1 - s0) / passo))
	for i in m + 1:
		var s := s0 + (s1 - s0) * i / m
		var c := punto(l, s); var f := telaio(l, s)
		for k in col + 1:
			var a := TAU * k / col
			var d := f.x * sin(a) - f.y * cos(a)
			v.append(c + d * r); n.append(d); uv.append(Vector2(float(k) / col, s))
			var ta := (f.x * cos(a) + f.y * sin(a)); tg.append_array([ta.x, ta.y, ta.z, 1.0])
	for i in m:
		for k in col:
			var q := i * (col + 1) + k
			idx.append_array([q, q + 1, q + col + 1, q + 1, q + col + 2, q + col + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TANGENT] = tg; a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am

static func pezzo(p: Node3D, m: Mesh, t: Transform3D, solo_ombra := true, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.transform = t
	if solo_ombra: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if mat: mi.material_override = mat
	p.add_child(mi); return mi

static func capsula(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; c.radial_segments = 20; c.rings = 6; return c

## Il corpo del giocatore che si vede solo come ombra: sdraiato di schiena sul fondo, zaino, braccio e lancia alzata.
static func corpo(solo_ombra := true, mat: Material = null) -> Node3D:
	var n := Node3D.new()
	# (origine sul fondo del tubo, -Z = avanti)
	pezzo(n, capsula(0.17, 0.62), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38)), Vector3(0, 0.30, 0.05)), solo_ombra, mat)      # busto
	var testa := SphereMesh.new(); testa.radius = 0.115; testa.height = 0.25
	pezzo(n, testa, Transform3D(Basis(), Vector3(0, 0.66, 0.24)), solo_ombra, mat)
	var z := CylinderMesh.new(); z.top_radius = 0.13; z.bottom_radius = 0.13; z.height = 0.42
	pezzo(n, z, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38)), Vector3(0, 0.27, 0.27)), solo_ombra, mat)       # zaino
	pezzo(n, capsula(0.05, 0.46), Transform3D(Basis(Vector3.BACK, deg_to_rad(-48)), Vector3(0.27, 0.50, 0.02)), solo_ombra, mat)  # braccio destro
	pezzo(n, capsula(0.045, 0.44), Transform3D(Basis(Vector3.BACK, deg_to_rad(62)), Vector3(-0.27, 0.40, 0.05)), solo_ombra, mat) # braccio sinistro
	var c := CylinderMesh.new(); c.top_radius = 0.035; c.bottom_radius = 0.055; c.height = 0.85
	pezzo(n, c, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-62)), Vector3(0.40, 0.72, -0.22)), solo_ombra, mat)   # lancia
	for sg in [-1.0, 1.0]:
		pezzo(n, capsula(0.07, 0.9), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(84)), Vector3(0.11 * sg, 0.14, -0.62)), solo_ombra, mat)
	return n

## Le mani di lei tese in avanti: fanno l'ombra delle dita sulle pareti.
static func mani(dist_su := 0.0) -> Node3D:
	var n := Node3D.new()
	for sg in [-1.0, 1.0]:
		var br := pezzo(n, capsula(0.045, 0.7), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(86)), Vector3(0.36 * sg, 0.05 * sg + dist_su, -0.45)), false)
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for i in 5:
			var a := deg_to_rad(-44 + 22 * i) 
			var dito := pezzo(n, capsula(0.013, 0.25), Transform3D(Basis(Vector3.BACK, a * sg) * Basis(Vector3.RIGHT, deg_to_rad(50)), Vector3((0.36 + 0.13 * sin(a)) * sg, 0.05 * sg + dist_su + 0.13 * cos(a), -0.9)), true)
			dito.name = "dito"
	return n
