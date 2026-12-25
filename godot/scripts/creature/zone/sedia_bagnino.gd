class_name SediaBagnino
extends Node3D
## La sedia alta del bagnino, vuota, che dondola ancora: si è appena alzato. Sta dove stava lui, in fila per il fiume; compare solo quando non si guarda
## (BagninoInFila). La si vede dal molo dell'imbarco, voltandosi. Se ci si avvicina a meno di [member ferma_a] m si ferma, a metà.
## Dondola sulle gambe davanti e su quelle dietro, a turno: nessuna gamba entra mai nel pavimento.

const MODELLI := preload("res://assets/ambiente/sala/oggetti_leggeri.glb")
const COLORE := preload("res://assets/ambiente/sala/sala_oggetti_sedia_bagnino_0.jpg")
const NORMALI := preload("res://assets/ambiente/sala/sala_oggetti_sedia_bagnino_2.jpg")
const RUVIDO := preload("res://assets/ambiente/sala/sala_oggetti_sedia_bagnino_1.jpg")
## Dove poggiano le gambe, davanti e dietro (m dal centro).
const GAMBE := 0.60

## Quanto dondola (gradi) e in quanto va e torna (s).
@export var gradi := 2.6
@export var periodo := 1.9
@export var ferma_a := 8.0

var angolo := 0.0
var _sedia: Node3D
var _t := 0.0
var _forza := 1.0
var _lato := 1.0


func _ready() -> void:
	var tutti := MODELLI.instantiate()
	var origine := tutti.find_child("leggero_sedia_bagnino", true, false) as MeshInstance3D
	_sedia = Node3D.new()
	_sedia.name = "Sedia"
	add_child(_sedia)
	var mi := MeshInstance3D.new()
	mi.name = "Legno"
	mi.mesh = origine.mesh
	tutti.free()
	var m := StandardMaterial3D.new()
	m.albedo_texture = COLORE
	m.normal_enabled = true
	m.normal_texture = NORMALI
	m.roughness_texture = RUVIDO
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mi.material_override = m
	_sedia.add_child(mi)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.96, 2.2, 1.24)
	f.shape = b
	f.position.y = 1.1
	corpo.add_child(f)
	add_child(corpo)


func _process(delta: float) -> void:
	var cam := Vista.camera()
	var vicino := cam != null and cam.global_position.distance_to(global_position) < ferma_a
	_forza = move_toward(_forza, 0.0 if vicino else 1.0, delta / (0.35 if vicino else 4.0))
	_t += delta
	angolo = deg_to_rad(gradi) * _forza * sin(TAU * _t / periodo)
	# (in avanti gira sulle gambe davanti, all'indietro su quelle dietro)
	var perno := Vector3(0, 0, GAMBE * signf(angolo))
	var g := Basis(Vector3.RIGHT, angolo)
	_sedia.transform = Transform3D(g, perno - g * perno)
	if signf(angolo) != _lato and _forza > 0.3:
		_lato = signf(angolo)
		var a := get_node_or_null(^"/root/Audio")
		if a:
			a.call(&"suona", &"impatto_legno", global_position, -14.0, 0.7)
