class_name BambinoCoro
extends Bambino
## Uno dei quattro del coro (visione «bambini e squalo», intervento 5): il corpo in muta del cubo e una testa fatta con le cose del
## parco, come nel foglio che il cubo ti porge. Rosso il secchiello rovesciato, verde il coccodrillo sgonfio, viola la maschera
## da sub e l'ombrello coi nastri (vestita da lei), blu la testa del delfino. Stanno sulla balconata della torre e nel girotondo.
## Al buio sono sagome: nessuna firma. Aperti hanno sotto la stessa cosa del cubo, che solleva la testa finta come un coperchio.
## I due modelli si montano da soli quando il nodo entra nell'albero (tools/blender/bambini_coro.py).

enum Chi { ROSSO, VERDE, VIOLA, BLU }

const NOMI: Array[String] = ["rosso", "verde", "viola", "blu"]
const DIR := "res://assets/models/bambini/coro/"
const CORPO := "res://assets/models/bambini/coro/corpo.glb"
const APERTO := "res://assets/models/bambini/bambino_cubo_rivelato.glb"
const CUBO := "res://assets/models/bambini/bambino_cubo_calmo.glb"
## Aperto: di quanto la testa finta sta più su e più indietro (m), quanto si ribalta (gradi) e quanto è più larga.
const COPERCHIO := Vector3(0.0, 0.19, -0.07)
const COPERCHIO_GRADI := -24.0
const COPERCHIO_SCALA := 1.10
## Per mano ("per_mano"): quanto distano i centri di due vicini perché le mani si tengano (m, a scala 1).
const PASSO_PER_MANO := 0.66

@export var chi := Chi.ROSSO


## I file che si carica da solo entrando nell'albero: chi lo mette in scena mentre si gioca li chiede prima al thread.
static func file_suoi() -> Array:
	var out: Array = [CORPO, APERTO, CUBO]
	for n in NOMI:
		out.append(DIR + "testa_%s.glb" % n)
	return out


func _enter_tree() -> void:
	if get_node_or_null(^"Calmo"):
		return
	var calmo := (load(CORPO) as PackedScene).instantiate() as Node3D
	calmo.name = "Calmo"
	var pelle := _pelle_del_cubo()
	for mi: MeshInstance3D in calmo.find_children("*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, pelle)
	var aperto := (load(APERTO) as PackedScene).instantiate() as Node3D
	aperto.name = "Rivelato"
	aperto.visible = false
	var testa := load(DIR + "testa_%s.glb" % NOMI[chi]) as PackedScene
	_testa(calmo, testa, Transform3D.IDENTITY)
	_testa(aperto, testa, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(COPERCHIO_GRADI)).scaled(Vector3.ONE * COPERCHIO_SCALA), COPERCHIO))
	add_child(calmo)
	add_child(aperto)
	# (prima della firma, che copia i loro materiali)
	move_child(calmo, 0)
	move_child(aperto, 1)


## Il materiale della muta: quello del cubo (una copia sola delle texture).
static func _pelle_del_cubo() -> Material:
	var ps := (load(CUBO) as PackedScene).instantiate()
	var m: Material = null
	for mi: MeshInstance3D in ps.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("cubo"):
			m = mi.mesh.surface_get_material(0)
	ps.free()
	return m


## La testa finta attaccata all'osso della testa: nel suo GLB l'origine è la base dell'osso e gli assi sono quelli del bambino.
static func _testa(modello: Node3D, scena: PackedScene, dove: Transform3D) -> void:
	var sk := modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rel := Transform3D.IDENTITY
	var n: Node3D = sk
	while n and n != modello:
		rel = n.transform * rel
		n = n.get_parent() as Node3D
	var att := BoneAttachment3D.new()
	att.name = "AttaccoTesta"
	att.bone_name = "Head"
	sk.add_child(att)
	var t := scena.instantiate() as Node3D
	t.name = "TestaFinta"
	att.add_child(t)
	var osso := rel.basis * sk.get_bone_global_rest(sk.find_bone("Head")).basis
	t.transform = Transform3D(osso.inverse(), Vector3.ZERO) * dove
