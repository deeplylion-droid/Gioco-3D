class_name BambinoCatena
extends Node3D
## Il cubo che tiene su il sole (rapide, «Il sole appeso a una catena»): attaccato alla catena con tutto il suo peso, ogni tanto gli scivola e
## la ritira. [method rotta]: in piedi, la catena spezzata in mano. L'origine è fra i suoi piedi, guarda verso +Z; la catena sale dritta dal pugno fino a
## [member alto]. Per la tela che si vede solo nel lampo c'è anche la sagoma piatta: assets/models/bambini/zone/sagome_catena.png.

## Dal polso destro al pugno, dove passa la catena (m, avanti): lui la sposta coi suoi due o tre centimetri di dondolio.
const PUGNO := 0.05
const PASSO := 0.052

## A che altezza finisce la catena (m, dalla carrucola).
@export var alto := 6.0

var bambino: Bambino
var e_rotta := false
var _maglie: MultiMeshInstance3D
var _mano0 := INF


func _ready() -> void:
	bambino = Presenze.crea(self, &"cubo", &"tira_catena")
	_maglie = MultiMeshInstance3D.new()
	_maglie.name = "Catena"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _maglia()
	_maglie.multimesh = mm
	add_child(_maglie)
	_stendi(0.35, alto)


## Il ferro ha ceduto: lui è in piedi, la catena gli pende dalla mano. Non cade lui: cade il sole.
func rotta() -> void:
	e_rotta = true
	bambino.gesto(&"catena_rotta", 0.0)
	_stendi(-0.55, 0.03)


static func _maglia() -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = 0.0095
	t.outer_radius = 0.0205
	t.rings = 10
	t.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.11, 0.08)
	m.metallic = 0.75
	m.roughness = 0.55
	t.material = m
	return t


## Le maglie da [param da] a [param a] (m), una di piatto e una di taglio.
func _stendi(da: float, a: float) -> void:
	var n := int((a - da) / (PASSO * 0.5))
	_maglie.multimesh.instance_count = n
	var tutte := []
	for i in n:
		var b := Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
		b = Basis.from_scale(Vector3(1.0, 1.45, 1.0)) * b
		tutte.append(Transform3D(b, Vector3(0, da + i * PASSO * 0.5, 0)))
		_maglie.multimesh.set_instance_transform(i, tutte[i])
	_maglie.set_meta(&"trasformazioni", tutte)      # (per il controllo di posizionamento)


func _process(_delta: float) -> void:
	var m := to_local(Presenze.mano(bambino))
	if e_rotta:
		_maglie.position = m + Vector3(0, -0.05, 0.04)
		return
	if _mano0 == INF:
		_mano0 = m.y
	# (la catena scorre col pugno: quando gli scivola sale)
	_maglie.position = Vector3(m.x, m.y - _mano0, m.z + PUGNO)
