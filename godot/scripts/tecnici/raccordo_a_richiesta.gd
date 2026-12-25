class_name RaccordoARichiesta
extends Node
## La stiva leggera (build di stupore, tecnici 12). Il raccordo fra la sala pompe e la sala grande (corridoio, scale, C2,
## C3, magazzino dei gonfiabili) e il suo arredo sono 2,48 milioni di triangoli e un centinaio di MB che servono solo
## dopo le pompe: prima stavano in tecnici.tscn e si pagavano dal primo minuto. Adesso sono una scena a parte
## (scenes/tecnici/raccordo.tscn) che si carica nel thread dal checkpoint del pozzo in poi, si prepara nascosta e si
## disegna una volta fuori vista; la porta del ponte aspetta che sia pronta (AttesaZone, zona [constant ZONA]).
## - Ripartendo da un checkpoint dal pozzo in poi c'è subito, dietro lo schermo di caricamento.
## - Gli strumenti che vogliono tutto (Engine.set_meta(&"risalita_subito", true)) e la scena dei tecnici da sola lo
##   trovano dal _ready, come prima. Per tornare com'era: Tecnici.raccordo_a_richiesta = false.
## - Quando c'è si disegna solo se si può vedere: la porta del ponte o la serranda aperte, o il giocatore lì vicino.
## La serranda, che la sala usa sempre, ha i suoi pezzi in scenes/tecnici/serranda_magazzino.scn.

signal pronto

const SCENA := "res://scenes/tecnici/raccordo.tscn"
const ZONA := &"raccordo"
const SERRANDA := preload("res://scripts/tecnici/serranda_magazzino.gd")
## Dov'è il raccordo (coordinate di Tecnici): R1 e il vano delle scale; F2, il pianerottolo e C2; C3 e il magazzino.
const TRATTI: Array[AABB] = [
	AABB(Vector3(46.4, -0.5, -9.4), Vector3(6.5, 8.0, 12.2)),
	AABB(Vector3(43.3, 6.5, -9.4), Vector3(3.2, 5.8, 25.7)),
	AABB(Vector3(18.9, 8.8, 11.7), Vector3(26.9, 4.0, 6.6)),
]
## Distanza da C2, C3 e dal magazzino sotto cui il raccordo si disegna (ci si arriva dalle porte della Risalita).
const VISTA := 10.0

## Falso: c'è dall'inizio.
var a_richiesta := true
## Il raccordo, quando c'è.
var raccordo: Node3D
## I manicotti di vetro dove il rosa accompagna il giocatore (Vene).
var vene: Vene

var _tecnici: Node3D
var _in_caricamento := false
var _costruendo := false
var _ordine := 5
var _porta: Node
var _serranda: Node


func _ready() -> void:
	_tecnici = get_parent() as Node3D
	AttesaZone.non_pronta(ZONA)
	if not a_richiesta or Engine.has_meta(&"risalita_subito"):
		a_richiesta = false
		_metti()
		return
	# dopo: la sala, ripartendo oltre il portone della torre, toglie gli ambienti tecnici nel suo _ready
	CodaSala.dopo(self, _avvia)


func _avvia() -> void:
	if not is_inside_tree():
		return
	var cp := _tecnici.get_node_or_null(^"Logica/Checkpoint/CheckpointPozzo")
	if cp:
		_ordine = int(cp.get(&"order"))
	if GameState.is_restoring() and _serve():
		_metti()


## Dal checkpoint del pozzo in poi.
func _serve() -> bool:
	return int(GameState.snapshot.get("order", -1)) >= _ordine


func lavori_in_corso() -> bool:
	return _costruendo


