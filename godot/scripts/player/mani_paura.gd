class_name PauraMani
extends Node
## Le mani raccontano la paura (0.8.0). Poco, e mai la camera: tremano dopo una presa e passano piano; si stringono sulla
## lancia quando lei canta, un dito per volta; mollano per un attimo quando si spegne la luce, poi afferrano più forte.
## Con «meno movimento» le mani stanno ferme.

static var attiva := true

## Quanto dura il tremito dopo che ti ha preso (s).
const DOPO_PRESA := 20.0
## Dopo quanti secondi di canto vicino la sinistra va all'orecchio (una volta sola nella partita), e quanto ci resta.
const ORECCHIO_DOPO := 7.0
const ORECCHIO_TIENE := 2.6
const VICINO := 0.40
const STORIA := preload("res://scripts/game/stato_storia.gd")

var corpo: Corpo
## 0-1: quanto le dita stringono la lancia.
var stretta := 0.0
## 0-1: il tremito che resta, oltre a [member Corpo.paura].
var resto := 0.0

var _durata := 1.0
var _onda := -1.0
var _molla := -1.0
var _canta := false
var _guarda := 0.0
var _lanterna: LanternaViva
var _buio := 0.0
var _vita := 0.0
var _ascolta := 0.0
var _orecchio := -1.0


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 42


func _ready() -> void:
	add_to_group(&"persist")
	GameState.luci_cambiate.connect(func(fase: GameState.Luci) -> void:
		# (non quando il buio arriva da un salvataggio)
		if fase == GameState.Luci.BLACKOUT and _vita > 2.0:
			_buio = 12.0
			si_spegne()
			spavento(0.6, 16.0))


func save_state() -> Dictionary:
	return {"orecchio": STORIA.mano_orecchio}


func load_state(d: Dictionary) -> void:
	STORIA.mano_orecchio = STORIA.mano_orecchio or bool(d.get("orecchio", false))


func quieto() -> bool:
	return not attiva or bool(Preferenze.valore(&"meno_movimento"))


## Uno spavento: [param forza] 0-1, che passa in [param durata] secondi.
func spavento(forza: float, durata: float) -> void:
	if quieto() or forza < resto:
		return
	resto = clampf(forza, 0.0, 1.0)
	_durata = maxf(durata, 0.1) / resto


## Si spegne la luce: la sinistra lascia il muro, le dita della destra si aprono e riprendono la lancia.
func si_spegne() -> void:
	if quieto() or not Corpo.attivo or corpo.player == null or not corpo.player.input_enabled:
		return
	_molla = 0.0
	if corpo.strada._attaccata:
		corpo.strada._stacca(0.22)
	spavento(0.45, 7.0)


func _process(dt: float) -> void:
	if corpo.player == null:
		return
	_vita += dt
	_buio = maxf(0.0, _buio - dt)
	_all_orecchio(dt)
	if LanternaViva.attuale != _lanterna and is_instance_valid(LanternaViva.attuale):
		_lanterna = LanternaViva.attuale
		if not _lanterna.spenta_da_lei.is_connected(si_spegne):
			_lanterna.spenta_da_lei.connect(si_spegne)
	_guarda -= dt
	if _guarda <= 0.0:
		_guarda = 0.2
		var ora := _la_senti()
		if ora and not _canta:
			_onda = 0.0
		_canta = ora
	if quieto():
		resto = 0.0
		stretta = 0.0
		_onda = -1.0
		_molla = -1.0
		_dita()
		return
	resto = maxf(0.0, resto - dt / _durata)
	var meta := maxf(0.55 + 0.45 * Lei.vicinanza if _canta else 0.0, 1.0 if _molla > 0.30 or _buio > 0.0 and _molla < 0.0 else 0.0)
	stretta = move_toward(stretta, meta, dt / (0.7 if meta > stretta else 2.5))
	if _onda >= 0.0:
		_onda += dt / 0.9
		if _onda > 1.0:
			_onda = -1.0
	if _molla >= 0.0:
		_molla += dt
		if _molla > 2.6:
			_molla = -1.0
	_dita()


## Il canto è troppo vicino: la sinistra sale e copre l'orecchio. Si vede passare e poi solo il polso, al bordo.
func _all_orecchio(dt: float) -> void:
	var p := corpo.player
	var g := corpo.mano(Corpo.SINISTRA)
	var tranquillo := p.input_enabled and p.is_on_floor() and Vector2(p.velocity.x, p.velocity.z).length() < 1.6 and not (corpo.pack and corpo.pack.is_spraying)
	if _orecchio >= 0.0:
		_orecchio += dt
		if _orecchio > ORECCHIO_TIENE or not tranquillo or g.libera():
			_orecchio = -1.0
			g.lascia(0.6)
		return
	if STORIA.mano_orecchio or not attiva or not Corpo.attivo:
		return
	_ascolta = clampf(_ascolta + (dt if _canta and _quanto_vicina() > VICINO else -dt * 0.5), 0.0, ORECCHIO_DOPO)
	if _ascolta >= ORECCHIO_DOPO and tranquillo and g.libera() and not corpo.gesti.in_corso and corpo._ozio_fase < 0.0 and not p.is_on_ladder():
		STORIA.mano_orecchio = true
		_orecchio = 0.0
		g.vai(Transform3D(Corpo.base_mano(Vector3(0.10, 0.58, 0.80), Vector3(-0.97, 0.20, -0.02)), Vector3(-0.160, -0.120, -0.105)), &"appoggio", 0.95, true, Vector3(0.06, 0.02, -0.20))
		g.occupa_davanti = false


func _quanto_vicina() -> float:
	var v := Lei.vicinanza
	for a in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
		if a is AcquaDiLei:
			v = maxf(v, (a as AcquaDiLei).vicinanza)
	return v


## Lei canta, abbastanza vicina da sentirla sulla pelle.
func _la_senti() -> bool:
	for a in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
		if a is AcquaDiLei and (a as AcquaDiLei).fase_canto == &"arriva":
			return true
	return Lei.segno() == &"arriva"


## Quanto la lancia cede in basso adesso (m): la presa molla per un terzo di secondo.
func cede() -> float:
	if _molla < 0.0 or _molla > 0.55:
		return 0.0
	return 0.030 * sin(PI * clampf(_molla / 0.55, 0.0, 1.0))


func _dita() -> void:
	var b := corpo.braccia[Corpo.DESTRA]
	var tiene := corpo.guide[Corpo.DESTRA].libera() and corpo.guide[Corpo.DESTRA]._tiene_lancia()
	for k in 5:
		var d := 0.0
		if tiene:
			d = 5.0 * stretta
			if _onda >= 0.0:
				# si riassestano uno per volta, dal mignolo all'indice
				var q := clampf(_onda * 2.2 - (4 - k) * 0.24, 0.0, 1.0)
				d -= 13.0 * sin(PI * q)
			if _molla >= 0.0 and _molla < 0.42:
				d -= 20.0 * sin(PI * _molla / 0.42)
		b.stringe[k] = d
