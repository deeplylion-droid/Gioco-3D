class_name Colpo
extends Node3D
## Uno dei dieci spaventi grandi. Ogni colpo è uno script che estende questo (scripts/regia/colpo_*.gd), messo nel livello
## da una regia (RegiaAttoUno...). Il ciclo:
##   annuncia()   sta per toccare a lui: gli eventi piccoli si fanno da parte
##   tenta()      il momento è questo: se le condizioni ci sono ([method pronta]) e il Regista dice sì, [method parte];
##                se no si salta, e non si riprova
##   pulisci()    rimette tutto com'era (morte, scena cambiata, fine)
## Regole: niente volti addosso alla camera; niente materiali, luci o modelli creati alla partenza ([method prepara] li fa
## prima); niente si muove mentre lo si guarda. [member acceso] falso spegne il colpo e basta.

signal finito

@export var id: StringName
@export var acceso := true
var in_corso := false
var saltato := false
var _pronto := false


func _ready() -> void:
	add_to_group(&"colpo")
	Regista.stato_cambiato.connect(func(_s): pass)
	GameState.player_died.connect(func(_c): _ferma())
	prepara.call_deferred()


## Da fare una volta, lontano dal momento.
func prepara() -> void:
	pass


func pronta() -> bool:
	return true


func parte() -> void:
	pass


func pulisci() -> void:
	pass


## Dove si mette il giocatore per provarlo, e cosa deve già essere successo. Poi [method tenta] arriva da sé o si chiama.
func scena_di_prova(_g: Player) -> void:
	pass


func fatto() -> bool:
	return Regista.visto(id) or saltato


func annuncia() -> void:
	if acceso and not fatto():
		Regista.colpo_vicino(id, true)


func tenta() -> bool:
	if not acceso or fatto() or in_corso:
		return false
	if not Regista.attivo:
		return false            # (spento il Regista, il gioco della 0.6.1)
	if not pronta() or not Regista.chiedi_colpo(id):
		saltato = true
		Regista.colpo_vicino(id, false)
		return false
	in_corso = true
	parte()
	return true


## Per F9 e gli scatti: senza chiedere a nessuno.
func prova() -> void:
	saltato = false
	in_corso = true
	parte()


func fine() -> void:
	if in_corso:
		in_corso = false
		finito.emit()


func _ferma() -> void:
	if in_corso:
		in_corso = false
		pulisci()


func aspetta(secondi: float) -> Signal:
	return get_tree().create_timer(secondi, false).timeout


func giocatore() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) else null