func _process(_delta: float) -> void:
	var p := GameState.player as Node3D if GameState.player and is_instance_valid(GameState.player) else null
	if raccordo and not _costruendo:
		_aggiorna_visibilita(p)
		return
	if p == null or _costruendo or Game.uscendo:
		return
	if _dentro(p.global_position, 0.0):
		_metti()   # (arrivato di qui senza passare dal pozzo: strumenti e prove)
	elif not _in_caricamento:
		if _serve():
			_in_caricamento = true
			var st := ResourceLoader.load_threaded_get_status(SCENA)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS and st != ResourceLoader.THREAD_LOAD_LOADED:
				Game.carica_in_thread(SCENA)
	else:
		match Game.stato_thread(SCENA):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			ResourceLoader.THREAD_LOAD_LOADED:
				# (non durante il risveglio: le luci stanno cambiando)
				if GameState.luci != GameState.Luci.FLASH:
					_costruisci(ResourceLoader.load_threaded_get(SCENA) as PackedScene)
			_:
				_metti()


func _dentro(punto: Vector3, margine: float, da := 0) -> bool:
	var l := _tecnici.to_local(punto)
	for i in range(da, TRATTI.size()):
		if TRATTI[i].grow(margine).has_point(l):
			return true
	return false


## Subito, in un colpo solo (all'avvio, dietro lo schermo di caricamento, o per gli strumenti).
func _metti() -> void:
	if raccordo or _costruendo:
		return
	_in_caricamento = false
	raccordo = (load(SCENA) as PackedScene).instantiate() as Node3D
	raccordo.name = "Raccordo"
	_tecnici.get_node(^"Ambienti").add_child(raccordo)
	_tecnici.call(&"prepara_raccordo", raccordo)
	_finisci_preparazione()
	_e_pronto()


## A gioco avviato: nascosto, un passo per fotogramma, poi disegnato una volta fuori vista (le pipeline si compilano
## adesso e non aprendo la porta).
func _costruisci(scena: PackedScene) -> void:
	_in_caricamento = false
	if scena == null:
		_metti()
		return
	_costruendo = true
	var r := scena.instantiate() as Node3D
	r.name = "Raccordo"
	r.visible = false
	r.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	if not is_inside_tree():
		r.free()
		return
	_tecnici.get_node(^"Ambienti").add_child(r)
	raccordo = r
	await get_tree().process_frame
	if not is_instance_valid(r) or not r.is_inside_tree():
		return
	_tecnici.call(&"prepara_raccordo", r)
	await get_tree().process_frame
	if not is_instance_valid(r) or not r.is_inside_tree():
		return
	_finisci_preparazione()
	await RiscaldamentoShader.disegna_fuori_vista(r, get_viewport())
	if not is_instance_valid(r) or not r.is_inside_tree():
		return
	await AccensioneAPezzi.accendi(r)
	if not is_instance_valid(r) or not r.is_inside_tree():
		return
	_costruendo = false
	_e_pronto()


func _finisci_preparazione() -> void:
	SERRANDA.togli_dal_raccordo(raccordo.get_node_or_null(^"RACCORDO_dettagli") as MeshInstance3D)
	if bool(_tecnici.get(&"vene_nel_raccordo")):
		vene = Vene.new()
		vene.name = "Vene"
		raccordo.add_child(vene)
	UnificaMateriali.unifica(raccordo)
	for c in _tecnici.get_children():
		if c is LookTecnici:
			(c as LookTecnici).aggiungi(raccordo)


func _e_pronto() -> void:
	_porta = _tecnici.get_node_or_null(^"Logica/SalaPompe/Maniglione")
	_serranda = _tecnici.get_node_or_null(^"Logica/SerrandaMagazzino")
	if _serranda and _serranda.has_method(&"cornice"):
		# i bordi del vano adesso li fa il raccordo
		_serranda.call(&"cornice", false)
	_aggiorna_visibilita(GameState.player as Node3D if GameState.player and is_instance_valid(GameState.player) else null)
	AttesaZone.pronta(ZONA)
	pronto.emit()


func _aggiorna_visibilita(p: Node3D) -> void:
	var si := p == null or not a_richiesta or _porta == null or not is_instance_valid(_porta) \
			or bool(_porta.get(&"is_open")) \
			or (is_instance_valid(_serranda) and float(_serranda.get(&"open_amount")) > 0.0) \
			or _dentro(p.global_position, 0.0) or _dentro(p.global_position, VISTA, 1)
	if raccordo.visible != si:
		raccordo.visible = si
