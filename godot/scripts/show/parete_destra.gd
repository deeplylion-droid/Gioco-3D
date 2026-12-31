class_name ParetePalco
extends Node3D
## La parete lunga di destra: il retropalco che lo show non ha mai smontato. Dal bordo verso il palco: quinte dipinte
## accatastate, la scaletta di servizio che sale al traliccio dei fari, le corde coi contrappesi, altre quinte. Scura: una
## sola lampada blu di guardia (il blu dei retropalchi; il giallo qui vuol dire riparo). Nessuno ci cammina.

const MURO := StrutturaShow.EST
const SPESSO := 0.03
## Dove finiscono in alto le corde.
const TESTA := 8.2

var guardia: OmniLight3D
var _ferro: StandardMaterial3D
var _corda: StandardMaterial3D
var _legno: StandardMaterial3D
var _tela: StandardMaterial3D
var _dipinto: StandardMaterial3D
var _ghisa: StandardMaterial3D
var _sacco: StandardMaterial3D


func _ready() -> void:
	_ferro = _mat(Color(0.10, 0.10, 0.11), 0.5, 0.6)
	_ghisa = _mat(Color(0.24, 0.17, 0.13), 0.75, 0.5)
	_corda = _mat(Color(0.52, 0.44, 0.30), 0.95)
	_sacco = _mat(Color(0.40, 0.35, 0.26), 0.95)
	_legno = _mat(Color(0.52, 0.42, 0.32), 0.9)
	_tela = _mat(Color(0.42, 0.40, 0.38), 0.95)
	_tela.albedo_texture = load("res://assets/show/cartone_retro.jpg")
	_dipinto = _mat(Color(0.50, 0.49, 0.47), 0.92)
	_dipinto.albedo_texture = load("res://assets/show/fondale.jpg")
	_catasta(11.9, 3.2, [
		[_arco(2.0, 3.2), Rect2(0.03, 0.0, 0.25, 0.79), 11.95, false],
		[_quadro(1.7, 2.9), Rect2(0.72, 0.0, 0.22, 0.45), 10.25, true],
		[_onde(3.3, 1.15), Rect2(0.0, 0.66, 0.55, 0.34), 10.85, false]])
	_catasta(-3.4, 3.4, [
		[_quadro(1.8, 3.4), Rect2(0.35, 0.14, 0.27, 0.86), -4.45, false],
		[_arco(1.9, 2.7), Rect2(0.71, 0.10, 0.22, 0.62), -2.75, false],
		[_onde(3.0, 1.0), Rect2(0.45, 0.68, 0.5, 0.32), -3.5, false]])
	_scala(7.0)
	_corde()
	_lampada(8.6)
	# (sta tutta contro il muro, al buio: niente ombre da rifare)
	for m in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mat(c: Color, ruvido: float, metallo := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	m.metallic = metallo
	return m


func _quadro(l: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-l * 0.5, 0), Vector2(l * 0.5, 0), Vector2(l * 0.5, h), Vector2(-l * 0.5, h)])


func _arco(l: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-l * 0.5, 0), Vector2(l * 0.5, 0)])
	for i in 17:
		var a := PI * i / 16.0
		p.append(Vector2(cos(a) * l * 0.5, h - l * 0.5 + sin(a) * l * 0.5))
	return p


func _onde(l: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-l * 0.5, 0), Vector2(l * 0.5, 0)])
	for i in 41:
		var u := 1.0 - i / 40.0
		p.append(Vector2((u - 0.5) * l, h * (0.66 + 0.34 * absf(sin(u * PI * 4.0)))))
	return p


