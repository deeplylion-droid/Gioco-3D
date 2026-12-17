extends Node
## Test: i compiti del tunnel che hanno bisogno del thread principale (le facce degli arredi, FACCE_NEL_THREAD, e
## l'involucro della lampada: chiedono gli array delle mesh al RenderingServer) non devono mai tenere un posto a bassa
## priorità del WorkerThreadPool (diagnosi del coordinatore e di ambienti-1 del 17 dicembre sulla candidata 0.5.0:
## partenza dalla torre, blocco per sempre verso la morte a 20 s, col principale fermo su un compito del pool e un
## worker fermo dentro una chiamata nativa).
## Il pool fa girare insieme al più thread × low_priority_thread_ratio compiti a bassa priorità (0,3: con 4 thread uno
## solo), e anche i caricamenti in thread di ResourceLoader sono compiti a bassa priorità. Se un compito delle facce
## tiene il posto e aspetta il principale, e il principale aspetta un caricamento in coda dietro di lui
## (load_threaded_get), si aspettano a vicenda per sempre.
## Qui: i compiti del tunnel avviati (in ritardo apposta, SalaSottomarino.ritardo_compiti_test, così tengono il posto),
## poi sul principale load_threaded_request di una risorsa e subito load_threaded_get. Con un limite di tempo
## controllato da un altro thread: se il principale si blocca il test scrive KO e chiude il processo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_tunnel_posto_bassa.gd

const RITARDO := 500
const LIMITE := 60
## Le risorse caricate in thread mentre i compiti del tunnel tengono il posto (come un suono o una scena alla morte).
const RISORSE := ["res://icon.svg", "res://assets/fiume_lento/ancora.glb", "res://assets/fiume_lento/corallo.glb",
		"res://assets/fiume_lento/forziere.glb"]

var _ok := 0
var _ko := 0
var _guardia := Thread.new()
var _scadenza := 0
var _caso := ""
var _finito := false


func _ready() -> void:
	_guardia.start(_sorveglia)
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _sorveglia() -> void:
	while not _finito:
		OS.delay_msec(250)
		if _scadenza > 0 and Time.get_ticks_msec() > _scadenza:
			print("  KO    BLOCCATO: il thread principale è fermo da più di %d s in: %s" % [LIMITE, _caso])
			print("RISULTATO: %d controlli ok, %d falliti (bloccato)" % [_ok, _ko + 1])
			OS.kill(OS.get_process_id())
			return


func _inizia(caso: String) -> void:
	_caso = caso
	print(caso)
	_scadenza = Time.get_ticks_msec() + LIMITE * 1000


func _run() -> void:
	print("thread del pool: %d, rapporto bassa priorità: %s" % [OS.get_processor_count(),
			ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3)])
	SalaSottomarino.ritardo_compiti_test = RITARDO
	for prova in RISORSE.size():
		var r: String = RISORSE[prova]
		# (le ultime due con load() normale di un file già chiesto in thread e non ancora in memoria)
		var con_load := prova >= 2
		_inizia("i compiti del tunnel in corso e sul principale un caricamento in thread di %s, aspettato subito con %s" % [r, "load()" if con_load else "load_threaded_get"])
		var t := SalaSottomarino.new()
		add_child(t)
		t._costruendo = true
		t._avvia_involucri()
		var compiti := t._facce_lavori.size() + t._involucri_lavori.size()
		var t0 := Time.get_ticks_usec()
		var err := ResourceLoader.load_threaded_request(r, "", false, ResourceLoader.CACHE_MODE_IGNORE if not con_load else ResourceLoader.CACHE_MODE_REUSE)
		var res: Resource = ResourceLoader.load(r) if con_load else ResourceLoader.load_threaded_get(r)
		if con_load:
			ResourceLoader.load_threaded_get(r)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		_scadenza = 0
		check(err == OK and res != null, "il caricamento arriva (%.0f ms, con %d compiti del tunnel in corso)" % [ms, compiti])
		# (i compiti del tunnel ad alta priorità non tengono il posto a bassa priorità: il caricamento non aspetta la
		# loro fila, che col ritardo di prova sarebbe di %d ms)
		check(ms < RITARDO * 1.6, "e non aspetta in fila dietro tutti i compiti del tunnel (%.0f ms: al più un giro dei compiti, che occupano i thread; in fila sarebbero %d ms)" % [ms, RITARDO * compiti])
		# (i compiti del tunnel finiscono girando i fotogrammi, poi il tunnel esce)
		var f := 0
		while f < 60 * 30 and (t.facce_in_corso() if t.has_method(&"facce_in_corso") else false):
			await get_tree().process_frame
			f += 1
		t._costruendo = false
		remove_child(t)
		t.free()
		await get_tree().process_frame
	SalaSottomarino.ritardo_compiti_test = 0
	_finito = true
	_guardia.wait_to_finish()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
