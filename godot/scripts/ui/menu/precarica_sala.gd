class_name PrecaricaSala
extends Node
## La sala si carica mentre si guarda il titolo, nel thread, e non da quando si preme «Nuova partita» o «Continua». Non tocca la schermata di
## caricamento: chiede le stesse risorse, tiene in mano quelle pronte (così load e load_threaded_request le trovano subito) e se ne va quando
## la sala è la scena. Tre momenti:
## - il titolo, [constant TITOLO] secondi dopo che è comparso (o quando si preme, se si preme prima): solo file, il titolo non rallenta;
## - fra il titolo e lo spot, a schermo nero ([method a_schermo_nero]): si apre [OcchioVuoto] e la sala si istanzia una volta e si butta. Al
##   motore basta per mettere in coda le sue pipeline, che i thread preparano durante lo spot invece che dietro la schermata di caricamento;
## - durante lo spot: i campioni del riscaldamento, uno per volta, senza disegnare niente.

const SCENA_SALA := "res://scenes/sala_principale.tscn"
const SCENA_CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const VIDEO_CARICAMENTO := "res://assets/ui/caricamento/jilly_caricamento.ogv"
## Le altre schermate che si aprono dal titolo: lette prima della sala, si aprono subito anche mentre lei si carica.
const SCHERMATE: Array[String] = ["res://addons/grafica/menu_opzioni.tscn", "res://scenes/ui/comandi.tscn"]
## Quanto si lascia in pace il titolo che compare (s). Poco: chi preme «Continua» appena lo vede non ha lo spot davanti.
const TITOLO := 1.5
## Quanti file insieme mentre si guarda il titolo. Premuto un pulsante, tutti.
const POCHI := 4
## Spento: si carica dopo lo spot, come nella 0.7.0.
static var accesa := true
## Nelle prove lanciate con --script dal titolo non parte: chi chiude la prova coi caricamenti a metà fa fermare il motore.
static var anche_nelle_prove := false

var chieste: Array[String] = []
var quante := 0
## Lo spot e la schermata di caricamento, e quello che si chiede quando sono arrivati.
var _prime: Array[String] = []
var _dopo: Array[String] = []
## I campioni degli shader. Il motore traduce uno shader sul filo principale: letti tutti insieme il titolo si fermava 150 ms, uno per volta no.
var _campioni_da_leggere: Array[String] = []
var _campioni_chiesti: Array[String] = []
var _script_chiesti := false
var _lontane_chieste := false
var _fretta := false
var _fra := 0.0
var _tenute: Array[Resource] = []
var _partita := false
var _fonti: Array[Callable] = []
var _campioni: Array[Material] = []
var _mondo: SubViewport
var _segno := -1
var _posato := 0


## Comincia fra [param fra] secondi, o subito: chi chiama di nuovo può solo anticipare.
static func comincia(albero: SceneTree, fra := 0.0) -> PrecaricaSala:
	if not accesa or (fra > 0.0 and Game.is_automated() and not anche_nelle_prove):
		return null
	var p := albero.root.get_node_or_null(^"PrecaricaSala") as PrecaricaSala
	if p == null or p.is_queued_for_deletion():
		p = PrecaricaSala.new()
		p.name = "PrecaricaSala"
		albero.root.add_child.call_deferred(p)
		p._fra = fra
	else:
		p._fra = minf(p._fra, fra)
	p._fretta = p._fretta or fra <= 0.0
	return p


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_campioni_da_leggere = RiscaldamentoShader.file_dei_campioni(not _fretta)
	# la sala e i suoi innesti, come la schermata di caricamento: con la sala già pronta lei entra subito, e quelli rimasti indietro si
	# caricherebbero dentro la sala, a schermo fermo (misurato: 8 s in più). In fondo i file che la sala legge entrando
	var tutte: Array[String] = [SCENA_SALA, RiscaldamentoShader.LANCIA, RiscaldamentoShader.MODELLO_LEI]
	for zona in Innesti.ZONE_SALA:
		for r: String in Innesti.risorse(zona):
			tutte.append(r)
	var gi := DatiGI._servono()
	for f in AnticipoElenco.FILE:
		if gi or not f.contains("/gi/"):
			tutte.append(f)
	for r in tutte:
		if not r in _dopo and ResourceLoader.exists(r):
			_dopo.append(r)
	quante = _dopo.size() + _campioni_da_leggere.size()


func quante_pronte() -> int:
	return _tenute.size()


## Non manca più niente da leggere.
func pronta() -> bool:
	return not _prime.is_empty() and _dopo.is_empty() and _campioni_da_leggere.is_empty() and chieste.is_empty()


