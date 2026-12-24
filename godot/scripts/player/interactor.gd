class_name Interactor
extends Node
## Raggio dagli occhi del giocatore: trova l'Interactable guardato e lo usa con "interact" (E).
## Il testo a schermo lo mostra l'HUD ascoltando Player.interaction_target_changed.

## Distanza massima di interazione (m).
@export var reach := 2.3
## Livelli che il raggio vede: mondo, nemici e oggetti (bloccano la vista) e interazione.
@export_flags_3d_physics var collision_mask := 29

## Il raggio della mano (m): 0 = solo quello che sta esattamente sotto il mirino.
@export var raggio_mano := 0.12

var current: Interactable = null
var player: Player
var _punto := Vector3.ZERO
var _normale := Vector3.UP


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
		if LanternaViva.attuale:
			LanternaViva.attuale.scopri_per(0.6)
		# la mano va all'oggetto e interact() parte al contatto (GestiMani); senza corpo o senza gesti, subito
		var corpo := Corpo.di(player)
		if corpo == null or not corpo.gesti.esegui(current, _punto, _normale):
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
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var target := hit.collider as Interactable if not hit.is_empty() else null
	if not hit.is_empty():
		_punto = hit.position
		_normale = hit.normal
	if _va_bene(target):
		return target
	# Mani più tolleranti: lungo lo stesso sguardo, fin dove arriva, una sfera di 12 cm (le Polaroid al buio si prendono
	# al primo colpo). Solo le cose da usare, e mai oltre un muro.
	var fino := from.distance_to(hit.position) + 0.05 if not hit.is_empty() else reach
	target = _con_la_sfera(from, -aim.basis.z, fino)
	if target:
		_punto = target.global_position
		_normale = aim.basis.z
	return target


func _va_bene(t: Interactable) -> bool:
	return t != null and not t.is_queued_for_deletion() and t.can_interact(player)


var _sfera: SphereShape3D


func _con_la_sfera(da: Vector3, verso: Vector3, fino: float) -> Interactable:
	if raggio_mano <= 0.0:
		return null
	if _sfera == null:
		_sfera = SphereShape3D.new()
	_sfera.radius = raggio_mano
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sfera
	q.collision_mask = Layers.INTERACTION
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.transform = Transform3D(Basis.IDENTITY, da)
	q.motion = verso * fino
	var spazio := player.get_world_3d().direct_space_state
	var dove := spazio.cast_motion(q)
	if dove.is_empty() or dove[1] >= 1.0:
		return null
	q.transform.origin = da + verso * fino * minf(dove[1] + 0.02, 1.0)
	q.motion = Vector3.ZERO
	for r in spazio.intersect_shape(q, 4):
		var t := r.collider as Interactable
		if not _va_bene(t):
			continue
		# (in vista davvero: niente cose dietro uno spigolo)
		var occhi := PhysicsRayQueryParameters3D.create(da, t.global_position, Layers.WORLD | Layers.PROPS, [player.get_rid()])
		var muro := spazio.intersect_ray(occhi)
		if muro.is_empty() or (muro.position as Vector3).distance_to(t.global_position) < 0.35:
			return t
	return null
