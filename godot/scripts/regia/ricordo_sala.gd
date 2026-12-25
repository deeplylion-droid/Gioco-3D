class_name RicordoSala
extends Node3D
## «L'acqua ricorda» al suo posto nella partita. Dopo la fossa lei se n'è andata e la sala è morta. La piscina, che avevi svuotato
## tu, è di nuovo piena: nessuno l'ha vista riempirsi. La prima volta che la guardi dalla spiaggia passa un'onda sola, e l'acqua
## specchia la sala com'era ([RicordoAcqua]). Prima, due secondi senza un suono; dopo, quindici in cui non succede niente.
## Una volta per partita; mai con lei vicina, mai entro 40 s da un altro evento, mai entro 3 minuti da un'altra meraviglia.

const ID := &"acqua_ricorda"
const DOPO_LEI := 40.0
const TACE_PRIMA := 2.0
const TACE_DOPO := 15.0
## La spiaggia: da qui l'onda viene verso di te (coordinate della sala).
const SPIAGGIA := AABB(Vector3(-11.0, -2.4, -16.0), Vector3(22.0, 5.0, 12.5))
const CONCA := AABB(Vector3(-7.4, -3.4, -4.6), Vector3(14.8, 3.2, 10.0))

## Falso: la piscina resta vuota e il ricordo non passa.
static var acceso := true

var sala: Node3D
var piscina: PiscinaOnde
var massa: WaterBody
var lei_sbuca: Node3D
var _t := 0.0
var _via := -1.0             # secondi da quando lei se n'è andata
var _guarda := 0.0
var in_corso := false


func _ready() -> void:
	name = "RicordoSala"
	piscina = sala.get_node_or_null(^"Piscina/SvuotaPiscina") as PiscinaOnde
	massa = sala.get_node_or_null(^"Piscina/AcquaPozza") as WaterBody
	lei_sbuca = sala.get_node_or_null(^"Gioco/LeiSbuca") as Node3D
	# (OrdineSala ha una piscina piena sua, un piano sopra la vasca: coprirebbe questa. Le due insieme no)
	var ordine := sala.get_node_or_null(^"Gioco/Ordine") as OrdineSala
	var coperta := OrdineSala.gioco and ordine != null and ordine.attivo and ordine.piena
	set_process(piscina != null and massa != null and lei_sbuca != null and not coperta)


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.25:
		return
	var dt := _t
	_t = 0.0
	if not acceso or not Regista.attivo or in_corso or GameState.is_dying or GameState.luci != GameState.Luci.BLACKOUT:
		return
	var g := GameState.player
	if g == null or not is_instance_valid(g) or lei_sbuca.get(&"fase") != LeiSbuca.Fase.FINITA:
		return
	_via = maxf(_via, 0.0) + dt
	if not piscina.piena_di_nuovo:
		# (in una partita ripresa dopo, l'acqua c'è già: si rimette comunque solo quando non la si vede)
		if _via > 6.0 and not CONCA.has_point(sala.to_local(g.global_position)) and not _si_vede():
			piscina.riempi()
		return
	if Regista.visto(ID):
		return
	_guarda = _guarda + dt if _guarda_la_piscina(g) else 0.0
	if _guarda >= 0.75 and _via >= DOPO_LEI and Regista.da_un_evento() >= DOPO_LEI and Regista.chiedi_meraviglia(ID):
		_passa()


func _si_vede() -> bool:
	for p in [Vector3(0, -1.8, 0.3), Vector3(-6, -1.8, 4.0), Vector3(6, -1.8, 4.0), Vector3(-6, -1.8, -2.5), Vector3(6, -1.8, -2.5), Vector3(0, -1.8, 4.5)]:
		if Vista.vede_punto(sala.to_global(p)):
			return true
	return false


func _guarda_la_piscina(g: Player) -> bool:
	return SPIAGGIA.has_point(sala.to_local(g.global_position)) and Vista.guarda(sala.to_global(Vector3(0, -1.6, 0.5)), 24.0, 22.0)


func _passa() -> void:
	in_corso = true
	Regista.copione(ID, true)
	Audio.quadro(&"vuoto", 0.4)
	await get_tree().create_timer(TACE_PRIMA, false).timeout
	if RicordoAcqua.passa(massa, Vector2(0, -1)):
		var r := massa.get_node(^"Ricordo") as RicordoAcqua
		await r.passato
		await get_tree().create_timer(TACE_DOPO, false).timeout
	_basta()


func _basta() -> void:
	if in_corso:
		in_corso = false
		Audio.quadro(&"vuoto", 4.0, false)
		Regista.copione(ID, false)


func _exit_tree() -> void:
	_basta()
