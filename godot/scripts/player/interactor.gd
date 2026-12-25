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
## Quanto si ricordano il tasto e la cosa guardata (s).
const MEMORIA := 0.15
var _premuto := 0.0
var _libero := 0.0
var _ultima: Interactable
var _ultima_da := 1.0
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
	# Il tasto che ha appena ridato i comandi (uscire da un nascondiglio) non si ricorda: sarebbe un secondo E.
	_libero = _libero + _delta if player.input_enabled else 0.0
	# E premuto un attimo prima di arrivare sulla cosa, o un attimo dopo averla persa, vale lo stesso.
	_premuto = MEMORIA if player.input_enabled and Input.is_action_just_pressed("interact") else maxf(0.0, _premuto - _delta)
	if current:
		_ultima = current
		_ultima_da = 0.0
	else:
		_ultima_da += _delta
	var cosa: Interactable = current
	if _libero < MEMORIA and cosa == null:
		_premuto = 0.0
	if cosa == null and _ultima_da <= MEMORIA and is_instance_valid(_ultima) and _va_bene(_ultima):
		cosa = _ultima
	if cosa and player.input_enabled and _premuto > 0.0:
		_premuto = 0.0
		_ultima = null
		if LanternaViva.attuale:
			LanternaViva.attuale.scopri_per(0.6)
		# la mano va all'oggetto e interact() parte al contatto (GestiMani); senza corpo o senza gesti, subito
		var corpo := Corpo.di(player)
		if corpo == null or not corpo.gesti.esegui(cosa, _punto, _normale):
			cosa.interact(player)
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
	# una cosa spenta (il regalo già scartato) non copre quella dietro: la mano le passa attraverso
	var spente: Array[RID] = [player.get_rid()]
	while target and not _va_bene(target) and spente.size() < 6:
		spente.append(target.get_rid())
		q.exclude = spente
		hit = player.get_world_3d().direct_space_state.intersect_ray(q)
		target = hit.collider as Interactable if not hit.is_empty() else null
	if target:
		_punto = hit.position
		_normale = hit.normal
	if _va_bene(target):
		return target
	# Mani più tolleranti: lungo lo stesso sguardo, fin dove arriva, una mano larga 12 cm (le Polaroid al buio si prendono
	# al primo colpo). Solo le cose da usare, e mai oltre un muro.
	var fino := from.distance_to(hit.position) + 0.05 if not hit.is_empty() else reach
	target = _con_la_sfera(from, -aim.basis.z, fino)
	if target:
		_punto = target.global_position
		_normale = aim.basis.z
	return target


func _va_bene(t: Interactable) -> bool:
	return t != null and not t.is_queued_for_deletion() and t.can_interact(player)


var _capsula: CapsuleShape3D


func _con_la_sfera(da: Vector3, verso: Vector3, fino: float) -> Interactable:
	if raggio_mano <= 0.0:
		return null
	if _capsula == null:
		_capsula = CapsuleShape3D.new()
	_capsula.radius = raggio_mano
	_capsula.height = fino + raggio_mano
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsula
	q.collision_mask = Layers.INTERACTION
	q.collide_with_areas = true
	q.collide_with_bodies = false
	# la capsula sta lungo Y: la si corica lungo lo sguardo
	q.transform = Transform3D(Basis(Quaternion(Vector3.UP, verso)) if verso.y > -0.999 else Basis.IDENTITY, da + verso * fino * 0.5)
	var spazio := player.get_world_3d().direct_space_state
	# Vince la cosa più vicina al mirino, non la prima che si incontra.
	var meglio: Interactable = null
	var meno := INF
	for r in spazio.intersect_shape(q, 16):
		var t := r.collider as Interactable
		if not _va_bene(t):
			continue
		var c := t.centro()
		var fuori := (c - da).cross(verso).length() / maxf((c - da).dot(verso), 0.2)
		if fuori < meno and _in_vista(spazio, da, t, c):
			meno = fuori
			meglio = t
	return meglio


## In vista davvero: dagli occhi al suo centro non c'è un muro in mezzo.
func _in_vista(spazio: PhysicsDirectSpaceState3D, da: Vector3, t: Interactable, c: Vector3) -> bool:
	var muro := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, c, Layers.WORLD | Layers.PROPS, [player.get_rid()]))
	return muro.is_empty() or (muro.position as Vector3).distance_to(c) < t.mezza_misura() + 0.12
