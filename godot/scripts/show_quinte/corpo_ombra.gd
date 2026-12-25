class_name CorpoOmbraShow
extends Node3D
## L'ombra del giocatore sul telo: è il corpo-ombra di mani ([CorpoOmbra]), con in più la lancia, il braccio sinistro che si
## tende verso la mano di lei e le gambe che scalciano quando lei lo solleva. Finché si vede questa, quella di sempre
## ([member Corpo.ombra]) è spenta: sul telo l'ombra è una sola.

## 0-1: la mano sinistra tesa verso quella di lei (nella sfilata).
var tende := 0.0
## Quanto è sollevato da terra (m): la presa.
var solleva := 0.0
## Dove l'ombra si stacca da te (m, nel mondo): quando lei te la porta via.
var via := Vector3.ZERO
var _teso := 0.0
var _corpo: CorpoOmbra
var _lancia: Node3D
var _sua: CorpoOmbra
var _mano := -1


func _ready() -> void:
	_corpo = CorpoOmbra.new()
	_corpo.name = "Corpo"
	add_child(_corpo)
	# (la posa la chiede segui(): così il braccio si aggiunge dopo, sempre nello stesso fotogramma)
	_corpo.set_process(false)
	_mano = _corpo._skel.find_bone("mano_S")
	_lancia = Node3D.new()
	_lancia.name = "Lancia"
	add_child(_lancia)
	var p := PezziShow.new()
	p.tubo(Vector3(0, 0, 0.16), Vector3(0, 0, -0.80), 0.026, PezziShow.ferro(), 10)
	p.tubo(Vector3(0, 0, -0.80), Vector3(0, 0, -0.90), 0.040, PezziShow.ferro(), 10)
	p.box(Vector3(0.07, 0.16, 0.10), Vector3(0, -0.06, -0.10), PezziShow.ferro(), &"")
	p.chiudi(_lancia, "LanciaOmbra", false)
	for n in _lancia.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	visibility_changed.connect(_una_sola)


func _exit_tree() -> void:
	if _sua and is_instance_valid(_sua):
		_sua.visible = true
	_sua = null


## L'ombra di sempre si spegne quando c'è questa, e torna quando questa se ne va.
func _una_sola() -> void:
	if _sua and is_instance_valid(_sua):
		_sua.visible = not is_visible_in_tree()


## Segue il giocatore: il passo e la posa sono quelli di mani, la lancia va col suo sguardo.
func segui(p: Player, delta: float) -> void:
	if _sua == null or not is_instance_valid(_sua):
		var c := Corpo.di(p)
		_sua = c.ombra if c else null
		_una_sola()
	_corpo.segue = p
	_corpo._process(delta)
	_corpo.global_position += Vector3.UP * solleva + via
	global_position = _corpo.global_position
	_teso = move_toward(_teso, tende, delta * 1.6)
	var t := smoothstep(0.0, 1.0, _teso)
	if t > 0.0:
		_corpo._ruota("braccio_S", Vector3(lerpf(8.0, 4.0, t), 0.0, lerpf(20.0, -26.0, t)))
		_corpo._ruota("avambraccio_S", Vector3(lerpf(14.0, 4.0, t), 0.0, lerpf(6.0, 0.0, t)))
	if solleva > 0.05:
		var s := sin(Time.get_ticks_msec() * 0.011)
		_corpo._ruota("coscia_S", Vector3(12.0 + 20.0 * s, 0.0, 0.0))
		_corpo._ruota("coscia_D", Vector3(12.0 - 20.0 * s, 0.0, 0.0))
	var giro := Basis(Vector3.UP, p.yaw_corpo)
	_lancia.global_transform = Transform3D(giro * Basis(Vector3.RIGHT, p.pitch * 0.8), _corpo.global_position + giro * Vector3(0.24, 1.12, -0.38))


## Dove sta la mano sinistra (nel mondo).
func mano_sinistra() -> Vector3:
	return _corpo._skel.global_transform * _corpo._skel.get_bone_global_pose(_mano).origin
