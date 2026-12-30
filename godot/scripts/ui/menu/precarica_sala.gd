class_name PrecaricaSala
extends Node
## La sala comincia a caricarsi appena si preme «Nuova partita», non quando finisce lo spot. Non tocca la schermata di caricamento:
## chiede le stesse risorse nel thread, tiene in mano quelle pronte (così load e load_threaded_request le trovano subito) e
## se ne va quando la sala è la scena, o se si torna al titolo.

const SCENA_SALA := "res://scenes/sala_principale.tscn"
const SCENA_CARICAMENTO := "res://scenes/ui/caricamento.tscn"
## Spento: si carica dopo lo spot, come nella 0.7.0.
static var accesa := true

var chieste: Array[String] = []
var quante := 0
var _tenute: Array[Resource] = []
var _partita := false
## Quello che si chiede quando le prime cose sono arrivate.
var _dopo: Array[String] = []


static func comincia(albero: SceneTree) -> PrecaricaSala:
	if not accesa:
		return null
	var p := albero.root.get_node_or_null(^"PrecaricaSala") as PrecaricaSala
	if p == null:
		p = PrecaricaSala.new()
		p.name = "PrecaricaSala"
		albero.root.add_child(p)
	return p


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# prima lo spot, che comincia fra un secondo, e la schermata che viene dopo; la sala un attimo più tardi, quando ci sono tutti e due.
	# Chiesti insieme, il fotogramma in cui lo spot entrava restava fermo 300 ms ad aspettare gli script della sala, e quello della schermata un secondo
	_dopo = [SCENA_SALA]
	# e gli innesti della sala, come la schermata di caricamento: con la sala già pronta lei entra subito, e quelli rimasti
	# indietro si caricherebbero dentro la sala, a schermo fermo (misurato: 8 s in più)
	for zona in Innesti.ZONE_SALA:
		for r: String in Innesti.risorse(zona):
			if not r in _dopo:
				_dopo.append(r)
	var prime := LettoreSpot.risorse()
	prime.append(SCENA_CARICAMENTO)
	_chiedi(prime)
	quante = chieste.size() + _dopo.size()


func _chiedi(quali: Array[String]) -> void:
	for r in quali:
		if Game.carica_in_thread(r, "PackedScene" if r.ends_with(".tscn") else "") == OK:
			chieste.append(r)


func quante_pronte() -> int:
	return _tenute.size()


func _process(_delta: float) -> void:
	for r in chieste.duplicate():
		var s := Game.stato_thread(r)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		chieste.erase(r)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_tenute.append(ResourceLoader.load_threaded_get(r))
	if chieste.is_empty() and not _dopo.is_empty():
		_chiedi(_dopo)
		_dopo.clear()
	var ora := get_tree().current_scene
	var dove := ora.scene_file_path if ora else ""
	_partita = _partita or dove == SCENA_CARICAMENTO
	if chieste.is_empty() and (dove == SCENA_SALA or (_partita and dove.ends_with("menu_principale.tscn"))):
		queue_free()
