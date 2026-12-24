class_name TempestaNave
extends Node
## La tempesta, una sola per tutta la nave (RegiaLuce.tempesta): il respiro della luna fra le nuvole, il lampo, la scarica.
## Qui c'è solo l'orologio. Chi disegna legge da qui, tutti lo stesso istante: Tempesta (la direzionale e il cielo della
## sala e del menu), FinestraTempesta (gli oblò), gli shader (nave_lampo, nave_lampo_dir).
## - RESPIRO: ogni 6-11 s le nuvole si aprono per 2,5-4 s; la luce sale, gira di 4° al secondo e le ombre camminano.
## - LAMPO: da 2 a 4 colpi in mezzo secondo; il tuono arriva dopo 2,9 s per chilometro.
## - SCARICA: un lampo chiesto dalla regia ([method scarica]).
## Durante il capitolo si avvicina: [member vicina] da 0 (un lampo ogni 28 s, a 5 km) a 1 (ogni 7 s, a 0,3 km). La comanda la
## squadra atmosfera (l'autoload Nave) o il regista. Con «riduci lampi» resta il respiro e un chiarore solo, lento.

signal lampo(forza: float, dir: Vector3)
signal tuono(forza: float, km: float)

const OGNI := Vector2(28.0, 7.0)          # secondi fra un lampo e l'altro, lontana e vicina
const LONTANO_KM := Vector2(5.0, 0.3)
const SECONDI_PER_KM := 2.9
const GIRA := deg_to_rad(4.0)             # la luna gira durante il respiro
## La luna sta a nord e va avanti e indietro lì (radianti, 0 = verso +Z): nella sala il cerchio della cupola cade sulla vasca
## di lei, che resta in controluce, e le ombre dei costoloni le girano intorno.
const LUNA_NORD := PI
const LUNA_ARCO := deg_to_rad(34.0)
const LUNA_ALTA := deg_to_rad(50.0)

## Quanto è vicina (0..1).
var vicina := 0.35
## Falso: niente lampi da soli (restano quelli chiesti).
var automatica := true
## Il lampo adesso (0..1 e oltre) e da dove viene (verso il fulmine).
var intensita := 0.0
var direzione := Vector3(0.4, 0.8, 0.45).normalized()
## La forma del fulmine nel cielo (0..1) e il suo seme.
var fulmine := 0.0
var seme := 0.0
## Il respiro della luna adesso (0..1) e la direzione da cui viene.
var respiro := 0.0
var luna := _verso(LUNA_NORD, LUNA_ALTA)

var _attesa := 9.0
var _t := 0.0
var _durata := 0.0
var _impulsi: Array = []                  # [inizio, picco, decadimento, azimut]
var _azimut := 0.0
var _elevazione := deg_to_rad(60.0)
var _t_respiro := 0.0
var _lungo := 3.2
var _pausa := 3.0
var _azimut_luna := LUNA_NORD - 0.35
var _verso_luna := 1.0
var _fermo := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "TempestaNave"
	process_priority = -500
	_rng.randomize()
	_nuovo_respiro()


## Il mare trattiene il fiato: tutto resta com'è finché non si richiama con false.
func ferma(si: bool) -> void:
	_fermo = si


