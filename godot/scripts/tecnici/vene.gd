class_name Vene
extends Node3D
## Le vene: ti accompagna (build di stupore, tecnici 5). Lungo il raccordo i tubi passano dentro manicotti di vetro coi
## collari d'ottone; dopo il risveglio, nel vetro, il rosa sale con te: ti fermi, si ferma; corri, corre. Sempre di
## fianco, mai avanti: ti insegue con quattro decimi di ritardo. In cima, alla porta di servizio, se ne va.
## Lo crea RaccordoARichiesta sotto il raccordo (coordinate di Tecnici). I manicotti stanno sui tubi che ci sono già
## (tools/blender/ambienti2_raccordo.py): il piccolo di R1, il grosso che sale nel vano, quello di F2.
## Per toglierle: Tecnici.vene_nel_raccordo = false.

## La luce si è accesa la prima volta accanto al giocatore, e se n'è andata (per la tanica e l'audio).
signal si_accende
signal se_ne_va

const LUNGHI := 0.45
const RITARDO := 0.4
const INDIETRO := 1.8
## Quanta strada fa il giocatore prima che cominci (dodici passi).
const DOPO := 3.2
## La strada del giocatore: dalla porta del ponte alla porta di servizio di C2.
const STRADA := [Vector3(46.6, 0, 1.4), Vector3(51.6, 0, 1.4), Vector3(51.6, 0, 0.4), Vector3(51.6, 3.625, -4.6),
		Vector3(51.6, 3.625, -7.8), Vector3(50.3, 3.625, -7.8), Vector3(45.6, 7.25, -7.8), Vector3(44.5, 7.25, -7.8), Vector3(44.5, 7.25, -5.1)]
## [centro, asse, raggio del vetro]: cinque sul tubo piccolo di R1, tre sul grosso che sale, cinque lungo il vano, tre su F2.
const POSTI := [
	[Vector3(47.0, 2.3, 0.58), Vector3.RIGHT, 0.074], [Vector3(47.95, 2.3, 0.58), Vector3.RIGHT, 0.074], [Vector3(48.75, 2.3, 0.58), Vector3.RIGHT, 0.074],
	[Vector3(49.05, 2.3, 0.58), Vector3.ZERO, 0.0], [Vector3(49.95, 2.3, 0.58), Vector3.RIGHT, 0.074],
	[Vector3(52.25, 3.45, 2.1), Vector3.UP, 0.176], [Vector3(52.25, 4.75, 2.1), Vector3.UP, 0.176], [Vector3(52.25, 5.65, 2.1), Vector3.UP, 0.176],
	[Vector3(52.25, 6.6, 0.9), Vector3.FORWARD, 0.176], [Vector3(52.25, 6.6, -0.7), Vector3.FORWARD, 0.176], [Vector3(52.25, 6.6, -2.7), Vector3.FORWARD, 0.176],
	[Vector3(52.25, 6.6, -4.4), Vector3.FORWARD, 0.176], [Vector3(52.25, 6.6, -7.55), Vector3.FORWARD, 0.176],
]
## Il tubo di F2 sale parallelo ai gradini: da qui a qui.
const F2_DA := Vector3(50.05, 6.37, -6.65)
const F2_A := Vector3(46.15, 9.17, -6.65)

var testa := -100.0
var forza := 0.0
var finita := false
var attiva := false
var _mat: ShaderMaterial
var _luce: OmniLight3D
var _posti: Array = []            # [centro, s]
var _lung: PackedFloat32Array = []
var _storia: Array[Vector2] = []  # (tempo, dove era il giocatore lungo la strada)
var _t := 0.0


func _ready() -> void:
	var tot := 0.0
	_lung.append(0.0)
	for i in range(1, STRADA.size()):
		tot += (STRADA[i] as Vector3).distance_to(STRADA[i - 1])
		_lung.append(tot)
	_costruisci()
	_luce = OmniLight3D.new()
	_luce.name = "LuceVena"
	_luce.light_color = Color(1.0, 0.34, 0.66)
	_luce.omni_range = 3.6
	_luce.light_energy = 0.0
	_luce.light_volumetric_fog_energy = 0.8
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)


func lunghezza() -> float:
	return _lung[-1]


## Quanta strada ha fatto chi sta in [param p] (locale di Tecnici), e quanto ne è lontano.
func lungo_la_strada(p: Vector3) -> Vector2:
	var meglio := Vector2(0.0, INF)
	for i in range(1, STRADA.size()):
		var a: Vector3 = STRADA[i - 1]
		var b: Vector3 = STRADA[i]
		var q := Geometry3D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < meglio.y:
			meglio = Vector2(_lung[i - 1] + a.distance_to(q), d)
	return meglio


