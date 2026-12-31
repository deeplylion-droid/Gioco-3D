class_name QualitaAutomatica
extends Node
## La qualità scelta in automatico (ritocco "qualità" dell'utente del 4 novembre, scelta A; regola del coordinatore del 25 dicembre:
## l'autore vuole più grafica possibile). La prima volta che si entra nella sala, dietro lo schermo ancora nero del caricamento, una
## prova di pochi secondi misura la stanza vera e sceglie il preset più bello che ci sta. Si rifà una volta per chi arriva dalla 0.8
## (Grafica.VERSIONE 6). Nelle opzioni si legge «scelto in automatico: …»; una scelta a mano resta del giocatore.
## - Si parte da "alto": se non è fluido, "medio". È la regola della 0.6.1, tornata dopo la 0.8.2: lì chi non ce la faceva restava su "alto" a
##   0,67 di risoluzione e 40 fotogrammi al secondo, e in sala e in torre erano molti meno.
## - "Ultra" si prova solo se con "alto" avanza più di metà del tempo: cambia l'antialiasing, e per una prova il motore rifà tutte le pipeline.
## - Mai sotto "medio": nebbia e luci restano come sono; il "basso" resta una scelta a mano, o l'avvio sicuro.
## - Se a chi giocava già cambia il preset, lo dicono le opzioni («scelto in automatico: …»), come sempre: niente avvisi sullo schermo.
## - Fluido: la scheda video e il processore insieme disegnano un fotogramma in al più [constant COSTO_MS]. Non i fotogrammi al secondo, che
##   con la sincronia verticale si fermano a 60 anche quando la scheda è al limite.
## - Si misura dagli occhi del giocatore (il corridoio del risveglio, coi suoi muri fitti) e dove la sala pesa di più ([constant PUNTI]): quale dei
##   due costi di più dipende dalla scheda. Conta il peggiore. Torre, pompe e condotte costano meno.
## - Il giocatore intanto è fermo (input spento), e alla fine lo schermo si schiarisce come sempre.

## I punti pesanti della sala: [occhi, punto guardato]. Li guarda una camera che conosce solo il motore: per gli script quella del giocatore
## non cambia, e nessuno si accorge della prova.
const PUNTI := {"res://scenes/sala_principale.tscn": [
	[Vector3(2.0, 1.55, -11.0), Vector3(-1.0, -1.6, 1.5)],      # la piscina a onde, dalla spiaggia
	[Vector3(7.6, 1.7, -8.6), Vector3(13.5, 3.2, -17.5)],       # la base della torre
]}
## Mediana massima di quanto costa un fotogramma (ms), nel punto che costa di più: i 16,7 dei 60 al secondo, con un margine.
const COSTO_MS := 14.5
## In una scena senza punti si misura dove si trova il giocatore, che può essere una stanza leggera.
const COSTO_QUI_MS := 11.0
## Se con "alto" se ne usa meno di così, vale la pena di provare "ultra".
const AVANZA := 0.5
## Se il driver non dà il tempo della scheda video: mediana massima del fotogramma intero (ms). Con la sincronia a 60 Hz un fotogramma perso
## porta a 33 ms.
const SOGLIA_MS := 20.0
## Per ogni preset e ogni punto: il tempo per assestarsi (pipeline, ombre, nebbia) e quello delle misure (s).
const ASSESTAMENTO := 0.5
const MISURA := 0.6
## Massimo in tutto (s): poi si tiene l'ultimo preset fluido.
const MASSIMO := 6.0
## Quanto si aspettano in tutto, prima di misurare, le versioni svelte degli shader (s; solo la prima volta che il gioco parte su un PC).
const ATTESA_SVELTE := 4.0

## Gli esiti delle misure, per i test: [[preset, ms scheda, ms processore, ms fotogramma, fluido], ...], uno per punto.
var esiti: Array = []
## Solo per i test: sostituisce la misura (preset -> fluido).
var misura_finta: Callable
signal finita(preset: String)