## Un lampo adesso. [param forza] 1 di solito, 1,4 un colpo vicino; [param km] negativo: secondo [member vicina];
## [param azimut] (radianti, 0 = verso +Z) da dove, NAN a caso; [param radente]: basso sull'orizzonte, ombre lunghe.
func scarica(forza := 1.0, km := -1.0, azimut := NAN, radente := false) -> void:
	if km < 0.0:
		km = lerpf(LONTANO_KM.x, LONTANO_KM.y, vicina) * _rng.randf_range(0.7, 1.3)
	_t = 0.0
	seme = _rng.randf() * 100.0
	_azimut = _rng.randf() * TAU if is_nan(azimut) else azimut
	_elevazione = deg_to_rad(_rng.randf_range(16.0, 24.0) if radente else _rng.randf_range(48.0, 72.0))
	_impulsi.clear()
	var riduci := bool(Grafica.valore("riduci_lampi"))
	var t := 0.0
	for k in (1 if riduci else _rng.randi_range(2, 4)):
		var picco := _rng.randf_range(0.5, 1.0) * forza * (1.0 if k == 0 else _rng.randf_range(0.6, 1.1))
		_impulsi.append([t, picco, 0.35 if riduci else _rng.randf_range(0.05, 0.11), _azimut + _rng.randf_range(-0.12, 0.12)])
		t += _rng.randf_range(0.06, 0.24)
	_durata = t + 0.8
	direzione = _verso(_azimut, _elevazione)
	lampo.emit(forza, direzione)
	get_tree().create_timer(km * SECONDI_PER_KM, false).timeout.connect(
			func() -> void: tuono.emit(clampf(forza / (0.6 + km * 0.5), 0.1, 1.5), km))


## Per gli scatti e le scene: la tempesta ferma su un istante ([param i] il lampo, [param r] il respiro, 0..1).
func posa(i: float, r := 0.0, azimut := LUNA_NORD) -> void:
	automatica = false
	_fermo = true
	_impulsi.clear()
	intensita = i
	respiro = r
	fulmine = 0.0
	direzione = _verso(azimut, deg_to_rad(58.0))
	luna = _verso(azimut, LUNA_ALTA)
	_scrivi()


static func _verso(az: float, el: float) -> Vector3:
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


func _nuovo_respiro() -> void:
	_t_respiro = 0.0
	_lungo = _rng.randf_range(2.5, 4.0)
	_pausa = _rng.randf_range(3.5, 7.0)


func _process(delta: float) -> void:
	if _fermo or get_tree().paused:
		return
	var nave := get_node_or_null(^"/root/Nave")
	if nave and &"forza" in nave:
		vicina = clampf(float(nave.get(&"forza")), 0.0, 1.0)
	# il respiro: sale e scende morbido, e gira solo mentre si vede
	_t_respiro += delta
	var k := clampf(_t_respiro / _lungo, 0.0, 1.0)
	respiro = pow(sin(k * PI), 2.0) * lerpf(0.75, 1.0, vicina)
	if respiro > 0.0:
		_azimut_luna += GIRA * _verso_luna * delta
		if absf(_azimut_luna - LUNA_NORD) > LUNA_ARCO:
			_verso_luna = signf(LUNA_NORD - _azimut_luna)
	if _t_respiro > _lungo + _pausa:
		_nuovo_respiro()
	luna = _verso(_azimut_luna, LUNA_ALTA)
	if nave and nave.get(&"giu") is Vector3:
		luna = (Quaternion(Vector3.DOWN, (nave.get(&"giu") as Vector3).normalized()) * luna).normalized()
	# il lampo
	if _impulsi.is_empty():
		intensita = 0.0
		fulmine = 0.0
		if automatica:
			_attesa -= delta
			if _attesa <= 0.0:
				_attesa = lerpf(OGNI.x, OGNI.y, vicina) * _rng.randf_range(0.7, 1.3)
				scarica()
	else:
		_t += delta
		var i := 0.0
		var az := _azimut
		for p in _impulsi:
			if _t >= p[0]:
				var dt: float = _t - p[0]
				var v: float = p[1] * clampf(dt / 0.012, 0.0, 1.0) * exp(-dt / p[2])
				if v > i * 0.6:
					az = p[3]
				i += v
		intensita = i * Grafica.fattore_lampi()
		fulmine = clampf(i * 1.5, 0.0, 1.0) if _t < _durata * 0.6 else 0.0
		direzione = _verso(az + _t * 0.03, _elevazione)
		if _t > _durata:
			_impulsi.clear()
	_scrivi()


func _scrivi() -> void:
	RenderingServer.global_shader_parameter_set(&"nave_lampo", intensita)
	RenderingServer.global_shader_parameter_set(&"nave_lampo_dir", direzione)
