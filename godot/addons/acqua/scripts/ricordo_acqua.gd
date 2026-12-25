class_name RicordoAcqua
extends Node
## L'acqua ricorda. Per un'onda sola la piscina specchia la sala com'era: accesa, con Jilly sul monumento e sei bambini
## seduti sul bordo, con un posto vuoto. La cresta attraversa la vasca e il ricordo le viene dietro; la luce di allora balla
## d'oro sui muri bui, senza una lampada accesa. L'onda dopo se lo riprende. Chi alza gli occhi non trova nessuno.
##
## COSA USARE: RicordoAcqua.passa(massa, verso)  una WaterBody e la direzione dell'onda (x, z); torna falso se non può
##             (acqua vuota, lei vicina, un ricordo già in corso). Segnale passato quando è finita.
## Una volta sola in tutto il gioco, e lo decide la regia. L'acqua non si ferma mai del tutto: ferma vuol dire lei.
## Interruttore: RicordoAcqua.attivo = false.

signal passato

const CUBO := "res://addons/acqua/textures/ricordo_piscina.png"
## m/s della cresta; quanti metri di ricordo le vengono dietro; quanto è alta (m).
const VELOCE := 2.6
const LUNGO := 9.0
const CRESTA := 0.11
const FORZA := 2.2
## La luce di allora sui muri e sui soffitti.
const ORO := Color(1.0, 0.74, 0.38)
const ORO_FORZA := 0.35

static var attivo := true

var _massa: WaterBody
var _fronte := 0.0
var _mezza := 0.0
var _verso := Vector2.DOWN


static func passa(massa: WaterBody, verso := Vector2(0, -1)) -> bool:
	if not attivo or massa == null or not massa.is_inside_tree() or massa.is_empty() or massa.has_node(^"Ricordo") \
			or LinguaAcqua.stato_adesso() != LinguaAcqua.Stato.CALMA or not ResourceLoader.exists(CUBO):
		return false
	var r := RicordoAcqua.new()
	r.name = "Ricordo"
	r._massa = massa
	r._verso = verso.normalized()
	massa.add_child(r)
	return true


func _ready() -> void:
	_mezza = absf(_verso.x) * _massa.size.x * 0.5 + absf(_verso.y) * _massa.size.y * 0.5
	_fronte = -_mezza - 1.0
	_massa.material.set_shader_parameter(&"ricordo_tex", load(CUBO))
	_scrivi()


func _process(delta: float) -> void:
	# lei arriva: il ricordo si spegne subito, l'acqua è sua
	var via := LinguaAcqua.stato_adesso() != LinguaAcqua.Stato.CALMA
	_fronte += VELOCE * delta * (4.0 if via else 1.0)
	if _fronte - LUNGO > _mezza + 1.5 or _massa.is_empty():
		_spegni()
		passato.emit()
		queue_free()
		return
	_scrivi()


## Quanta vasca ricorda adesso (0-1): la luce sui muri viene da lì.
func quanta() -> float:
	return clampf((minf(_fronte, _mezza) - maxf(_fronte - LUNGO, -_mezza)) / (2.0 * _mezza), 0.0, 1.0)


func _scrivi() -> void:
	var m := _massa.material
	m.set_shader_parameter(&"ricordo_onda", Vector4(_verso.x, _verso.y, _fronte - LUNGO, _fronte))
	m.set_shader_parameter(&"ricordo", FORZA)
	# la cresta nasce e muore ai bordi, non sbuca dal muro già alta
	m.set_shader_parameter(&"ricordo_cresta", CRESTA * smoothstep(-_mezza - 1.0, -_mezza + 1.0, _fronte))
	_massa.luce_ricordo = ORO * (ORO_FORZA * quanta())


func _spegni() -> void:
	if is_instance_valid(_massa) and _massa.material:
		_massa.material.set_shader_parameter(&"ricordo", 0.0)
		_massa.material.set_shader_parameter(&"ricordo_cresta", 0.0)
		_massa.luce_ricordo = Color(0, 0, 0)


func _exit_tree() -> void:
	_spegni()
