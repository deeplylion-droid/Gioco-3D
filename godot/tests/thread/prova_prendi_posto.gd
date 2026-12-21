extends Node
## Riproduzione del blocco della torre col profilo nuovo (diagnosi del 17 dicembre, ipotesi del coordinatore): i
## caricamenti di ResourceLoader e i compiti aggiunti senza alta priorità girano a BASSA priorità nel WorkerThreadPool,
## e con 4 thread (low_priority_thread_ratio 0,3 predefinito) ne gira uno alla volta. Se quel posto è tenuto da un
## compito che aspetta il thread principale (le facce del tunnel: get_faces, RenderingServer) e il principale chiede un
## suono ancora in coda (Audio._prendi → load_threaded_get con lo stato IN_PROGRESS), nessuno dei due va avanti.
## Qui: un compito finto a bassa priorità che aspetta un semaforo dato dal principale nel suo _process; un suono chiesto
## al thread dietro di lui; poi Audio._prendi di quel suono. Un thread di soccorso dà il semaforo dopo SOCCORSO_S
## secondi, così la prova non resta ferma per sempre: se il principale è rimasto dentro _prendi fino al soccorso,
## è il blocco.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/thread/prova_prendi_posto.gd [corse]

const Catalogo := preload("res://addons/audio/catalogo.gd")
const SOCCORSO_S := 8.0

var _dal_principale := Semaphore.new()
var _m := Mutex.new()
var _partiti := 0
var _tutti := false
## Con «ignora»: invece di Audio._prendi, ResourceLoader.load(p, "", CACHE_MODE_IGNORE) (la correzione da provare).
var _ignora := false
var _freddo := false
var _partito := false
var _soccorso: Thread
var _soccorso_usato := false
var _in_prendi := false
var _passati := 0
var _bloccati := 0


func _ready() -> void:
	_run.call_deferred()


func _process(_d: float) -> void:
	# (il principale «serve» il compito, come force_sync serve le facce del tunnel)
	if _partito:
		for i in maxi(_partiti, 1):
			_dal_principale.post()


## Il compito che tiene il posto a bassa priorità: aspetta che il principale lo serva.
func _compito_del_tunnel() -> void:
	_m.lock()
	_partiti += 1
	_m.unlock()
	_partito = true
	_dal_principale.wait()


func _soccorri() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < SOCCORSO_S * 1000.0:
		OS.delay_msec(50)
		if not _in_prendi:
			return
	_soccorso_usato = true
	for i in 64:
		_dal_principale.post()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var corse := int(args[1]) if args.size() > 1 else 5
	_tutti = args.has("tutti")
	_ignora = args.has("ignora")
	_freddo = args.has("freddo")
	var audio := get_tree().root.get_node(^"Audio")
	var nomi: Array = Catalogo.SUONI.keys()
	print("PROVA POSTO: %d corse, %d thread, low_priority_thread_ratio %s" % [corse, OS.get_processor_count(),
			ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", "?")])
	# (i suoni chiesti all'avvio da _precarica_suoni: si aspetta che finiscano, così la coda è vuota)
	while not audio.call(&"suoni_pronti"):
		await get_tree().process_frame
	for k in corse:
		var nome: StringName = nomi[(k * 7 + 3) % nomi.size()]
		var p := String(Catalogo.SUONI[nome][0])
		# (con «freddo»: un file che nessuno ha ancora caricato, così la richiesta resta davvero in coda)
		if _freddo:
			p = ["res://assets/ui/icone/prendere.png", "res://assets/ui/icone/aprire.png", "res://assets/ui/icone/salire.png",
					"res://assets/ui/icone/tessera.png", "res://assets/ui/icone/appoggiare.png"][k % 5]
		# il compito a bassa priorità prende l'unico posto
		_partito = false
		_partiti = 0
		var ids: Array[int] = []
		# (con «tutti»: tutti i worker occupati da compiti che aspettano il principale; se no uno solo, a bassa priorità)
		for i in (OS.get_processor_count() if _tutti else 1):
			ids.append(WorkerThreadPool.add_task(_compito_del_tunnel, _tutti, "tunnel finto"))
		while _partiti < ids.size():
			await get_tree().process_frame
		# il suono chiesto al thread finisce in coda dietro di lui (CACHE_MODE_REPLACE: si ricarica davvero)
		ResourceLoader.load_threaded_request(p, "", false, ResourceLoader.CACHE_MODE_REUSE if _freddo else ResourceLoader.CACHE_MODE_REPLACE)
		await get_tree().process_frame
		var st := ResourceLoader.load_threaded_get_status(p)
		print("    stato del suono dopo la richiesta e un fotogramma: %d (1 = in corso, 3 = caricato); in cache %s" % [st, ResourceLoader.has_cached(p)])
		var pre: Dictionary = audio.get(&"_precaricati")
		pre[p] = true
		_soccorso_usato = false
		_in_prendi = true
		_soccorso = Thread.new()
		_soccorso.start(_soccorri)
		var t0 := Time.get_ticks_msec()
		var r: Resource = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) if _ignora else audio.call(&"_prendi", p)
		var ms := Time.get_ticks_msec() - t0
		_in_prendi = false
		_soccorso.wait_to_finish()
		if _soccorso_usato:
			_bloccati += 1
			print("  BLOCCATO corsa %d: _prendi(%s) fermo finché il soccorso non ha servito il compito (%d ms)" % [k, p.get_file(), ms])
		else:
			_passati += 1
			print("  ok corsa %d: _prendi(%s) in %d ms, %s" % [k, p.get_file(), ms, "suono pronto" if r else "suono non ancora pronto (null)"])
		# il principale serve il compito e lo chiude; il suono si ritira quando è pronto
		for id in ids:
			while not WorkerThreadPool.is_task_completed(id):
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(id)
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		ResourceLoader.load_threaded_get(p)
	print("RISULTATO: %d corse senza blocco, %d bloccate" % [_passati, _bloccati])
	get_tree().quit(1 if _bloccati > 0 else 0)