func _costruisci() -> void:
	var posti: Array = POSTI.filter(func(q): return float(q[2]) > 0.0)
	var asse := (F2_A - F2_DA).normalized()
	for k in [0.16, 0.47, 0.88]:
		posti.append([F2_DA.lerp(F2_A, k), asse, 0.094])
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/tecnici/vene.gdshader")
	var vetro := CylinderMesh.new()
	vetro.top_radius = 1.0
	vetro.bottom_radius = 1.0
	vetro.height = 1.0
	vetro.radial_segments = 20
	vetro.rings = 6
	vetro.cap_top = false
	vetro.cap_bottom = false
	var ottone := StandardMaterial3D.new()
	ottone.resource_name = "ottone_vene"
	ottone.albedo_color = Color(0.50, 0.34, 0.13)
	ottone.metallic = 0.9
	ottone.roughness = 0.42
	var collare := CylinderMesh.new()
	collare.top_radius = 1.0
	collare.bottom_radius = 1.0
	collare.height = 1.0
	collare.radial_segments = 20
	collare.rings = 1
	var mv := MultiMesh.new()
	mv.transform_format = MultiMesh.TRANSFORM_3D
	mv.use_custom_data = true
	mv.mesh = vetro
	mv.instance_count = posti.size()
	var mc := MultiMesh.new()
	mc.transform_format = MultiMesh.TRANSFORM_3D
	mc.mesh = collare
	mc.instance_count = posti.size() * 2
	var tv: Array[Transform3D] = []
	var tc: Array[Transform3D] = []
	for i in posti.size():
		var c: Vector3 = posti[i][0]
		var y: Vector3 = posti[i][1]
		var r: float = posti[i][2]
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		var b := Basis(x, y, x.cross(y))
		var xf := Transform3D(b * Basis.from_scale(Vector3(r, LUNGHI, r)), c)
		mv.set_instance_transform(i, xf)
		tv.append(xf)
		var s0 := lungo_la_strada(c - y * 0.2).x
		var s1 := lungo_la_strada(c + y * 0.2).x
		# (dove la strada non corre col tubo, sulla salita del vano, il verso è quello del tubo)
		var verso := signf(s1 - s0) if absf(s1 - s0) > 0.02 else 1.0
		var s := lungo_la_strada(c).x
		if y == Vector3.UP:
			s = lerpf(5.2, 7.4, clampf((c.y - 3.4) / 2.3, 0.0, 1.0))
		mv.set_instance_custom_data(i, Color(s, LUNGHI * 0.5 * verso, 0, 0))
		_posti.append([c, s])
		for k in 2:
			var e := Transform3D(b * Basis.from_scale(Vector3(r + 0.012, 0.035, r + 0.012)), c + y * LUNGHI * 0.5 * (1.0 if k else -1.0))
			mc.set_instance_transform(i * 2 + k, e)
			tc.append(e)
	for q in [["Vetri", mv, _mat, tv], ["Collari", mc, ottone, tc]]:
		var mi := MultiMeshInstance3D.new()
		mi.name = q[0]
		mi.multimesh = q[1]
		mi.material_override = q[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"trasformazioni", q[3])
		add_child(mi)


func _process(delta: float) -> void:
	if finita and forza <= 0.0:
		return
	_t += delta
	var p := GameState.player as Node3D
	var q := Vector2(0.0, INF)
	if p and is_instance_valid(p) and GameState.luci == GameState.Luci.BLACKOUT:
		q = lungo_la_strada((get_parent() as Node3D).to_local(p.global_position))
	var qui := q.y < 1.6
	if qui:
		_storia.append(Vector2(_t, q.x))
		while _storia.size() > 2 and _storia[1].x <= _t - RITARDO:
			_storia.pop_front()
	if not attiva and not finita and qui and q.x > DOPO and q.x < lunghezza() - 2.0:
		attiva = true
		testa = q.x - 1.2
		si_accende.emit()
	if attiva:
		if qui and not _storia.is_empty():
			# dov'era lui quattro decimi fa; mai più avanti di lui
			testa = lerpf(testa, minf(_storia[0].y, q.x), 1.0 - exp(-9.0 * delta))
			# (di corsa quattro decimi sarebbero più di due metri: non resta mai così indietro)
			testa = clampf(testa, q.x - INDIETRO, q.x)
		if q.x > lunghezza() - 1.4 or not qui:
			attiva = false
			finita = true
			se_ne_va.emit()
	forza = move_toward(forza, 1.0 if attiva else 0.0, delta * (0.9 if attiva else 1.4))
	_mat.set_shader_parameter("testa", testa)
	_mat.set_shader_parameter("forza", forza)
	# una luce sola, sul manicotto più vicino alla testa
	var meglio := 0
	for i in _posti.size():
		if absf(float(_posti[i][1]) - testa) < absf(float(_posti[meglio][1]) - testa):
			meglio = i
	var vicino := clampf(1.0 - absf(float(_posti[meglio][1]) - testa) / 1.4, 0.0, 1.0)
	_luce.position = (_posti[meglio][0] as Vector3) + _verso_la_strada(_posti[meglio][0]) * 0.32
	_luce.light_energy = 1.7 * forza * vicino
	_luce.visible = _luce.light_energy > 0.01


## Dal tubo verso chi cammina (la luce sta fuori dal muro).
func _verso_la_strada(c: Vector3) -> Vector3:
	var s := lungo_la_strada(c).x
	for i in range(1, _lung.size()):
		if s <= _lung[i]:
			var q: Vector3 = (STRADA[i - 1] as Vector3).lerp(STRADA[i], (s - _lung[i - 1]) / maxf(_lung[i] - _lung[i - 1], 0.01))
			return (q + Vector3.UP * 1.4 - c).normalized()
	return Vector3.UP
