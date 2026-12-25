class_name Interactable
extends Area3D
## Qualcosa che il giocatore usa guardandolo e premendo E.
## Serve una CollisionShape3D figlia. Sta sul livello fisico "interazione": il raggio
## dell'Interactor del giocatore lo trova e a schermo compare "[E] <prompt>".

signal interacted(by: Node)

## Testo a schermo, per esempio "Raccogli" o "Apri".
@export var prompt := "Usa"
@export var enabled := true
## Il gesto con cui la mano lo usa (GestiMani.TIPI); vuoto = quello del suo tipo; "nessuno" = subito, senza mano.
@export var gesto: StringName = &""
## La cosa vera che la mano tocca, se non è figlia di questo nodo (la striscia di carta, la maniglia, il volantino).
var mano_su: Node3D
## Se vero, dopo il primo uso si disattiva.
@export var one_shot := false


func _init() -> void:
	collision_layer = Layers.INTERACTION
	collision_mask = 0
	monitoring = false


func can_interact(_by: Node) -> bool:
	return enabled


## Il centro della sua forma e la sua mezza misura (m), nel mondo: l'origine del nodo a volte sta altrove (un cassetto ce
## l'ha in fondo).
func centro() -> Vector3:
	_misura()
	return global_transform * _centro if _mezza >= 0.0 else global_position


func mezza_misura() -> float:
	_misura()
	return maxf(_mezza, 0.05)


var _centro := Vector3.ZERO
var _mezza := -1.0


func _misura() -> void:
	if _mezza >= 0.0:
		return
	for c in get_children(true):
		var cs := c as CollisionShape3D
		if cs and cs.shape and not cs.disabled:
			var a := cs.shape.get_debug_mesh().get_aabb()
			_centro = cs.transform * a.get_center()
			_mezza = a.size.length() * 0.5
			return


func get_prompt(_by: Node) -> String:
	return prompt


func interact(by: Node) -> void:
	if not can_interact(by):
		return
	if one_shot:
		enabled = false
	_on_interact(by)
	interacted.emit(by)


## Da ridefinire nelle sottoclassi.
func _on_interact(_by: Node) -> void:
	pass
