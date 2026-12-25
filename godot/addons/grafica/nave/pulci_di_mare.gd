class_name PulciDiMare
extends MultiMeshInstance3D
## Le pulci di mare di una stanza bagnata. Scappano dai piedi del giocatore; quando la luce di lei parte verso di te
## corrono tutte verso l'acqua da cui viene, sempre: dove ci sono non mentono mai. Solo da vedere, niente fisica.
##
##   var p := PulciDiMare.crea(Vector3(30, 0, 60), Vector2(3, 8))      il centro (sul pavimento) e la zona in pianta (m)
##   p.position = ...; add_child(p)                                    la zona deve essere pavimento piano e libero

const QUANTE := 60
const PASSO := 1.0 / 20.0
const VISTA := 16.0

## L'opzione per chi non le sopporta.
static var accese := true
static var _corpo: ArrayMesh

var zona := Vector2(3, 3)

var _p := PackedVector2Array()
var _d := PackedVector2Array()
var _v := PackedFloat32Array()
var _z := PackedFloat32Array()
var _s := PackedFloat32Array()
var _t := 0.0
var _caso := RandomNumberGenerator.new()


static func crea(centro: Vector3, misure: Vector2) -> PulciDiMare:
	var p := PulciDiMare.new()
	p.position = centro
	p.zona = misure
	return p


func _ready() -> void:
	_caso.seed = hash(global_position.snappedf(0.1))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh()
	mm.instance_count = QUANTE
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/grafica/nave/pulci.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3(-zona.x * 0.5, -0.05, -zona.y * 0.5), Vector3(zona.x, 0.2, zona.y))
	for i in QUANTE:
		# a gruppetti, come stanno davvero
		var g := Vector2(_caso.randf_range(-0.42, 0.42) * zona.x, _caso.randf_range(-0.42, 0.42) * zona.y) if i % 7 == 0 else _p[i - i % 7]
		_p.append(_dentro(g + (Vector2.from_angle(_caso.randf() * TAU) * _caso.randf() * 0.35 if i % 7 else Vector2.ZERO)))
		_d.append(Vector2.from_angle(_caso.randf() * TAU))
		_v.append(0.0)
		_z.append(_caso.randf())
		_s.append(_caso.randf_range(1.2, 2.2))   # (da un centimetro e mezzo a due e mezzo: dall'alto si vedono)
		_scrivi(i)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	visible = accese and Preferenze.parte(&"pulci") > 0.0 and cam != null and cam.global_position.distance_to(global_position) < VISTA + zona.length() * 0.5
	if not visible:
		return
	# (col preset basso la metà)
	multimesh.visible_instance_count = QUANTE / 2 if int(Grafica.valore("particelle")) == 0 else QUANTE
	_t += delta * Nave.ritmo
	if _t < PASSO:
		return
	var dt := minf(_t, 0.1)
	_t = 0.0
	var gt := global_transform.affine_inverse()
	var g3 := Vector3.INF
	if GameState.player and is_instance_valid(GameState.player):
		g3 = gt * GameState.player.global_position
	var piedi := Vector2(g3.x, g3.z) if absf(g3.y) < 0.5 else Vector2.INF
	var tira: float = Nave.richiamo_quanto
	var r3: Vector3 = gt * Nave.richiamo
	for i in QUANTE:
		var voglia := Vector2.ZERO
		var corsa := 0.0
		if tira > 0.02:
			voglia = (Vector2(r3.x, r3.z) - _p[i]).normalized()
			corsa = 0.9
		if piedi != Vector2.INF:
			var via := _p[i] - piedi
			var quanto := via.length()
			if quanto < 1.1:
				voglia += via / maxf(quanto, 0.05) * 1.6
				corsa = maxf(corsa, lerpf(1.3, 0.4, quanto / 1.1))
		if corsa == 0.0:
			# da sole: ferme quasi sempre, ogni tanto uno scatto di una spanna
			if _v[i] < 0.02 and _caso.randf() < dt * 0.25:
				_d[i] = _d[i].rotated(_caso.randf_range(-1.5, 1.5))
				_v[i] = _caso.randf_range(0.15, 0.4)
			_v[i] = move_toward(_v[i], 0.0, dt * 0.7)
		else:
			_v[i] = move_toward(_v[i], corsa * _s[i], dt * 6.0)
			_d[i] = _d[i].slerp(voglia.normalized().rotated(sin(_z[i] * 40.0 + i) * 0.5), minf(dt * 12.0, 1.0)).normalized()
		if _v[i] > 0.0:
			var q := _p[i] + _d[i] * _v[i] * dt
			var dentro := _dentro(q)
			if dentro != q and corsa == 0.0:
				_d[i] = -_d[i]
			_p[i] = dentro
			_z[i] = fposmod(_z[i] + _v[i] * dt * 0.5, 1.0)
			_scrivi(i)


func _dentro(q: Vector2) -> Vector2:
	return q.clamp(zona * -0.5, zona * 0.5)


func _scrivi(i: int) -> void:
	var b := Basis(Vector3.UP, atan2(_d[i].x, _d[i].y)).scaled(Vector3.ONE * _s[i])
	multimesh.set_instance_transform(i, Transform3D(b, Vector3(_p[i].x, 0.002, _p[i].y)))
	multimesh.set_instance_custom_data(i, Color(clampf(_v[i] * 2.0, 0.0, 1.0), _s[i], _z[i], 0.0))


## Un corpo a guscio lungo un centimetro con sei zampe e due antenne: 60 triangoli.
static func _mesh() -> ArrayMesh:
	if _corpo:
		return _corpo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anelli := [[-0.006, 0.0006], [-0.0035, 0.0022], [0.0005, 0.0028], [0.004, 0.002], [0.006, 0.0006]]
	for a in anelli.size():
		for l in 5:
			var ang := PI * l / 4.0
			var n := Vector3(cos(ang), sin(ang), 0.0)
			st.set_normal(n)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(n.x * anelli[a][1], n.y * anelli[a][1] * 1.3 + 0.001, anelli[a][0]))
	for a in anelli.size() - 1:
		for l in 4:
			var k := a * 5 + l
			for v in [k, k + 5, k + 1, k + 1, k + 5, k + 6]:
				st.add_index(v)
	var base := anelli.size() * 5
	for z in 8:
		var lato := -1.0 if z % 2 else 1.0
		var antenna := z >= 6
		var lungo := 0.0055 if antenna else (z / 2 - 1) * 0.0028
		var radice := Vector3(lato * 0.0015, 0.0022, lungo)
		var punta := Vector3(lato * 0.0025, 0.004, 0.0115) if antenna else Vector3(lato * 0.0055, 0.0, lungo + 0.0012 * (z / 2 - 1))
		for v in [[radice - Vector3(0, 0, 0.0004), 0.0], [radice + Vector3(0, 0, 0.0004), 0.0], [punta, 0.0 if antenna else 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv2(Vector2(v[1], z * 0.37))
			st.add_vertex(v[0])
		for v in [0, 1, 2, 0, 2, 1]:
			st.add_index(base + z * 3 + v)
	_corpo = st.commit()
	return _corpo
