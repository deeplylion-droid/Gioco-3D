class_name LadroTessera
extends Node3D
## L'agnellino che ti ruba la tessera (deposito dei premi, 8): te la strappa, la stringe al petto e corre via col sonaglio. Lo si vede di spalle, un alone
## rosa alto quanto il tuo ginocchio... e non ti fa niente: gioca. Non sparisce mai sotto gli occhi: gira dietro qualcosa e aspetta.
##   ladro.ruba(strada)      la strappa (0,8 s), poi corre lungo la strada (punti nel mondo) e si ferma in fondo
##   ladro.corri(strada)     il tratto dopo; [signal arrivato] alla fine; [method via] lo toglie appena non lo vedi

signal presa
signal arrivato

## Quanto corre (m/s). Con la tessera al petto oltre i 5 le zampe pattinano.
@export var velocita := 4.6
## Ogni quanti secondi, fermo, scuote il sonaglio per dirti dov'è.
@export var sonaglio_ogni := 8.0
## La velocità a cui è fatta la corsa (Bambino.vel_corsa_anim dell'agnellino).
const VEL_ANIM := 1.9

var bambino: Bambino
var tessera: Node3D
var corre := false
var _strada: Array[Vector3] = []
var _i := 0
var _v := 0.0
var _t := 0.0
var _passo := 0.0
var _andare := false


func _ready() -> void:
	bambino = Presenze.crea(self, &"agnellino", &"fermo")
	bambino.fine_gesto(0.0)
	tessera = _tessera()
	tessera.visible = false
	var sk := bambino.get_node(^"Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var att := BoneAttachment3D.new()
	att.bone_name = "LeftHand"
	sk.add_child(att)
	att.add_child(tessera)
	# (nello spazio dell'osso, tolta la sua scala: sporge oltre lo zoccolo, lungo l'osso)
	var g := (sk.global_basis * sk.get_bone_global_rest(sk.find_bone("LeftHand")).basis).get_scale()
	tessera.transform = Transform3D(Basis.from_scale(Vector3.ONE / g) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.115 / g.y, 0))


## Una tessera come la tua: bianca, la striscia arancione, il buco per il cordino. Niente scritte.
static func _tessera() -> Node3D:
	var r := Node3D.new()
	r.name = "Tessera"
	for d: Array in [[Vector3(0.086, 0.054, 0.0022), Vector3.ZERO, Color(0.86, 0.84, 0.78)], [Vector3(0.086, 0.011, 0.0026), Vector3(0, 0.014, 0), Color(0.95, 0.38, 0.08)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = d[0]
		var m := StandardMaterial3D.new()
		m.albedo_color = d[2]
		m.roughness = 0.35
		b.material = m
		mi.mesh = b
		mi.position = d[1]
		r.add_child(mi)
	return r


func ruba(strada: Array[Vector3]) -> void:
	bambino.gesto(&"ruba", 0.05)
	_suona(&"sonaglio", 0.0)
	await get_tree().create_timer(0.2, false).timeout
	if not is_inside_tree():
		return
	tessera.visible = true
	presa.emit()
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree():
		return
	corri(strada)


func corri(strada: Array[Vector3]) -> void:
	_strada = strada
	_i = 0
	_t = 0.0
	corre = not strada.is_empty()
	if corre:
		bambino.gesto(&"corre_stretto" if tessera.visible else &"corsa", 0.12)


## Se ne va appena non lo si vede.
func via() -> void:
	_andare = true


func _suona(n: StringName, db: float, tono := 1.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", n, global_position + Vector3.UP * 0.5, db, tono)


func _process(delta: float) -> void:
	_t += delta
	if corre:
		var v := _strada[_i] - global_position
		var piano := Vector3(v.x, 0, v.z)
		_v = move_toward(_v, velocita, 9.0 * delta)
		if piano.length() <= _v * delta + 0.05:
			_i += 1
			if _i >= _strada.size():
				corre = false
				_v = 0.0
				bambino.fine_gesto(0.25)
				arrivato.emit()
			return
		var giro := atan2(piano.x, piano.z)
		rotation.y = lerp_angle(rotation.y, giro, 1.0 - exp(-14.0 * delta))
		var passo := piano.normalized() * _v * delta
		global_position += passo + Vector3.UP * v.y * minf(1.0, passo.length() / maxf(piano.length(), 0.01))
		for ap in bambino._player_anim:
			ap.speed_scale = _v / VEL_ANIM
		_passo += _v * delta
		if _passo > 0.75:
			_passo = 0.0
			_suona(&"passo_agnellino", -4.0, randf_range(0.95, 1.1))
	elif _t > sonaglio_ogni:
		_t = 0.0
		_suona(&"sonaglio", -3.0)
	if _andare:
		var cam := Vista.camera()
		if cam == null or not Vista.scatola_inquadrata(cam, AABB(global_position - Vector3(0.5, 0.1, 0.5), Vector3(1.0, 1.4, 1.0)), 4.0) \
				or not Vista.libero(cam.global_position, bambino.punto_testa(), bambino):
			queue_free()