func _process(delta: float) -> void:
	if _fra > 0.0:
		_fra -= delta
		return
	_raccogli()
	if _prime.is_empty():
		# prima lo spot, che può cominciare fra un secondo, e la schermata che viene dopo; il resto quando ci sono tutti e due. Chiesti insieme,
		# il fotogramma in cui lo spot entrava restava fermo 300 ms ad aspettare gli script della sala, e quello della schermata un secondo
		_prime = LettoreSpot.risorse()
		_prime.append_array([SCENA_CARICAMENTO, VIDEO_CARICAMENTO])
		_prime.append_array(SCHERMATE)
		_chiedi(_prime)
		quante += _prime.size()
	elif not _prime.any(func(r: String) -> bool: return r in chieste):
		if not _script_chiesti:
			_script_chiesti = true
			Game.prepara_gli_script(_campioni_da_leggere + _dopo)
		# (pochi file per volta finché si guarda il titolo; premuto un pulsante, tutti, e gli shader arrivano coi file che li usano)
		if _fretta and not _campioni_da_leggere.is_empty():
			var insieme := RiscaldamentoShader.file_dei_campioni()
			_campioni_da_leggere = _campioni_da_leggere.filter(func(f: String) -> bool: return f in insieme)
		while not _campioni_da_leggere.is_empty() and (_fretta or _campioni_chiesti.is_empty()):
			_campioni_chiesti.append(_campioni_da_leggere.pop_front())
			_chiedi([_campioni_chiesti.back()])
		while not _dopo.is_empty() and (_fretta or chieste.size() < POCHI):
			_chiedi([_dopo.pop_front()])
	if not _lontane_chieste and not _fretta and pronta():
		# (chi resta al titolo le trova pronte tutte e due, la sala e le zone lontane)
		_lontane_chieste = true
		ZoneLontane.prepara()
	_scalda()
	var ora := get_tree().current_scene
	var dove := ora.scene_file_path if ora else ""
	_partita = _partita or dove == SCENA_CARICAMENTO
	_fretta = _fretta or _partita
	if pronta() and (dove == SCENA_SALA or (_partita and dove.ends_with("menu_principale.tscn"))):
		queue_free()


func _chiedi(quali: Array) -> void:
	for r: String in quali:
		if Game.carica_in_thread(r, "PackedScene" if r.ends_with(".tscn") else "") == OK:
			chieste.append(r)


## Mette da parte i caricamenti finiti.
func _raccogli() -> void:
	for r in chieste.duplicate():
		var s := Game.stato_thread(r)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		chieste.erase(r)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_tenute.append(ResourceLoader.load_threaded_get(r))
	_campioni_chiesti = _campioni_chiesti.filter(func(r: String) -> bool: return r in chieste)


## Aspetta, a fotogrammi, lo spot e le schermate: aperte con load() mentre un thread le legge ci si può fermare per sempre
## ([method RiscaldamentoShader.file_dei_campioni]).
func aspetta_le_prime() -> void:
	while is_inside_tree() and (_prime.is_empty() or _prime.any(func(r: String) -> bool: return r in chieste)):
		await get_tree().process_frame


## Fra il titolo e lo spot, a schermo nero: mezzo secondo di lavoro che lì non si vede. La sala solo se è già letta.
func a_schermo_nero() -> void:
	await aspetta_le_prime()
	if DisplayServer.get_name() == "headless" or not is_inside_tree() or _mondo != null:
		return
	OcchioVuoto.apri(get_tree())
	_raccogli()
	_fonti = RiscaldamentoShader._fonti()
	_mondo = SubViewport.new()
	_mondo.size = Vector2i(2, 2)
	_mondo.own_world_3d = true
	_mondo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mondo)
	var copia: Node
	for r in _tenute:
		if r.resource_path == SCENA_SALA:
			copia = (r as PackedScene).instantiate()
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			break
	if copia:
		copia.free()


## Durante lo spot: un campione per volta su una sfera che nessuno disegna, e il prossimo quando i thread hanno finito.
func _scalda() -> void:
	if _segno >= 0:
		if not WorkerThreadPool.is_task_completed(_segno):
			return
		WorkerThreadPool.wait_for_task_completion(_segno)
		_segno = -1
	if _mondo == null or get_tree().current_scene == null or _partita:
		return
	if _posato > 0:
		# (il motore la conta nel fotogramma dopo)
		_posato -= 1
		if _posato == 0:
			_segno = WorkerThreadPool.add_task(RiscaldamentoShader._niente, true, "PrecaricaSala: segno")
		return
	for n in _mondo.get_children():
		n.queue_free()
	if _campioni.is_empty():
		# (un file per volta, e solo quando sono stati letti tutti: chi preme appena vede il titolo li trova ancora sul disco)
		if not _fonti.is_empty() and _campioni_da_leggere.is_empty() and _campioni_chiesti.is_empty():
			_campioni.append_array(_fonti.pop_front().call())
		return
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	(mi.mesh as SphereMesh).radial_segments = 8
	(mi.mesh as SphereMesh).rings = 4
	mi.material_override = _campioni.pop_front()
	RiscaldamentoShader._tenuti.append(mi.material_override)
	_mondo.add_child(mi)
	_posato = 2


func _exit_tree() -> void:
	if _segno >= 0 and WorkerThreadPool.is_task_completed(_segno):
		WorkerThreadPool.wait_for_task_completion(_segno)
	_segno = -1
