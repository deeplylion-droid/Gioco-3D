class_name GemellaGiacca
extends Node3D
## Tu, nello specchio: la giacca col cappuccio, nero dentro. All'inizio non ci sei. Poi ti volti, e quando torni a guardare
## ci sei: ti copia in tutto. Finché resti fermo a guardarti: allora alza una mano, e tu non l'hai alzata. Si gira, va ai
## costumi, ci passa attraverso. Le grucce suonano due volte: nello specchio, e dietro di te.
## È anche l'aiuto più grande: ti ha fatto vedere dov'è la porta.
## Se torni, è già lì: ti segue ancora, ma di spalle. Non si gira più.
## Il corpo è quello di mani ([CorpoOmbra]) e sta fuori dal nodo specchiato: uno scheletro con la scala negativa non si può.

signal passata

enum Fase { ASSENTE, ATTENDE, COPIA, MANO, SI_GIRA, VA, ANDATA, DI_SPALLE }

const FERMO := 1.6
const COPIA_MINIMO := 3.0
const MANO := 1.9
const PASSO := 1.15

var fase := Fase.ASSENTE
var _corpo: CorpoOmbra
var _t := 0.0
var _fermo := 0.0
var _non_vede := 0.0
var _passo := 0.0
var _alza := 0.0
var _da := Vector3.ZERO
var _yaw := 0.0


func _ready() -> void:
	_corpo = CorpoOmbra.new()
	_corpo.name = "Giacca"
	_corpo.solo_ombra = false
	add_child(_corpo)
	_corpo.visible = false


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0


## Lo specchio lo chiama ogni fotogramma che il giocatore è nel camerino, a lampadine accese. [param occhi_su] dice se sta
## guardando il vetro.
func passo(p: Player, occhi_su: bool, delta: float) -> void:
	_t += delta
	var zs := CameriniShow.SPECCHIO_Z
	var mio := (get_parent() as Node3D).to_local(p.global_position)
	var suo := Vector3(mio.x, 0.0, 2.0 * zs - mio.z)
	match fase:
		Fase.ASSENTE:
			# prima ti lascia vedere che non ci sei
			if occhi_su and _t > 3.0:
				_vai(Fase.ATTENDE)
		Fase.ATTENDE:
			_non_vede = 0.0 if occhi_su else _non_vede + delta
			if _non_vede > 0.35:
				_corpo.visible = true
				_vai(Fase.COPIA)
		Fase.COPIA:
			_copia(p, suo, delta)
			var piano := Vector2(p.velocity.x, p.velocity.z).length() < 0.25
			_fermo = _fermo + delta if piano and occhi_su and mio.z - zs < 3.2 else 0.0
			if _t > COPIA_MINIMO and _fermo > FERMO:
				_da = suo
				_yaw = _corpo.rotation.y
				Audio.silenzio(MANO + 0.8, -40.0)
				_vai(Fase.MANO)
		Fase.MANO:
			_alza = smoothstep(0.0, 0.9, _t)
			_posa(0.0, 0.0)
			if _t > MANO:
				_vai(Fase.SI_GIRA)
		Fase.SI_GIRA:
			_alza = 1.0 - smoothstep(0.0, 0.5, _t)
			var verso := _meta() - _da
			_corpo.rotation.y = lerp_angle(_yaw, atan2(-verso.x, -verso.z), smoothstep(0.1, 0.9, _t))
			_posa(0.0, 0.0)
			if _t > 0.9:
				_vai(Fase.VA)
		Fase.VA:
			var m := _meta()
			var d := m - _corpo.position
			d.y = 0.0
			_passo += delta * 1.7
			_corpo.position += d.normalized() * minf(PASSO * delta, d.length())
			_posa(_passo, 0.8)
			if d.length() < 0.06:
				_corpo.visible = false
				_vai(Fase.ANDATA)
				passata.emit()
		Fase.DI_SPALLE:
			_copia(p, suo, delta)
			_corpo.rotation.y = 0.0


## Il giocatore è uscito dal camerino: la prossima volta il riflesso gli dà le spalle.
func uscito() -> void:
	if fase == Fase.ANDATA:
		_corpo.visible = true
		_alza = 0.0
		_vai(Fase.DI_SPALLE)


## Quanto è vicina ai costumi (0-1): lo specchio li scosta, di là e di qua.
func scosta() -> float:
	if fase != Fase.VA:
		return 1.0 - smoothstep(0.6, 1.8, _t) if fase == Fase.ANDATA else 0.0
	return smoothstep(1.3, 0.5, _corpo.position.distance_to(_meta()))


## Oltre i costumi della stanza di là, davanti alla porta calda.
func _meta() -> Vector3:
	return Vector3(CameriniShow.VANO_X, 0.0, 2.0 * CameriniShow.SPECCHIO_Z - CameriniShow.DOVE_COSTUMI_Z - 0.75)


func _copia(p: Player, suo: Vector3, delta: float) -> void:
	_corpo.position = suo
	_corpo.rotation.y = PI - p.yaw_corpo
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	_passo += delta * v * 0.75
	_posa(_passo, clampf(v / 3.4, 0.0, 1.0))


func _posa(f: float, forza: float) -> void:
	_corpo.posa(&"cammina", f, forza)
	if _alza > 0.0:
		_corpo._ruota("braccio_S", Vector3(lerpf(8.0, 128.0, _alza), 0.0, lerpf(20.0, 4.0, _alza)))
		_corpo._ruota("avambraccio_S", Vector3(lerpf(14.0, 46.0, _alza), 0.0, 6.0))
