extends Node
## Una morte, o il ritorno al titolo, coi caricamenti in fondo a una coda lenta (docs/tecnico/thread/LEGGIMI.md, nona regola). Nella 0.9.0, con 4
## thread, appena arrivati nella torre i file del tunnel aspettavano dietro a più di 800 pipeline: dopo 60 s la ripartenza andava avanti lo stesso
## e il gioco si fermava per sempre. Qui la coda la tiene ferma un tappo: Game.aspetta_caricamenti non si arrende finché il tappo c'è, finisce a file
## arrivati, e si arrende solo se un file non avanza più anche a coda libera. E i caricamenti non occupano mai tutto il pool.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tecnica/test_ripartenza_coda_lenta.gd

const FILE: Array[String] = ["res://assets/ambiente/sala/sala_area_bimbi.glb", "res://scenes/player/lance/lancia_c1.tscn", "res://scenes/ui/album_polaroid.tscn",
	"res://scenes/ui/comandi.tscn", "res://scenes/ui/death_sequence.tscn", "res://scenes/ui/hud.tscn"]

var _ok := 0
var _ko := 0
var _tieni := false
var _tappi: Array[int] = []
var _attesa := -1.0


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok    " if c else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


## Occupa tutti i posti a bassa priorità del pool, dove stanno anche i caricamenti.
func _tappa() -> void:
	_tieni = true
	var n := Game._thread_del_pool()
	for i in clampi(int(n * float(ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3))), 1, maxi(1, n - 1)):
		_tappi.append(WorkerThreadPool.add_task(_tappo, false, "tappo"))


func _tappo() -> void:
	while _tieni:
		OS.delay_msec(4)


func _stappa() -> void:
	_tieni = false
	for t in _tappi:
		while not WorkerThreadPool.is_task_completed(t):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(t)
	_tappi.clear()


func _aspetta(massimo: float) -> void:
	_attesa = -1.0
	_attesa = await Game.aspetta_caricamenti(null, massimo)


func _pausa(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().process_frame


func _in_mano_ai_thread(file: Array[String]) -> int:
	return file.filter(func(f: String) -> bool: return ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS).size()


func _run() -> void:
	while Game.caricamenti_in_corso():
		await get_tree().process_frame
	var file: Array[String] = []
	for f in FILE:
		if ResourceLoader.exists(f) and not ResourceLoader.has_cached(f):
			file.append(f)
	check(file.size() >= 4, "file non ancora in memoria per la prova: %d" % file.size())
	Game.prepara_gli_script(file)
	while Game.caricamenti_in_corso():
		await get_tree().process_frame

	print("-- la coda è lenta: si aspetta quanto serve")
	_tappa()
	for f in file:
		Game.carica_in_thread(f)
	check(_in_mano_ai_thread(file) >= 1, "i file sono in mano ai thread, dietro al tappo (%d)" % _in_mano_ai_thread(file))
	_aspetta(1.0)
	await _pausa(3.5)
	check(_attesa < 0.0, "dopo 3,5 s non si è arreso (il limite è 1 s da quando niente si muove più)")
	# i posti scaduti: chi è in caricamento da troppo lascia il suo, ma un thread resta libero
	for i in 12:
		for f: String in Game._dati.keys():
			Game._dati[f] = int(Game._dati[f]) - Game.POSTO_MS * 2
		await get_tree().process_frame
	var insieme := _in_mano_ai_thread(file)
	check(insieme <= maxi(1, Game._thread_del_pool() - 1), "coi posti scaduti i caricamenti non occupano tutto il pool (%d su %d thread)" % [insieme, Game._thread_del_pool()])
	await _stappa()
	var t0 := Time.get_ticks_msec()
	while _attesa < 0.0 and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	check(_attesa >= 3.4, "tolto il tappo finisce (%.1f s in tutto)" % _attesa)
	check(_in_mano_ai_thread(file) == 0 and file.all(func(f: String) -> bool: return Game.stato_thread(f) == ResourceLoader.THREAD_LOAD_LOADED),
			"e allora i file ci sono tutti: chi riparte li trova pronti")

	print("-- un file che non parte mai: ci si arrende")
	var prima := Game.insieme
	Game.insieme = 0
	var altro := "res://scenes/ui/opzioni.tscn"
	if not ResourceLoader.exists(altro) or ResourceLoader.has_cached(altro):
		altro = file[0]
		for i in 2:
			ResourceLoader.load_threaded_get(altro)
	Game._in_fila.append([altro, ""])
	Game._volte[altro] = 1
	_aspetta(1.0)
	t0 = Time.get_ticks_msec()
	while _attesa < 0.0 and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	check(_attesa >= 0.9 and _attesa < 8.0, "si arrende dopo il limite (%.1f s)" % _attesa)
	Game.insieme = prima
	while Game.caricamenti_in_corso():
		await get_tree().process_frame
	await get_tree().process_frame
	check(Game._segni.is_empty(), "i segni in fondo alla coda sono stati ritirati")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko else 0)
