class_name CostumiAppesi
extends Node3D
## Una sbarra di costumi: nastri bagnati e strisce di plastica (un MultiMesh con costumi.gdshader) e tutù a forma di medusa
## (rigidi, dondolano). Si aprono intorno al giocatore e tornano su. Niente collisione.

var da := Vector3.ZERO
var a := Vector3.RIGHT
var nastri := 90
var abiti := 8
var seme := 4
## 0-1: il varco aperto a mano in [member varco].
var scosta := 0.0
var varco := Vector3.ZERO
var segui_giocatore := true
## Intorno al [member varco], per tanti metri di qua e di là, solo nastri: niente tutù (ci si passa in mezzo).
var libero := 0.0
## Quota del soffitto a cui è appesa la sbarra.
var soffitto := 2.925
var _mm: MultiMeshInstance3D
var _mat: ShaderMaterial
var _tutu: Array[Node3D] = []
var _posti: Array[Vector3] = []
var _dove := Vector3(0, -99, 0)
var _prima := Vector3(0, -99, 0)
var _tic := 0.0


func _ready() -> void:
	var dir := (a - da).normalized()
	var lungo := da.distance_to(a)
	var p := PezziShow.new()
	p.tubo(da, a, 0.016, PezziShow.ottone(), 10)
	for u: float in [0.02, 0.5, 0.98]:
		var q := da.lerp(a, u)
		p.tubo(q, Vector3(q.x, soffitto - 0.001, q.z), 0.008, PezziShow.ferro(), 6)
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	for i in nastri / 5:
		var q := da + dir * caso.randf_range(0.05, lungo - 0.05)
		p.tubo(q + Vector3(0, 0.022, 0), q + Vector3(0, -0.05, 0), 0.0025, PezziShow.ferro(), 4)
	p.chiudi(self, "Sbarra")
	# la striscia: tre colonne, diciotto righe, alta 1, larga 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 18:
		for x in 3:
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (x + d.x) / 3.0
				var v := (y + d.y) / 18.0
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(u - 0.5, -v, 0.0))
	st.index()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = st.commit()
	var fitti := 26 if libero > 0.0 else 0
	m.instance_count = nastri + fitti
	for i in nastri + fitti:
		# (davanti al vano, i più fitti e i più larghi: deve sembrare che dietro ci sia il muro)
		var dove := lungo * (i + caso.randf()) / nastri if i < nastri else (varco - da).dot(dir) + lerpf(-libero, libero, (i - nastri + 0.5) / maxf(fitti, 1))
		var q := da + dir * dove + Vector3(0, -0.02, caso.randf_range(-0.09, 0.09))
		var largo := caso.randf_range(0.20, 0.32) if i >= nastri else caso.randf_range(0.035, 0.065) if caso.randf() < 0.72 else caso.randf_range(0.18, 0.34)
		var giro := caso.randf_range(-0.9, 0.9)
		if largo > 0.15:
			# (i larghi pendono piatti, ognuno sul suo piano: cinque file a quattro centimetri)
			giro *= 0.08
			q.z = da.z + ((i * 2) % 5 - 2) * 0.042 + caso.randf_range(-0.004, 0.004)
		var tr := Transform3D(Basis(Vector3.UP, giro), q)
		m.set_instance_transform(i, tr)
		m.set_instance_custom_data(i, Color(caso.randf(), caso.randf_range(1.05, 1.85), caso.randf(), largo))
	_mm = MultiMeshInstance3D.new()
	_mm.name = "Nastri"
	_mm.multimesh = m
	# (niente meta «trasformazioni» per il controllo di posizionamento: la mesh è una striscia di 1 x 1 m che lo shader
	# restringe, allunga e scosta da chi passa; misurata ferma darebbe un muro di casi che non esistono)
	_mm.custom_aabb = AABB(da, Vector3.ZERO).expand(a).grow(0.9).merge(AABB(da - Vector3(0, 1.9, 0), Vector3.ZERO))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scripts/show_quinte/costumi.gdshader")
	_mat.set_shader_parameter(&"lungo", dir)
	_mm.material_override = _mat
	add_child(_mm)
	var scena := preload("res://assets/show_quinte/tutu.glb")
	for i in abiti:
		var n := scena.instantiate() as Node3D
		var q := da + dir * (lungo * (i + 0.5) / abiti)
		if libero > 0.0 and absf((q - varco).dot(dir)) < libero + 0.22:
			n.free()
			continue
		n.name = "Tutu%d" % i
		n.position = q + Vector3(0, 0.02, 0)
		n.rotation.y = PI * 0.5 + caso.randf_range(-0.5, 0.5)
		n.scale = Vector3.ONE * caso.randf_range(0.62, 0.80)
		add_child(n)
		for g in n.find_children("*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).lod_bias = 0.45
			(g as MeshInstance3D).set_surface_override_material(0, _tinta(i + seme, (g as MeshInstance3D).mesh.surface_get_material(0)))
		_tutu.append(n)
		_posti.append(n.position)


func _process(delta: float) -> void:
	var p := GameState.player
	var qui := Vector3(0, -99, 0)
	if segui_giocatore and p and is_instance_valid(p):
		qui = p.global_position
	_dove = qui if _dove.y < -50.0 or qui.y < -50.0 else _dove.lerp(qui, 1.0 - exp(-delta * 14.0))
	_prima = _dove if _prima.y < -50.0 or qui.y < -50.0 else _prima.lerp(_dove, 1.0 - exp(-delta * 2.2))
	_mat.set_shader_parameter(&"chi", _dove)
	_mat.set_shader_parameter(&"prima", _prima)
	_mat.set_shader_parameter(&"pende", deg_to_rad(Nave.gradi) * 1.3)
	_mat.set_shader_parameter(&"scosta", scosta)
	_mat.set_shader_parameter(&"varco", to_global(varco))
	var dir := (a - da).normalized()
	var perp := Vector3(-dir.z, 0, dir.x)
	for i in _tutu.size():
		var n := _tutu[i]
		var q := to_global(_posti[i])
		var d := Vector2(q.x - _dove.x, q.z - _dove.z)
		var spinta := clampf(1.0 - d.length() / 0.95, 0.0, 1.0) if absf(q.y - 1.3 - _dove.y) < 2.5 else 0.0
		var verso := d.normalized() * spinta * 0.62
		var dv := (_posti[i] - varco).dot(dir)
		n.position = n.position.lerp(_posti[i] + dir * signf(dv + 0.001) * scosta * 0.62 * smoothstep(0.75, 0.0, absf(dv)), 1.0 - exp(-delta * 4.0))
		var b := Basis(Vector3(verso.y, 0, -verso.x).normalized(), -verso.length()) if verso.length() > 0.01 else Basis.IDENTITY
		var oscilla := Basis(perp, -deg_to_rad(Nave.gradi) * 1.3 - 0.02 * sin(Time.get_ticks_msec() * 0.0011 + i))
		var voluta := (b * oscilla).orthonormalized().get_rotation_quaternion() * Basis(Vector3.UP, _giro(i)).get_rotation_quaternion()
		var s := n.scale
		n.quaternion = n.quaternion.slerp(voluta, 1.0 - exp(-delta * 6.0))
		n.scale = s


func _giro(i: int) -> float:
	return PI * 0.5 + 0.45 * sin(i * 2.3 + seme)


static var _tinte := {}


## Quattro tinte di tutù, tutte fradice e stinte (il rosa pieno è solo di lei).
static func _tinta(i: int, base: Material) -> Material:
	var k := (i * 7 + i / 3) % 4
	if not _tinte.has(k):
		var m := base.duplicate() as BaseMaterial3D
		m.albedo_color = [Color(0.46, 0.33, 0.34), Color(0.33, 0.16, 0.19), Color(0.50, 0.47, 0.40), Color(0.27, 0.29, 0.34)][k]
		_tinte[k] = m
	return _tinte[k]
