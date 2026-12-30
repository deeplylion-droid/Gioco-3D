class_name Interactor
extends Node
## Raggio dagli occhi del giocatore: trova l'Interactable guardato e lo usa con "interact" (E).
## Il testo a schermo lo mostra l'HUD ascoltando Player.interaction_target_changed.

## Distanza massima di interazione (m).
@export var reach := 2.3
## Livelli che il raggio vede: mondo, nemici e oggetti (bloccano la vista) e interazione.
@export_flags_3d_physics var collision_mask := 29

## Le cose da usare nate dopo la 0.6.1 (la cintura del gommone, la sedia del teatro, l'argano…) sono fatte per una mano un po' più larga:
## stanno in questo gruppo, e se il raggio non trova niente vale la più vicina al mirino entro [constant MANO] metri, se è in vista.
## Tutte le altre si prendono solo col raggio, come nella 0.6.1.
const LARGHE := &"mano_larga"
const MANO := 0.12
var _guarda_a := 0             # (ogni quarto di secondo si guarda se ce n'è una qui vicino: se no non si cerca)
var _vicine := false
var _capsula: CapsuleShape3D

var current: Interactable = null
var player: Player


func setup(p: Player) -> void:
	player = p


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var found := _find_target()
	if found != current:
		current = found
		player.interaction_target_changed.emit(current)
	if current and player.input_enabled and Input.is_action_just_pressed("interact"):
		current.interact(player)
		# L'oggetto può essere sparito o cambiato: aggiorna il testo al prossimo tick.
		current = null
		player.interaction_target_changed.emit(null)


func _find_target() -> Interactable:
	var aim := player.get_aim_transform()
	var from := aim.origin
	var to := from - aim.basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, collision_mask, [player.get_rid()])
	q.collide_with_areas = true
	var spazio := player.get_world_3d().direct_space_state
	var fino := reach
	# (una cosa spenta non copre quella dietro: il raggio le passa attraverso. Nelle zone nuove una sta spesso davanti all'altra)
	var spente: Array[RID] = [player.get_rid()]
	for i in 6:
		var hit := spazio.intersect_ray(q)
		if hit.is_empty():
			break
		var target := hit.collider as Interactable
		if _va_bene(target):
			return target
		if target == null:
			fino = from.distance_to(hit.position) + 0.05
			break
		spente.append(target.get_rid())
		q.exclude = spente
	return _con_la_mano(spazio, from, -aim.basis.z, fino) if _ce_ne_sono_vicine() else null


func _va_bene(t: Interactable) -> bool:
	return t != null and not t.is_queued_for_deletion() and t.can_interact(player)


func _ce_ne_sono_vicine() -> bool:
	if Engine.get_physics_frames() >= _guarda_a:
		_guarda_a = Engine.get_physics_frames() + 15
		_vicine = false
		for n in get_tree().get_nodes_in_group(LARGHE):
			if (n as Node3D).global_position.distance_squared_to(player.global_position) < 25.0:
				_vicine = true
				break
	return _vicine


## Lungo lo sguardo, fin dove arriva, una mano larga 12 cm. Vince la più vicina al mirino, e mai oltre un muro.
func _con_la_mano(spazio: PhysicsDirectSpaceState3D, da: Vector3, verso: Vector3, fino: float) -> Interactable:
	if _capsula == null:
		_capsula = CapsuleShape3D.new()
		_capsula.radius = MANO
	_capsula.height = maxf(fino, MANO) + MANO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsula
	q.collision_mask = Layers.INTERACTION
	q.collide_with_areas = true
	q.collide_with_bodies = false
	# (la capsula sta lungo Y: la si corica lungo lo sguardo)
	q.transform = Transform3D(Basis(Quaternion(Vector3.UP, verso)) if verso.y > -0.999 else Basis.IDENTITY, da + verso * fino * 0.5)
	var meglio: Interactable = null
	var meno := INF
	for r in spazio.intersect_shape(q, 16):
		var t := r.collider as Interactable
		if not _va_bene(t) or not t.is_in_group(LARGHE):
			continue
		var forma := _forma(t)
		var c := t.global_transform * forma.get_center()
		var fuori := (c - da).cross(verso).length() / maxf((c - da).dot(verso), 0.2)
		if fuori >= meno:
			continue
		# in vista davvero: dagli occhi al suo centro non c'è un muro in mezzo
		var muro := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, c, Layers.WORLD | Layers.PROPS, [player.get_rid()]))
		if muro.is_empty() or (muro.position as Vector3).distance_to(c) < maxf(forma.size.length() * 0.5, 0.05) + 0.12:
			meno = fuori
			meglio = t
	return meglio


## La scatola della forma di [param t], nelle sue coordinate (l'origine del nodo a volte sta altrove).
static func _forma(t: Interactable) -> AABB:
	for c in t.get_children(true):
		var cs := c as CollisionShape3D
		if cs and cs.shape and not cs.disabled:
			return cs.transform * cs.shape.get_debug_mesh().get_aabb()
	return AABB()
