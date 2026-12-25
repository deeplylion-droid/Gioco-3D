class_name Respiro
extends Node
## Fermo e giù: il fiato. Accovacciato e fermo, con lei fuori entro [member vicina] m, il fiato si trattiene da solo; il
## mondo si chiude e resta il cuore. Dura [member durata] s ([member durata_corsa] se hai appena corso); finito, scappa:
## il respiro vale 0,6 di richiamo. Si riprende in [member riprende] s. Nessun tasto e niente sullo schermo.
##
## Per le altre squadre: Respiro.di(giocatore).trattenuto (0-1, liscio: camera, mani, voce), .fiato (0-1, quanto ne resta),
## segnali: trattiene, lascia (hai respirato tu, piano), scappa (ti ha sentito).

signal trattiene
signal lascia
signal scappa

@export var vicina := 6.0
@export var durata := 7.0
@export var durata_corsa := 4.0
@export var riprende := 3.0
@export var velocita_fermo := 0.15
const TAGLIO := Vector2(20000.0, 900.0)
const BUS := &"Effetti"

## Quanto il mondo è chiuso adesso, da 0 a 1.
var trattenuto := 0.0
var fiato := 1.0
var trattiene_ora := false

var _p: Player
var _corsa_da := 100.0
var _t := 0.0
var _lei_vicina := false
var _stanco := 0.0
var _cuore := 0.0
var _filtro: AudioEffectLowPassFilter


static func di(p: Node) -> Respiro:
	return p.get_node_or_null(^"Respiro") as Respiro if p else null


func _init(p: Player) -> void:
	name = "Respiro"
	_p = p


func _ready() -> void:
	var b := AudioServer.get_bus_index(BUS)
	if b < 0:
		return
	# (uno solo per bus, anche dopo una ripartenza)
	for i in AudioServer.get_bus_effect_count(b):
		var e := AudioServer.get_bus_effect(b, i)
		if e.has_meta(&"fiato"):
			_filtro = e
			_filtra()
			return
	_filtro = AudioEffectLowPassFilter.new()
	_filtro.set_meta(&"fiato", true)
	_filtro.resonance = 0.4
	AudioServer.add_bus_effect(b, _filtro)
	_filtra()


func _exit_tree() -> void:
	trattenuto = 0.0
	_filtra()


func _physics_process(delta: float) -> void:
	_corsa_da = 0.0 if _p.is_running() else _corsa_da + delta
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		_lei_vicina = SensoDiLei.acceso and AcquaDiLei.distanza_lei(_p.global_position) <= vicina
	_stanco = maxf(0.0, _stanco - delta)
	var fermo := _p.is_crouching and Vector2(_p.velocity.x, _p.velocity.z).length() < velocita_fermo
	var vuole := _lei_vicina and fermo and _stanco <= 0.0 and not GameState.is_dying
	if vuole and not trattiene_ora:
		trattiene_ora = true
		_cuore = 0.0
		if _corsa_da < 3.0:
			fiato = minf(fiato, durata_corsa / durata)
		trattiene.emit()
	elif trattiene_ora and not vuole:
		trattiene_ora = false
		lascia.emit()
	if trattiene_ora:
		fiato -= delta / durata
		_batti(delta)
		Percezione.fiato(1.0 - fiato)
		if fiato <= 0.0:
			fiato = 0.0
			trattiene_ora = false
			_stanco = riprende
			SensoDiLei.rumore(_p.global_position + Vector3.UP * 0.9, SensoDiLei.FIATO, &"fiato", 0.9)
			Audio.suona(&"fiato_scappa")
			Percezione.espira()
			Vibrazione.vibra(0.3, 0.0, 0.12, "fiato")
			scappa.emit()
	else:
		fiato = minf(1.0, fiato + delta / riprende)
	var prima := trattenuto
	trattenuto = move_toward(trattenuto, 1.0 if trattiene_ora else 0.0, delta / (0.4 if trattiene_ora else 0.25))
	if trattenuto != prima:
		_filtra()


## Il cuore, dentro la testa: più il fiato finisce, più batte svelto.
func _batti(delta: float) -> void:
	_cuore -= delta
	if _cuore <= 0.0:
		_cuore = lerpf(0.52, 0.95, fiato)
		Audio.suona(&"cuore_battito", null, lerpf(0.0, -5.0, fiato))


func _filtra() -> void:
	if _filtro:
		# (in ottave: l'orecchio sente così)
		var k := trattenuto * trattenuto * (3.0 - 2.0 * trattenuto)
		_filtro.cutoff_hz = TAGLIO.x * pow(TAGLIO.y / TAGLIO.x, k)
