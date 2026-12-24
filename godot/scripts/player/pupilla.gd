class_name Pupilla
extends RefCounted
## La luce che ferisce gli occhi. Non è «l'occhio che si abitua al buio» (bocciato): è il contrario, non si va mai SOPRA
## l'esposizione della zona. L'esposizione la scrive solo RegiaLuce, che la moltiplica per [method fattore]; finché
## RegiaLuce non c'è, lo fa Grafica.
##
##   Pupilla.ferisci(1.1)                     dopo un lampo: -1,1 EV per 0,35 s, poi torna in un paio di secondi
##   Pupilla.abbaglia(faro.global_position, 1.0)   il faro dello show negli occhi: si richiama finché dura; forza 0: via
##   Pupilla.fattore()                        da moltiplicare all'esposizione, da 0,2 a 1. Mai di più
##   Pupilla.fissa(0.4)                       lo scrive Percezione: guardare la luce di lei costa il resto

const FERMO := 0.35
const COSTANTE := 1.1

static var _ferita := 0.0
static var _eta := 99.0
static var _fissa := 0.0
static var _abbaglio := 0.0


static func ferisci(ev: float) -> void:
	if bool(Grafica.valore("riduci_lampi")):
		return
	_ferita = clampf(maxf(ev, _adesso()), 0.0, 2.0)
	_eta = 0.0


static func abbaglia(dove: Vector3, forza: float) -> void:
	var cam := Vista.camera()
	if cam == null or forza <= 0.0:
		_abbaglio = 0.0
		Lente.abbaglio(Vector2(0.5, 0.5), 0.0, Color.WHITE, 0.4)
		return
	# (di lato abbaglia meno, alle spalle niente)
	var verso := cam.global_position.direction_to(dove).dot(-cam.global_basis.z)
	var k := forza * smoothstep(0.35, 0.95, verso)
	_abbaglio = k * 0.6
	Lente.abbaglio(Percezione.sullo_schermo(dove, cam), k)


static func fissa(ev: float) -> void:
	_fissa = clampf(ev, 0.0, 0.4)


static func fattore() -> float:
	return pow(2.0, -minf(_adesso() + _fissa + _abbaglio, 2.3))


static func azzera() -> void:
	_ferita = 0.0
	_fissa = 0.0
	_abbaglio = 0.0
	_eta = 99.0


## Un passo del tempo (Percezione).
static func passo(delta: float) -> void:
	_eta += delta


static func _adesso() -> float:
	return _ferita * exp(-maxf(_eta - FERMO, 0.0) / COSTANTE) * (1.0 if _eta < 12.0 else 0.0)
