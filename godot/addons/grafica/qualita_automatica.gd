class_name QualitaAutomatica
extends Node
## La qualità scelta in automatico (ritocco "qualità" dell'utente del 4 novembre, scelta A; regola del coordinatore del 25 dicembre:
## l'autore vuole più grafica possibile). La prima volta che si entra nella sala, dietro lo schermo ancora nero del caricamento, una
## prova di pochi secondi misura la sala vera e sceglie il preset più bello che ci sta. Si rifà una volta dopo l'aggiornamento
## alla 0.8.0 (Grafica.VERSIONE 5). Nelle opzioni si legge «scelto in automatico: …»; una scelta a mano resta del giocatore.
## - Si parte da "alto": se è fluido si prova "ultra", se no "medio". È la regola della 0.6.1, tornata dopo la 0.8.2: lì chi non ce la faceva
##   restava su "alto" a 0,67 di risoluzione e 40 fotogrammi al secondo, e in sala e in torre erano molti meno.
## - Mai sotto "medio": nebbia e luci restano come sono; il "basso" resta una scelta a mano, o l'avvio sicuro.
## - Se a chi giocava già cambia il preset, glielo dice AvvisoQualita, con un tasto per tornare com'era. Mai in silenzio.
## - Fluido: la scheda video e il processore insieme disegnano un fotogramma in al più [constant COSTO_MS]. Non i fotogrammi al secondo, che
##   con la sincronia verticale si fermano a 60 anche quando la scheda è al limite: la prova si fa nel corridoio del risveglio, che è una
##   stanza leggera, e serve sapere quanto avanza.
## - Il giocatore intanto è fermo (input spento), e alla fine lo schermo si schiarisce come sempre.

## Mediana massima di quanto costa un fotogramma nella stanza della prova (ms): i 16,7 dei 60 al secondo, divisi per quanto costano in più le
## stanze pesanti (sala, torre, pompe) rispetto al corridoio.
const COSTO_MS := 11.0
## Se il driver non dà il tempo della scheda video: mediana massima del fotogramma intero (ms). Con la sincronia a 60 Hz un fotogramma perso
## porta a 33 ms.
const SOGLIA_MS := 20.0
## Per ogni preset: il tempo per assestarsi (pipeline, ombre, nebbia) e quello delle misure (s).
const ASSESTAMENTO := 0.5
const MISURA := 0.8
## Massimo in tutto (s): poi si tiene l'ultimo preset fluido.
const MASSIMO := 6.0

## Gli esiti delle misure, per i test: [[preset, ms scheda, ms processore, ms fotogramma, fluido], ...].
var esiti: Array = []
## Solo per i test: sostituisce la misura (preset -> fluido).
var misura_finta: Callable
signal finita(preset: String)

var _frame_assestamento := 0
## Chi continua una partita: alla fine si sveglia (Interfaccia.svegliati), invece di schiarire lo schermo.
var sveglia := false


## La prova va fatta adesso? (primo avvio, nessuna scelta a mano; mai nei test automatici, che la avviano da soli)
static func da_fare() -> bool:
	return not bool(Grafica.valore("qualita_provata")) and (not Game.is_automated() or forza_nei_test)


## Solo per i test (tests/test_primo_ingresso.gd): la prova si fa anche con --script, dalla schermata di caricamento vera,
## e la misura è [member misura_finta_test] (preset -> fluido) se c'è.
static var forza_nei_test := false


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
	var prima := String(Grafica.valore("preset"))
	var nuovo := Grafica.profilo_nuovo
	var scelto := "medio"
	if await _misura("alto", rid):
		scelto = "alto"
		if Time.get_ticks_msec() - inizio < MASSIMO * 1000.0 and await _misura("ultra", rid):
			scelto = "ultra"
	if String(Grafica.valore("preset")) != scelto:
		Grafica.applica_preset(scelto)
	Grafica.valori["qualita_provata"] = true
	Grafica.valori["scelta_automatica"] = scelto
	Grafica.prova_automatica = false
	Grafica.salva()
	RenderingServer.viewport_set_measure_render_time(rid, false)
	print("Qualità automatica: %s (%s)" % [scelto, str(esiti)])
	if sveglia:
		Dissolvenza.di(get_tree()).chiudi_occhi()
		Interfaccia.svegliati(get_tree(), maxi(_frame_assestamento, 2))
	elif giocatore_fermato and is_instance_valid(GameState.player) and not GameState.player.input_enabled:
		GameState.player.input_enabled = true
	if not sveglia and Dissolvenza.presente(get_tree()):
		Dissolvenza.di(get_tree()).schiarisci(1.6, _frame_assestamento)
	if not nuovo and prima != scelto:
		get_tree().root.add_child(AvvisoQualita.nuovo(prima, scelto))
	finita.emit(scelto)
	queue_free()


## Prova [param preset]: vero se resta fluido.
func _misura(preset: String, rid: RID) -> bool:
	Grafica.applica_preset(preset)
	if misura_finta.is_valid():
		await get_tree().process_frame
		var f: bool = misura_finta.call(preset)
		esiti.append([preset, 0.0, 0.0, 0.0, f])
		return f
	await _attendi(ASSESTAMENTO)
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
	var fluido := basta(_mediana(scheda), _mediana(processore), _mediana(tot))
	esiti.append([preset, snappedf(_mediana(scheda), 0.1), snappedf(_mediana(processore), 0.1), snappedf(_mediana(tot), 0.1), fluido])
	return fluido


## La regola: [param scheda] e [param processore] (ms) per disegnare un fotogramma, e quanto dura [param intero]. Senza il tempo della scheda
## (0: il driver non lo dà) conta il fotogramma intero.
static func basta(scheda: float, processore: float, intero: float) -> bool:
	return scheda + processore <= COSTO_MS if scheda > 0.0 else intero <= SOGLIA_MS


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
