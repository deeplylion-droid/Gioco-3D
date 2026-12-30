class_name SogliaCaricamento
extends CanvasLayer
## Dal caricamento alla sala senza nero fermo (0.8.2). La sala, entrata, fa preparare al motore centinaia di pipeline, e il suo primo fotogramma le
## aspettava tutte: al primo avvio erano secondi di schermo nero e fermo (sul renderer lento della CI, otto minuti in un fotogramma solo).
## Adesso la schermata di caricamento resta davanti, sopra il velo nero: lei continua a guardare da dietro il vetro. La sala intanto entra
## senza essere disegnata; le pipeline le mette in coda la camera nascosta ([OcchioVuoto]) e le preparano i thread. Quando hanno finito si
## accende il 3D, e la schermata se ne va.
## Chi guarda il velo ([method Dissolvenza.schermo_libero]) lo trova nero come prima: il risveglio non comincia sotto la schermata.

## Quanto si aspettano le pipeline, in tutto (ms; più a lungo solo nelle prove sul renderer lento). Poi si entra comunque: quelle che
## mancano le aspetta il primo fotogramma.
static var tetto_ms := 25000
## Più di così la schermata non resta davanti (ms): si torna al nero di prima. Si nasconde e basta: chi l'ha messa sta ancora aspettando la
## sala, e liberarla adesso lascerebbe l'ingresso a metà.
const MASSIMO_MS := 60000

static var accesa := true
var _schermata: Control
var _nata := 0
var _attese := 0
var _va := false


## Mette [param schermata] (la scena di adesso) davanti a tutto, sopra il velo, e spegne il 3D.
static func metti(albero: SceneTree, schermata: Control) -> SogliaCaricamento:
	var s := SogliaCaricamento.new()
	s.name = "SogliaCaricamento"
	albero.root.add_child(s)
	if albero.current_scene == schermata:
		albero.current_scene = null
	schermata.get_parent().remove_child(schermata)
	s.add_child(schermata)
	s._schermata = schermata
	albero.root.disable_3d = true
	return s


func _init() -> void:
	layer = 121      # (appena sopra Dissolvenza)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nata = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	if not _va and _schermata and _schermata.visible and Time.get_ticks_msec() - _nata > MASSIMO_MS:
		_schermata.visible = false


## Aspetta che i thread abbiano preparato tutto quello che c'è: due fotogrammi perché il motore lo metta in coda, un segno in fondo alla
## fila, e da capo finché non ne nascono più.
func pipeline() -> void:
	if get_tree().root.get_node_or_null(^"OcchioVuoto") == null:
		return
	var prima := -1
	while _attese < tetto_ms:
		var t := Time.get_ticks_msec()
		for i in 2:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var segno := WorkerThreadPool.add_task(_niente, true, "SogliaCaricamento: segno")
		while not WorkerThreadPool.is_task_completed(segno) and _attese + Time.get_ticks_msec() - t < tetto_ms:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if WorkerThreadPool.is_task_completed(segno):
			WorkerThreadPool.wait_for_task_completion(segno)
		_attese += Time.get_ticks_msec() - t
		var ora := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
		if ora == prima:
			return
		prima = ora


## La sala è entrata e può muoversi: quello che crea nei primi fotogrammi, poi il 3D, ancora dietro la schermata.
func accendi() -> void:
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await pipeline()
	if not is_inside_tree():
		return
	get_tree().root.disable_3d = false
	for i in 4:
		await get_tree().process_frame
		if not is_inside_tree():
			return


## La schermata si scurisce, sul nero del velo. Da qui i tasti sono di chi sta sotto: finché carica si tiene Esc, e in dissolvenza se lo teneva
## ancora (le opzioni aperte appena arrivati non si chiudevano; CI della 0.8.2, test_menu_pausa_zone). Restituisce la dissolvenza, per
## chi la aspetta.
func via(durata := 0.7) -> Tween:
	_va = true
	_schermata.set_process_unhandled_input(false)
	get_tree().root.disable_3d = false
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_schermata, ^"modulate:a", 0.0, durata)
	t.finished.connect(queue_free)
	return t


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


static func _niente() -> void:
	pass
