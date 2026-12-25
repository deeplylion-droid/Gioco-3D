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
const LUNGO := 14.0
const CRESTA := 0.11
const FORZA := 1.0
## La luce di allora sui muri e sui soffitti.
const ORO := Color(1.0, 0.52, 0.2)
const ORO_FORZA := 1.3
## La luce vera che sale dal pelo: arriva dove le vene non arrivano (energia, portata in m).
const LUCE := 7.0
const LUCE_PORTATA := 18.0
## Fra la fine della festa e la risata (s): attaccata sembrerebbe ancora parte del ricordo.
const VUOTO := 0.4

static var attivo := true

var _massa: WaterBody
var _fronte := 0.0
var _mezza := 0.0
var _verso := Vector2.DOWN
var _luce: OmniLight3D
var _festa: AudioLoop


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
	_luce = OmniLight3D.new()
	_luce.light_color = ORO
	_luce.omni_range = LUCE_PORTATA
	_luce.omni_attenuation = 1.1
	_luce.shadow_enabled = false
	_luce.light_specular = 0.2
	_luce.light_energy = 0.0
	add_child(_luce)
	# la festa si sente da sotto il pelo, dal pezzo di vasca che ricorda (è già ovattata nel file)
	_festa = Audio.crea_loop(&"ricordo_festa_loop", _luce)
	_scrivi()


## Vero se è finito prima perché arriva lei: la risata allora non si sente.
var interrotto := false


func _process(delta: float) -> void:
	# lei arriva: il ricordo si spegne subito, l'acqua è sua
	var via := LinguaAcqua.stato_adesso() != LinguaAcqua.Stato.CALMA
	interrotto = interrotto or via
	_fronte += VELOCE * delta * (4.0 if via else 1.0)
	if _fronte - LUNGO > _mezza + 1.5 or _massa.is_empty():
		_spegni()
		if not interrotto:
			_ride(get_viewport().get_camera_3d())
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
	# in mezzo al pezzo di vasca che ricorda, poco sopra il pelo
	var meta := (minf(_fronte, _mezza) + maxf(_fronte - LUNGO, -_mezza)) * 0.5
	var c := _massa.global_position
	_luce.global_position = Vector3(c.x + _verso.x * meta, _massa.level + 0.9, c.z + _verso.y * meta)
	_luce.light_energy = LUCE * quanta()
	if _festa:
		_festa.volume = quanta()


## La festa è finita e uno ride: fuori dall'acqua, alle spalle di chi guarda, all'altezza di un bambino.
static func _ride(cam: Camera3D) -> void:
	if cam == null:
		return
	await cam.get_tree().create_timer(VUOTO, false).timeout
	if is_instance_valid(cam) and cam.is_inside_tree() and LinguaAcqua.stato_adesso() == LinguaAcqua.Stato.CALMA:
		var dietro := Vector3(cam.global_basis.z.x, 0.0, cam.global_basis.z.z).normalized()
		Audio.suona(&"ricordo_risata", cam.global_position + dietro * 1.6 + Vector3.DOWN * 0.5)


func _spegni() -> void:
	if is_instance_valid(_massa) and _massa.material:
		_massa.material.set_shader_parameter(&"ricordo", 0.0)
		_massa.material.set_shader_parameter(&"ricordo_cresta", 0.0)
		_massa.luce_ricordo = Color(0, 0, 0)


func _exit_tree() -> void:
	_spegni()