## Una pila di quinte appoggiate: la prima tocca il muro con l'orlo di sopra, le altre stanno faccia contro faccia.
## Ognuna: [sagoma, pezzo del fondale, z del centro, girata (si vede il telaio)].
func _catasta(_z: float, alta: float, quinte: Array) -> void:
	var piede := 0.42
	var ang := asin(piede / alta)
	var b := Basis(Vector3(0, 0, 1), Vector3(sin(ang), cos(ang), 0), Vector3(-cos(ang), sin(ang), 0))
	var fuori := 0.0
	for q: Array in quinte:
		var m := MeshInstance3D.new()
		m.name = "QuintaDipinta"
		m.mesh = _quinta(q[0], q[1], q[3])
		m.transform = Transform3D(b, Vector3(MURO - 0.002 - piede - fuori / cos(ang), 0.0, q[2]))
		add_child(m, true)
		fuori += SPESSO + (0.035 if q[3] else 0.0) + 0.001


func _quinta(p: PackedVector2Array, pezzo: Rect2, girata: bool) -> ArrayMesh:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	var am := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(p)
	for k in range(0, tri.size(), 3):
		var g := [p[tri[k]], p[tri[k + 1]], p[tri[k + 2]]]
		if ((g[1] - g[0]) as Vector2).cross(g[2] - g[0]) > 0.0:
			g.reverse()
		for v: Vector2 in g:
			st.set_normal(Vector3.BACK)
			var u := (v - r.position) / r.size
			st.set_uv(v * 0.6 if girata else pezzo.position + Vector2(u.x, 1.0 - u.y) * pezzo.size)
			st.add_vertex(Vector3(v.x, v.y, SPESSO))
	st.generate_tangents()
	st.set_material(_tela if girata else _dipinto)
	st.commit(am)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in p.size():
		var a := p[i]
		var c := p[(i + 1) % p.size()]
		var n := Vector3((c - a).y, -(c - a).x, 0).normalized()
		for v: Vector3 in [Vector3(a.x, a.y, SPESSO), Vector3(c.x, c.y, 0), Vector3(c.x, c.y, SPESSO), Vector3(a.x, a.y, SPESSO), Vector3(a.x, a.y, 0), Vector3(c.x, c.y, 0)]:
			st.set_normal(n)
			st.add_vertex(v)
	if girata:
		var l := r.size.x
		var h := r.size.y
		for t: Array in [[Vector3(0.08, h, 0.035), Vector2(-l * 0.5 + 0.04, h * 0.5), 0.0], [Vector3(0.08, h, 0.035), Vector2(l * 0.5 - 0.04, h * 0.5), 0.0],
				[Vector3(l - 0.16, 0.08, 0.035), Vector2(0, 0.04), 0.0], [Vector3(l - 0.16, 0.08, 0.035), Vector2(0, h - 0.04), 0.0],
				[Vector3(l - 0.16, 0.08, 0.035), Vector2(0, h * 0.52), 0.0]]:
			var bm := BoxMesh.new()
			bm.size = t[0]
			st.append_from(bm, 0, Transform3D(Basis(), Vector3(t[1].x, t[1].y, SPESSO + 0.0175)))
	st.set_material(_mat(Color(0.34, 0.25, 0.17), 0.9))
	st.commit(am)
	return am


## La scaletta alla marinara: comincia a 2,4 m (ci si arriva solo con un'altra scala) e finisce al traliccio dei fari.
func _scala(z: float) -> void:
	var x := MURO - 0.18
	var montanti := []
	var zanche := []
	for s: float in [-0.2, 0.2]:
		montanti.append(Transform3D(Basis(), Vector3(x, 5.405, z + s)))
		for y: float in [2.7, 4.7, 6.5, 8.1]:
			zanche.append(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.095, y, z + s)))
	_molti(_tondo(0.02, 6.01, _ferro), montanti, "MontantiScala")
	_molti(_tondo(0.014, 0.19, _ferro), zanche, "ZancheScala")
	var lista := []
	for i in 20:
		lista.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 2.55 + i * 0.3, z)))
	_molti(_tondo(0.012, 0.40, _ferro), lista, "PioliScala")


