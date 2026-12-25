class_name DatiGI
extends RefCounted
## I dati cotti dei VoxelGI (il rimbalzo della luce): in memoria video solo quando il preset li usa. Prima si caricavano
## sempre e un preset senza rimbalzo nascondeva il nodo e basta: 526 MB per la griglia della sala, 126 per stanza.
## Chi crea un VoxelGI chiama [method metti] al posto di [code]gi.data = load(percorso)[/code]; quando cambia l'opzione ci
## pensa Grafica. Controllo: tests/squadre/tecnica/test_dieta.gd

const META := &"dati_gi"


## Dà a [param gi] i dati cotti di [param file]: caricati subito se il preset usa il rimbalzo, se no solo ricordati.
static func metti(gi: VoxelGI, file: String) -> void:
	gi.set_meta(META, file)
	gi.set_meta(&"grafica_bake_automatico", false)
	if _servono():
		gi.data = load(file) as VoxelGIData


## Il file dei dati cotti di [param gi], o "" se non ne ha.
static func percorso(gi: VoxelGI) -> String:
	return String(gi.get_meta(META, ""))


## Toglie i dati dalla memoria (il nodo è nascosto: non cambia niente di quello che si vede).
static func scarica(gi: VoxelGI) -> void:
	gi.data = null


## Li rimette quando il giocatore riaccende il rimbalzo: letti in un thread, il gioco non si ferma.
static func carica(gi: VoxelGI) -> void:
	if gi.data != null or not gi.is_inside_tree():
		return
	var file := percorso(gi)
	# (da Game, che all'uscita aspetta i caricamenti in corso: uno che non conosce si tronca mentre il motore si chiude)
	var albero := gi.get_tree()
	var gioco := albero.root.get_node_or_null(^"Game")
	var err: int = gioco.call(&"carica_in_thread", file, "VoxelGIData") if gioco else ResourceLoader.load_threaded_request(file, "VoxelGIData")
	if err != OK:
		return
	while ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await albero.process_frame
	if ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_LOADED:
		return   # (già presa: la stessa richiesta fatta due volte)
	var dati := ResourceLoader.load_threaded_get(file) as VoxelGIData
	if is_instance_valid(gi) and _servono():
		gi.data = dati


## Senza Grafica (le scene di prova) i dati si caricano, come prima.
static func _servono() -> bool:
	var g: Node = null
	if Engine.get_main_loop() is SceneTree:
		g = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Grafica")
	return g == null or int(g.call(&"valore", "gi")) == 1
