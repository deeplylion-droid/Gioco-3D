class_name GrataShow
extends Node3D
## La grata a ghigliottina fra la vasca e il bacino della cassa B, e il disco a strisce che la muove (stessa logica e
## stesso gong della paratia del fiume). Le sbarre si gonfiano a ogni colpo di lei; dopo ventiquattro restano piegate.

signal disco_colpito

const LARGA := 2.6
const ALTA := 4.2          ## da −3,0 a +1,2
const CORSA := 4.3
const SBARRE := 11

var aperta := false
var piegata := false
var posizione_disco := Vector3.ZERO

var corpo: AnimatableBody3D
var _y := 0.0
var _sbarre: Array[MeshInstance3D] = []
var _gonfia := 0.0
var _presa := 0.0
var _pausa := 0.0
var _disco: Node3D
var _scatto := 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.34, 0.33, 0.33)
	_mat.metallic = 0.75
	_mat.roughness = 0.5
	corpo = AnimatableBody3D.new()
	corpo.name = "Grata"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.sync_to_physics = false
	add_child(corpo)
	# il piano della grata è YZ (sta nel muro ovest): origine in basso al centro
	Graybox.box_shape(corpo, Vector3(0.12, ALTA, LARGA), Vector3(0, ALTA * 0.5, 0))
	for i in SBARRE:
		var z := -LARGA * 0.5 + 0.08 + i * (LARGA - 0.16) / (SBARRE - 1)
		_sbarre.append(PezziVasca.cylinder(corpo, 0.028, ALTA, Vector3(0, ALTA * 0.5, z), _mat, "Sbarra%d" % i))
	for y in [0.06, 1.45, 2.85, ALTA - 0.06]:
		PezziVasca.box(corpo, Vector3(0.09, 0.09, LARGA), Vector3(0, y, 0), _mat, "Traversa")
	# le guide nel muro, fisse
	for s: float in [-1.0, 1.0]:
		PezziVasca.box(self, Vector3(0.2, ALTA + 1.3, 0.10), Vector3(0, (ALTA + 1.3) * 0.5, s * (LARGA * 0.5 + 0.05)), _mat, "Guida")
	_fai_disco()


func _fai_disco() -> void:
	_disco = Node3D.new()
	_disco.name = "Disco"
	add_child(_disco)
	_disco.position = posizione_disco
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.85, 0.7, 0.1)
	pm.metallic = 0.4
	pm.roughness = 0.5
	# il palo sulla banchina, dietro il disco (che guarda l'isola: verso +X)
	var piede := -posizione_disco.y - position.y
	PezziVasca.cylinder(_disco, 0.045, 0.45 - piede, Vector3(-0.066, (0.45 + piede) * 0.5, 0), pm, "Palo")
	var d := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.42
	dm.bottom_radius = 0.42
	dm.height = 0.04
	d.mesh = dm
	var f := "res://assets/fiume_lento/disco_strisce.gdshader"
	var sm := ShaderMaterial.new()
	sm.shader = load(f)
	d.material_override = sm
	d.rotation_degrees = Vector3(0, 0, -90)
	_disco.add_child(d)
	var h := WaterHitbox.new()
	h.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	h.name = "Bersaglio"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.48
	cs.shape = sf
	h.add_child(cs)
	_disco.add_child(h)
	h.water_hit.connect(_colpo)


func _colpo(litri: float, _p: Vector3, _d: Vector3) -> void:
	if _pausa > 0.0 or piegata:
		return
	_presa += litri
	if _presa >= 0.5:
		_presa = 0.0
		_pausa = 1.0
		_scatto = 1.0
		Audio.suona(&"disco_lamiera_colpo", _disco.global_position)
		disco_colpito.emit()


func muovi(su: bool, subito := false) -> void:
	aperta = su
	if subito:
		_y = CORSA if su else 0.0
		corpo.position.y = _y


## Un colpo di lei contro le sbarre, dal bacino.
func botta() -> void:
	_gonfia = minf(_gonfia + 0.05, 0.6)
	_scatto = 0.4
	corpo.position.x = 0.05


func piega() -> void:
	piegata = true


func dritta() -> void:
	piegata = false
	_gonfia = 0.0


func _physics_process(delta: float) -> void:
	_pausa = maxf(_pausa - delta, 0.0)
	_presa = maxf(_presa - delta * 0.5, 0.0)
	_scatto = move_toward(_scatto, 0.0, delta * 1.5)
	_disco.rotation.x = sin(_scatto * 24.0) * _scatto * 0.25
	var meta := CORSA if aperta else 0.0
	_y = move_toward(_y, meta, delta * (CORSA / (1.4 if aperta else 0.7)))
	corpo.position = Vector3(move_toward(corpo.position.x, 0.0, delta * 0.4), _y, 0)
	for i in _sbarre.size():
		var k := 1.0 - absf(i - (SBARRE - 1) * 0.5) / (SBARRE * 0.5)
		var s := _sbarre[i]
		s.rotation.x = lerpf(s.rotation.x, _gonfia * 0.35 * signf(i - (SBARRE - 1) * 0.5) * k, 0.2)
		s.position.x = _gonfia * 0.35 * k
