extends Node
## L'orchestra della nave. Un neon ronza; ronzava anche prima, però adesso tiene una nota. Una lampada più in là ne tiene
## un'altra, troppo vicina alla prima. Cerchi la musica, e non c'è: è la stanza. Figlio di Audio (Audio.orchestra).
##
## Al massimo tre cicli veri che già suonano entro 15 metri scivolano, in otto secondi, verso una nota della coda. Comanda
## Regista.tensione: 0-2 niente, 3-4 una nota, 5-6 due, 7-8 un grappolo a mezzo tono, 9-10 tutto smette (e anche i ronzii).
## Mai un ciclo nuovo, mai una melodia, mai sopra il fondo. Indietro: attiva = false.

const Spartito := preload("res://addons/audio/spartito.gd")
const RAGGIO := 15.0
## I cicli che possono intonarsi e la loro nota a tono 1 (il ronzio a 100 Hz è un sol appena crescente).
const STRUMENTI := {&"neon_ronzio_loop": 43.35, &"emergenza_ronzio_loop": 43.35, &"faro_ronzio_loop": 43.35, &"turbina_loop": NAN}
const NOTE := [43, 47, 44]          # sol, si, e il la bemolle che ci sbatte contro
const SECONDI := 8.0

var attiva := true
## Per i test: la tensione al posto di quella del Regista (NAN: la sua).
var tensione_prova := NAN
var _audio: Node
var _presi: Array = []             # [AudioLoop, nota di partenza]
var _t := 0.0


func prepara(audio: Node) -> void:
	_audio = audio


static func quante(tensione: float) -> int:
	return 0 if tensione < 3.0 or tensione >= 9.0 else (1 if tensione < 5.0 else (2 if tensione < 7.0 else 3))


func aggiorna(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var r := get_node_or_null(^"/root/Regista")
	var tens := tensione_prova if not is_nan(tensione_prova) else (float(r.get(&"tensione")) if r else 0.0)
	var voglio := quante(tens) if attiva else 0
	var o: Vector3 = _audio.ascoltatore()
	_presi = _presi.filter(func(p: Array) -> bool:
		return is_instance_valid(p[0]) and p[0].is_inside_tree() and p[0].is_suonando() and p[0].global_position.distance_to(o) < RAGGIO * 1.3)
	while _presi.size() > voglio:
		_lascia(_presi.pop_back()[0])
	if _presi.size() < voglio:
		for l: Variant in _audio._loop:
			if _presi.size() >= voglio:
				break
			if is_instance_valid(l) and l.is_inside_tree() and STRUMENTI.has(l.nome) and not is_nan(STRUMENTI[l.nome]) and l.is_suonando() \
					and l.global_position.distance_to(o) < RAGGIO and not _presi.any(func(p: Array) -> bool: return p[0] == l):
				_presi.append([l, STRUMENTI[l.nome]])
	for i in _presi.size():
		var l: AudioLoop = _presi[i][0]
		l.accorda(Spartito.tono(NOTE[i], 0) / Spartito.tono(0, 0) / pow(2.0, float(_presi[i][1]) / 12.0), 2.0, SECONDI)
	# in cima tutto smette: anche i ronzii che c'erano da sempre
	var zitti := attiva and tens >= 9.0
	for l: Variant in _audio._loop:
		if is_instance_valid(l) and STRUMENTI.has(l.nome) and l.zittito != zitti:
			l.zittito = zitti


func _lascia(l: Variant) -> void:
	if is_instance_valid(l):
		l.accorda(1.0, 0.0, SECONDI)