## Le corde di scena: dalla trave in alto, coi contrappesi a quote diverse, fino alla rastrelliera coi pioli.
func _corde() -> void:
	var x := MURO - 0.11
	var zs := [0.0, 0.5, 1.0, 1.5, 2.0, 2.5]
	PezziVasca.box(self, Vector3(0.14, 0.16, 3.1), Vector3(MURO - 0.07, TESTA, 1.25), _ferro, "TraveCorde")
	PezziVasca.box(self, Vector3(0.10, 0.09, 3.0), Vector3(x, 1.15, 1.25), _legno, "Rastrelliera")
	for z: float in [0.25, 2.25]:
		PezziVasca.box(self, Vector3(0.08, 0.06, 0.06), Vector3(MURO - 0.035, 1.15, z), _ferro, "MensolaRastrelliera")
	var pesi := [[2.1, 1.0], [5.4, 0.7], [2.6, 0.6], [6.1, 0.9], [4.9, 0.8], [1.9, 0.5]]
	var pani := []
	var matasse := []
	var corde := []
	var alta := TESTA - 0.04 - 1.15
	for i in zs.size():
		var z: float = zs[i]
		corde.append(Transform3D(Basis(), Vector3(x, 1.15 + alta * 0.5, z)))
		var pane := 0.10
		for k in int(float(pesi[i][1]) / pane):
			pani.append(Transform3D(Basis(Vector3.UP, 0.05 * sin(k * 2.3 + i)), Vector3(x, float(pesi[i][0]) + k * pane, z)))
		matasse.append(Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE) * Basis.from_scale(Vector3(1.9, 1.0, 1.0)), Vector3(x - 0.064, 0.98, z)))
	var g := BoxMesh.new()
	g.size = Vector3(0.16, 0.097, 0.24)
	g.material = _ghisa
	_molti(g, pani, "Contrappesi")
	_molti(_tondo(0.013, alta, _corda), corde, "CordeScena")
	var t := TorusMesh.new()
	t.inner_radius = 0.075
	t.outer_radius = 0.105
	t.rings = 14
	t.ring_segments = 6
	t.material = _corda
	_molti(t, matasse, "Matasse")
	# due sacchi di sabbia a terra, contro il muro
	for q: Array in [[Vector3(MURO - 0.17, 0.118, 0.55), 0.2], [Vector3(MURO - 0.18, 0.118, 1.35), -0.25]]:
		var s := PezziVasca.sfera(self, 0.12, q[0], _sacco, "SaccoSabbia")
		s.basis = Basis(Vector3.UP, q[1]) * Basis.from_scale(Vector3(1.25, 1.0, 2.2))


func _lampada(z: float) -> void:
	var x := MURO - 0.22
	var q := Vector3(x - 0.55, 2.95, z)
	PezziVasca.box(self, Vector3(0.03, 0.16, 0.12), Vector3(x - 0.013, 3.1, z), _ferro, "PiastraGuardia")
	PezziVasca.tra(self, Vector3(x - 0.01, 3.1, z), Vector3(q.x, 3.1, z), 0.014, _ferro, "BraccioGuardia")
	PezziVasca.tra(self, Vector3(q.x, 3.112, z), Vector3(q.x, 2.99, z), 0.03, _ferro, "PortalampadaGuardia")
	PezziVasca.sfera(self, 0.045, q, Graybox.lamp_material(Color(0.35, 0.58, 1.0), 1.4), "LampadaGuardia")
	guardia = OmniLight3D.new()
	guardia.name = "LuceGuardia"
	guardia.position = q + Vector3(-0.08, -0.02, 0)
	guardia.light_color = Color(0.38, 0.60, 1.0)
	guardia.light_energy = 0.9
	guardia.omni_range = 6.5
	guardia.omni_attenuation = 1.0
	guardia.shadow_enabled = false
	guardia.set_meta(&"risveglio_ignora", true)
	guardia.light_volumetric_fog_energy = 0.4
	guardia.distance_fade_enabled = true
	guardia.distance_fade_begin = 34.0
	guardia.distance_fade_length = 6.0
	add_child(guardia)


func _tondo(r: float, alto: float, m: Material) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = alto
	c.radial_segments = 6
	c.rings = 1
	c.material = m
	return c


func _molti(mesh: Mesh, lista: Array, nome: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.set_meta(&"trasformazioni", lista)
	add_child(mi)