var _frame_assestamento := 0
## Falso: alla fine lo schermo non lo schiarisce lei, ma chi l'ha avviata (la schermata di caricamento ancora davanti).
var schiarisce := true
var _camera := RID()
var _attesa_svelte := ATTESA_SVELTE


## La prova va fatta adesso? (primo avvio, nessuna scelta a mano; mai nei test automatici, che la avviano da soli)
static func da_fare() -> bool:
	return not bool(Grafica.valore("qualita_provata")) and (not Game.is_automated() or forza_nei_test)


## Solo per i test (tests/test_primo_ingresso.gd): la prova si fa anche con --script, dalla schermata di caricamento vera,
## e la misura è [member misura_finta_test] (preset -> fluido) se c'è.
static var forza_nei_test := false
## Solo per i test: si guardano tutti i punti anche quando il primo costa già troppo.
static var tutti_i_punti := false


## La prova della qualità è in corso adesso (lo schermo resta nero finché non finisce)?
static func in_corso(albero: SceneTree) -> bool:
	var q := albero.root.get_node_or_null(^"QualitaAutomatica")
	return q != null and not q.is_queued_for_deletion()
static var misura_finta_test: Callable


## Avvia la prova sull'albero (resta fra un cambio di scena e l'altro) e poi schiarisce lo schermo dopo
## [param frame_di_assestamento] fotogrammi, come il caricamento.
static func avvia(albero: SceneTree, frame_di_assestamento := 0) -> QualitaAutomatica:
	var q := QualitaAutomatica.new()
	q.name = "QualitaAutomatica"
	q._frame_assestamento = frame_di_assestamento
	if misura_finta_test.is_valid():
		q.misura_finta = misura_finta_test
	albero.root.add_child(q)
	return q


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_prova.call_deferred()


func _prova() -> void:
	var inizio := Time.get_ticks_msec()
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var giocatore_fermato := await _ferma_giocatore()
	Grafica.prova_automatica = true
	var scelto := "medio"
	var usato := await _misura("alto", rid)
	if usato <= 1.0:
		scelto = "alto"
		if usato <= AVANZA and Time.get_ticks_msec() - inizio < MASSIMO * 1000.0 and await _misura("ultra", rid) <= 1.0:
			scelto = "ultra"
	if String(Grafica.valore("preset")) != scelto:
		Grafica.applica_preset(scelto)
	Grafica.valori["qualita_provata"] = true
	Grafica.valori["scelta_automatica"] = scelto
	Grafica.prova_automatica = false
	Grafica.salva()
	RenderingServer.viewport_set_measure_render_time(rid, false)
	print("Qualità automatica: %s (%s)" % [scelto, str(esiti)])
	if giocatore_fermato and is_instance_valid(GameState.player) and not GameState.player.input_enabled:
		GameState.player.input_enabled = true
	if schiarisce and Dissolvenza.presente(get_tree()):
		Dissolvenza.di(get_tree()).schiarisci(1.6, _frame_assestamento)
	finita.emit(scelto)
	queue_free()


## Prova [param preset]: quanta parte del tempo di un fotogramma usa ([method usato_di]), nel punto che costa di più.
func _misura(preset: String, rid: RID) -> float:
	Grafica.applica_preset(preset)
	if misura_finta.is_valid():
		await get_tree().process_frame
		var f: bool = misura_finta.call(preset)
		esiti.append([preset, 0.0, 0.0, 0.0, f])
		return 0.0 if f else INF
	var ora := get_tree().current_scene
	var punti: Array = PUNTI.get(ora.scene_file_path if ora else "", [])
	if punti.is_empty():
		return await _misura_qui(preset, rid, COSTO_QUI_MS)
	var usato := await _misura_qui(preset, rid, COSTO_MS)
	for p: Array in punti:
		if usato > 1.0 and not tutti_i_punti:
			break
		_guarda(rid, p[0], p[1])
		usato = maxf(usato, await _misura_qui(preset, rid, COSTO_MS))
	_torna(rid)
	return usato


