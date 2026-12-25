class_name PortaStagnaInterni
extends Interactable
## La porta stagna in fondo al corridoio dello scafo: si gira il volantino (tre quarti di giro, stride), un passo
## indietro, e il battente si apre verso di te. Dopo che sei passato la chiude il mare, una volta: chi si volta guarda
## dall'oblò. Si riapre da tutt'e due i lati.

signal volantino_girato     ## finito il giro: chi scambia qualcosa alle spalle lo fa mentre gira ([signal gira])
signal gira
signal aperta_del_tutto
signal richiusa

const GIRO := 1.5
## Quando comincia il passo indietro (s): prima le mani sono sul volantino.
const PASSO_DOPO := 0.95
const APRE := 1.7
const ANGOLO := 102.0

var is_open := false
var chiusa_dal_mare := false
var _anta: Node3D
var _volante: Node3D
var _riposo: Transform3D
var _vol_riposo: Transform3D
var _verso := 1.0
var _corpo: StaticBody3D
var _in_moto := false
var _dentro := false       # il giocatore è passato di là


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
	gesto = &"volantino"
	if _volante:
		mano_su = _volante
		_volante.set_meta(&"asse", Vector3.RIGHT)
		_volante.set_meta(&"raggio", 0.17)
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
			# le mani stanno sul volantino per i primi due terzi del giro; poi, mentre fa l'ultimo pezzo da solo, un passo
			# indietro, piano, tenendo gli occhi sulla porta: il battente ha bisogno di un metro
			var da := p.global_position
			var corpo := Corpo.di(p)
			if corpo and corpo.scala._ruota != 0:
				corpo.get_tree().create_timer(PASSO_DOPO, false).timeout.connect(corpo.scala.lascia_volantino)
			var a := global_position + Vector3(1.62, 0, 0.0)
			a.y = da.y
			t.tween_method(func(k: float) -> void:
				if is_instance_valid(p):
					p.global_position = da.lerp(a, k), 0.0, 1.0, GIRO - PASSO_DOPO + 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(PASSO_DOPO)
	await t.finished
	volantino_girato.emit()
	if p and is_instance_valid(p):
		p.input_enabled = true
	Audio.suona(&"cancello_stagno_apre", global_position, -3.0, 1.1)
	_corpo.process_mode = Node.PROCESS_MODE_DISABLED
	var u := create_tween()
	u.tween_method(_gira_anta, 0.0, 1.0, APRE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await u.finished
	_corpo.process_mode = Node.PROCESS_MODE_INHERIT
	is_open = true
	_in_moto = false
	_dentro = false
	aperta_del_tutto.emit()


func _physics_process(_delta: float) -> void:
	# passato di là, la nave si inclina e la porta torna da sola nel suo telaio
	if not is_open or _in_moto or chiusa_dal_mare or GameState.player == null:
		return
	var x := to_local(GameState.player.global_position).x
	if x < -1.05 and RollioInterni.angolo() < 0.8:
		chiudi()


func chiudi(subito := false) -> void:
	if not is_open or _in_moto:
		return
	chiusa_dal_mare = true
	is_open = false
	if subito:
		_gira_anta(0.0)
		return
	_in_moto = true
	_corpo.process_mode = Node.PROCESS_MODE_DISABLED
	Audio.suona(&"nave_gemito", global_position, -8.0, 1.1)
	var u := create_tween()
	u.tween_method(_gira_anta, 1.0, 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await u.finished
	_corpo.process_mode = Node.PROCESS_MODE_INHERIT
	Audio.suona(&"cancello_fine", global_position, 0.0, 0.9)
	_in_moto = false
	richiusa.emit()


func _gira_anta(k: float) -> void:
	_anta.transform = _riposo * Transform3D(Basis(Vector3.UP, deg_to_rad(ANGOLO * k * _verso)), Vector3.ZERO)


func _gira_volante(a: float) -> void:
	if _volante:
		_volante.transform = _vol_riposo * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)


func save_state() -> Dictionary:
	return {"aperta": is_open, "mare": chiusa_dal_mare}


func load_state(d: Dictionary) -> void:
	chiusa_dal_mare = bool(d.get("mare", false))
	is_open = bool(d.get("aperta", false))
	_gira_anta(1.0 if is_open else 0.0)
