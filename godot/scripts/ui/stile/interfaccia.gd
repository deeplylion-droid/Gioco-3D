class_name Interfaccia
extends Node
## Quello che vale per ogni schermata: il suono quando la scelta si sposta (anche con le frecce e il joypad, che prima
## erano muti) e l'ottone che diventa rosso quando la nave perde la luce. Sta sotto Game (una riga in Game._ready).

## La scelta si è spostata (e ha suonato).
signal scelta_spostata

## Quello che l'interfaccia ricorda in questa partita: i gesti già imparati, «Rimani» già detto... Va nel salvataggio; una
## ripartenza non lo disimpara, una partita nuova lo azzera.
static var memoria := {}

const ATTESA_SUONO := 0.045

var _ultimo: Control
var _t := 0.0


func _ready() -> void:
	name = "Interfaccia"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"persist")
	TreMani.collega_progetto()
	get_viewport().gui_focus_changed.connect(_su_fuoco)
	GameState.luci_cambiate.connect(func(l): TreMani.rovina(l == GameState.Luci.BLACKOUT))
	TreMani.rovina(GameState.luci == GameState.Luci.BLACKOUT)


func _process(delta: float) -> void:
	_t += delta


func _su_fuoco(c: Control) -> void:
	# (il primo fuoco di una schermata che si apre non suona: la schermata ha già il suo)
	var suona := is_instance_valid(_ultimo) and _ultimo.is_visible_in_tree() and _ultimo != c and _t >= ATTESA_SUONO
	_ultimo = c
	if suona:
		_t = 0.0
		Audio.suona(&"ui_fuoco")
		scelta_spostata.emit()


func save_state() -> Dictionary:
	return memoria.duplicate(true)


func load_state(d: Dictionary) -> void:
	memoria.merge(d.duplicate(true), false)


## Partita nuova (lo chiama GameState.reset_progress).
func azzera() -> void:
	memoria.clear()
