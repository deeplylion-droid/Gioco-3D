class_name PortaStagnaInterni
extends Interactable
## La porta stagna in fondo al corridoio dello scafo: si gira il volantino (tre quarti di giro, stride), un passo
## indietro, e il battente si apre verso di te. Dietro ci sono le cabine, che si leggono mentre giri ([member dietro]): il battente
## si apre quando ci sono. Resta aperta: di là non si esce da nessun'altra parte.

signal volantino_girato     ## finito il giro: chi scambia qualcosa alle spalle lo fa mentre gira ([signal gira])
signal gira
signal aperta_del_tutto

const GIRO := 1.5
## Quando comincia il passo indietro (s): prima si gira.
const PASSO_DOPO := 0.95
const APRE := 1.7
const ANGOLO := 102.0

var is_open := false
## Le cabine che arrivano quando la si apre.
var dietro: CabineARichiesta
var _anta: Node3D
var _volante: Node3D
var _riposo: Transform3D
var _vol_riposo: Transform3D
var _verso := 1.0
var _corpo: StaticBody3D
var _in_moto := false


func prepara(anta: Node3D) -> void:
	_anta = anta
	_riposo = anta.transform
	_volante = anta.find_child("*volantino*", true, false) as Node3D
	if _volante:
		_vol_riposo = _volante.transform
	var bb := (anta as MeshInstance3D).get_aabb()
	# si apre verso lo scafo (+x)
	_verso = signf(Vector3.UP.cross(_riposo.basis * bb.get_center()).x)
	_corpo = StaticBody3D.new()
	_corpo.name = "Corpo"
	_corpo.collision_layer = Layers.WORLD
	_corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.10, bb.size.y, bb.size.z)
	cs.shape = b
	cs.position = Vector3(bb.position.x + 0.05, bb.get_center().y, bb.get_center().z)
	_corpo.add_child(cs)
	anta.add_child(_corpo)
	prompt = "Gira il volantino"
	var zona := CollisionShape3D.new()
	var zb := BoxShape3D.new()
	zb.size = Vector3(0.55, 1.9, 1.0)
	zona.shape = zb
	add_child(zona)
	global_position = anta.get_parent_node_3d().to_global(_riposo * bb.get_center())
	add_to_group(&"persist")


func can_interact(by: Node) -> bool:
	return super.can_interact(by) and not _in_moto and not is_open


func _on_interact(by: Node) -> void:
	apri(by as Player)


## Tutta la scena: volantino, passo indietro, battente. Senza giocatore (i test) salta il passo indietro.
func apri(p: Player) -> void:
	if _in_moto or is_open:
		return
	_in_moto = true
	if dietro:
		dietro.chiedi()
	gira.emit()
	Audio.suona(&"cancello_ruota", global_position, -4.0, 1.2)
	var dal_lato_scafo := p == null or to_local(p.global_position).x > 0.0
	if p:
		p.input_enabled = false
	var t := create_tween().set_parallel(true)
	t.tween_method(_gira_volante, 0.0, TAU * 0.75, GIRO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if p:
		p.look_at_point(global_position + Vector3(0, 0.1, 0))
		if dal_lato_scafo:
			# per i primi due terzi del giro si sta alla ruota; poi, mentre fa l'ultimo pezzo da sola, un passo indietro, piano,
			# tenendo gli occhi sulla porta: il battente ha bisogno di un metro
			var da := p.global_position
			var a := global_position + Vector3(1.62, 0, 0.0)
			a.y = da.y
			t.tween_method(func(k: float) -> void:
				if is_instance_valid(p):
					p.global_position = da.lerp(a, k), 0.0, 1.0, GIRO - PASSO_DOPO + 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(PASSO_DOPO)
	await t.finished
	volantino_girato.emit()
	if p and is_instance_valid(p):
		p.input_enabled = true
	# (chi gioca è libero: se il disco è lento il battente ci mette un attimo di più, e il volantino geme)
	var lamento := 0.0
	while dietro and not dietro.ci_sono():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		lamento += get_process_delta_time()
		if lamento > 1.4:
			lamento = 0.0
			Audio.suona(&"cancello_ruota", global_position, -10.0, 0.8)
	Audio.suona(&"cancello_stagno_apre", global_position, -3.0, 1.1)
	_corpo.process_mode = Node.PROCESS_MODE_DISABLED
	var u := create_tween()
	u.tween_method(_gira_anta, 0.0, 1.0, APRE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await u.finished
	_corpo.process_mode = Node.PROCESS_MODE_INHERIT
	is_open = true
	_in_moto = false
	aperta_del_tutto.emit()


func _gira_anta(k: float) -> void:
	_anta.transform = _riposo * Transform3D(Basis(Vector3.UP, deg_to_rad(ANGOLO * k * _verso)), Vector3.ZERO)


func _gira_volante(a: float) -> void:
	if _volante:
		_volante.transform = _vol_riposo * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)


func save_state() -> Dictionary:
	return {"aperta": is_open}


## (nei salvataggi della 0.8 il mare poteva averla richiusa, e di là si usciva dalle docce: chi l'aveva già aperta la ritrova aperta)
func load_state(d: Dictionary) -> void:
	is_open = bool(d.get("aperta", false)) or bool(d.get("mare", false))
	if is_open and dietro:
		dietro.metti_subito()
	_gira_anta(1.0 if is_open else 0.0)