## Il motore disegna lo schermo da [param occhi]: una camera sua, con le impostazioni di quella del giocatore.
func _guarda(rid: RID, occhi: Vector3, verso: Vector3) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	if not _camera.is_valid():
		_camera = RenderingServer.camera_create()
		RenderingServer.camera_set_perspective(_camera, c.fov, c.near, c.far)
		RenderingServer.camera_set_cull_mask(_camera, c.cull_mask)
		if c.environment:
			RenderingServer.camera_set_environment(_camera, c.environment.get_rid())
		if c.attributes:
			RenderingServer.camera_set_camera_attributes(_camera, c.attributes.get_rid())
		RenderingServer.viewport_attach_camera(rid, _camera)
	RenderingServer.camera_set_transform(_camera, Transform3D(Basis.IDENTITY, occhi).looking_at(verso))


## Di nuovo dagli occhi del giocatore.
func _torna(rid: RID) -> void:
	if not _camera.is_valid():
		return
	var c := get_viewport().get_camera_3d()
	RenderingServer.viewport_attach_camera(rid, c.get_camera_rid() if c else RID())
	RenderingServer.free_rid(_camera)
	_camera = RID()


func _exit_tree() -> void:
	_torna(get_viewport().get_viewport_rid())


func _misura_qui(preset: String, rid: RID, limite: float) -> float:
	await _attendi(ASSESTAMENTO)
	await _versioni_svelte()
	var scheda: Array[float] = []
	var processore: Array[float] = []
	var tot: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var prima := t0
	while Time.get_ticks_usec() - t0 < MISURA * 1e6:
		await get_tree().process_frame
		var adesso := Time.get_ticks_usec()
		tot.append((adesso - prima) / 1000.0)
		prima = adesso
		scheda.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		processore.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	var usato := usato_di(_mediana(scheda), _mediana(processore), _mediana(tot), limite)
	esiti.append([preset, snappedf(_mediana(scheda), 0.1), snappedf(_mediana(processore), 0.1), snappedf(_mediana(tot), 0.1), usato <= 1.0])
	return usato


## Quanta parte di [param limite] usa un fotogramma: il lavoro della scheda, [param scheda], più quello del processore (ms). Senza il tempo
## della scheda (0: il driver non lo dà) si sa solo se il fotogramma intero, [param intero], ci sta: giusto, o niente.
static func usato_di(scheda: float, processore: float, intero: float, limite := COSTO_MS) -> float:
	if scheda > 0.0:
		return (scheda + processore) / limite
	return 1.0 if intero <= SOGLIA_MS else INF


## Di ogni shader il motore prepara in sottofondo una versione più svelta, e finché non c'è ne usa una più lenta: a misurare subito la scheda
## sembrerebbe peggiore di com'è. Le mette in fondo alla fila dei compiti con meno fretta: un segno lì passa quando sono finite.
func _versioni_svelte() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var inizio := Time.get_ticks_msec()
	var fine := inizio + int(_attesa_svelte * 1000.0)
	await _finite_le_svelte(fine)
	_attesa_svelte -= (Time.get_ticks_msec() - inizio) / 1000.0


func _finite_le_svelte(fine: int) -> void:
	var prima := -1
	while Time.get_ticks_msec() < fine:
		var ora := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))
		if ora == prima:
			return
		prima = ora
		var segno := WorkerThreadPool.add_task(func() -> void: pass, false, "QualitaAutomatica: segno")
		while not WorkerThreadPool.is_task_completed(segno):
			if Time.get_ticks_msec() >= fine:
				return      # (il segno lo chiude il motore)
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(segno)
		for i in 2:
			await get_tree().process_frame


## Il giocatore fermo durante la prova (vero se l'ha fermato qui).
func _ferma_giocatore() -> bool:
	for i in 30:
		if is_instance_valid(GameState.player):
			break
		await get_tree().process_frame
	var p := GameState.player
	if is_instance_valid(p) and p.input_enabled:
		p.input_enabled = false
		return true
	return false


func _attendi(secondi: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secondi * 1000.0:
		await get_tree().process_frame


static func _mediana(a: Array[float]) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]
