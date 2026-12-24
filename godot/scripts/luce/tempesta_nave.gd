class_name TempestaNave
extends Node
## La luce della tempesta, una sola per tutta la nave (RegiaLuce.tempesta): il respiro della luna fra le nuvole, e il lampo
## della nave (l'autoload Nave decide quando cade, quanto è vicino, e fa partire il tuono). Chi disegna legge da qui, tutti lo
## stesso istante: Tempesta (la direzionale e il cielo della sala e del menu), FinestraTempesta (gli oblò).
## - RESPIRO: ogni 6-11 s le nuvole si aprono per 2,5-4 s; la luce sale, gira di 4° al secondo e le ombre camminano.
## - LAMPO: da solo ogni 28 s che scendono a 7 (Nave.forza), o chiesto dalla regia ([method scarica]).
## Con «riduci lampi» resta il respiro e un chiarore solo, lento.

signal lampo(forza: float, dir: Vector3)
signal tuono(forza: float, km: float)

const LONTANO_KM := Vector2(5.0, 0.3)
const GIRA := deg_to_rad(4.0)             # la luna gira durante il respiro
## La luna sta a nord e va avanti e indietro lì (radianti, 0 = verso +Z): nella sala il cerchio della cupola cade sulla vasca
## di lei, che resta in controluce, e le ombre dei costoloni le girano intorno.
const LUNA_NORD := PI
const LUNA_ARCO := deg_to_rad(34.0)
const LUNA_ALTA := deg_to_rad(50.0)

## Falso: niente lampi da soli (restano quelli chiesti).
var automatica := true:
	set(v):
		automatica = v
		Nave.fulmini_da_soli = v
## Il lampo adesso (0..1 e oltre) e da dove viene (verso il fulmine).
var intensita := 0.0
var direzione := Vector3(0.4, 0.8, 0.45).normalized()
## La forma del fulmine nel cielo (0..1) e il suo seme.
var fulmine := 0.0
var seme := 0.0
## Il respiro della luna adesso (0..1) e la direzione da cui viene.
var respiro := 0.0
var luna := _verso(LUNA_NORD, LUNA_ALTA)

var _t_respiro := 0.0
var _lungo := 3.2
var _pausa := 3.0
var _azimut_luna := LUNA_NORD - 0.35
var _verso_luna := 1.0
var _fermo := false
var _posa := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "TempestaNave"
	process_priority = -500      # dopo Nave, prima di chi disegna
	_rng.randomize()
	_nuovo_respiro()
	automatica = automatica
	Nave.lampo.connect(func(forza: float, dir: Vector3) -> void:
		seme = _rng.randf() * 100.0
		lampo.emit(forza, dir))
	Nave.tuono.connect(func(forza: float, km: float) -> void: tuono.emit(forza, km))


## Il mare trattiene il fiato: la luna resta com'è finché non si richiama con false.
func ferma(si: bool) -> void:
	_fermo = si
	_posa = _posa and si


## Un lampo adesso. [param forza] 1 di solito, 1,4 un colpo vicino; [param km] negativo: secondo la tempesta;
## [param azimut] (radianti, 0 = verso +Z) da dove, NAN a caso; [param radente]: basso sull'orizzonte, entra dagli oblò.
func scarica(forza := 1.0, km := -1.0, azimut := NAN, radente := false) -> void:
	if km < 0.0:
		km = lerpf(LONTANO_KM.x, LONTANO_KM.y, Nave.forza) * _rng.randf_range(0.7, 1.3)
	Nave.fulmine(forza, km, radente, azimut)


## Per gli scatti e le scene: la tempesta ferma su un istante ([param i] il lampo, [param r] il respiro, 0..1).
func posa(i: float, r := 0.0, azimut := LUNA_NORD) -> void:
	automatica = false
	_fermo = true
	_posa = true
	intensita = i
	respiro = r
	fulmine = 0.0
	direzione = _verso(azimut, deg_to_rad(58.0))
	luna = _verso(azimut, LUNA_ALTA)
	Nave.segna_lampo(intensita, direzione)


static func _verso(az: float, el: float) -> Vector3:
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


func _nuovo_respiro() -> void:
	_t_respiro = 0.0
	_lungo = _rng.randf_range(2.5, 4.0)
	_pausa = _rng.randf_range(3.5, 7.0)


func _process(delta: float) -> void:
	if _posa:
		Nave.segna_lampo(intensita, direzione)
		return
	intensita = Nave.lampo_adesso
	direzione = Nave.lampo_verso
	fulmine = clampf(intensita * 1.5, 0.0, 1.0) if intensita > 0.12 else 0.0
	if _fermo or get_tree().paused:
		return
	# il respiro: sale e scende morbido, e gira solo mentre si vede; col mare fermo si ferma anche lui
	delta *= Nave.ritmo
	_t_respiro += delta
	var k := clampf(_t_respiro / _lungo, 0.0, 1.0)
	respiro = pow(sin(k * PI), 2.0) * lerpf(0.75, 1.0, Nave.forza)
	if respiro > 0.0:
		_azimut_luna += GIRA * _verso_luna * delta
		if absf(_azimut_luna - LUNA_NORD) > LUNA_ARCO:
			_verso_luna = signf(LUNA_NORD - _azimut_luna)
	if _t_respiro > _lungo + _pausa:
		_nuovo_respiro()
	luna = _verso(_azimut_luna, LUNA_ALTA)
	if Nave.giu != Vector3.DOWN and Nave.giu.length_squared() > 0.5:
		luna = (Quaternion(Vector3.DOWN, Nave.giu.normalized()) * luna).normalized()
