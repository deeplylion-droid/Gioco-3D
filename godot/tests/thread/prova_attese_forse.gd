extends Node
## Prova di rottura dei due casi «forse» del controllo delle attese (tools/ci/controllo_attese.py,
## docs/tecnico/thread/LEGGIMI.md): load_threaded_get chiamata sul thread principale subito dopo la richiesta, cioè
## col caricamento ancora in corso, nel caso peggiore e con il pool dei thread tenuto occupato da compiti finti.
## - audio: Audio._prendi del primo suono del catalogo (com'è al primo suono dopo l'avvio: i suoni chiesti al thread da
##   _precarica_suoni);
## - risalita: le richieste di RisalitaGioco._richiedi_tutto (le tre stanze e le 330 risorse di risorse_stanze.json),
##   poi la load_threaded_get di ognuna come in _carica_subito.
## - risalita_corretta: la stessa richiesta, poi RisalitaGioco.carica_subito() vero (dopo la correzione del 17 dicembre
##   aspetta a fotogrammi che il thread finisca, poi costruisce le stanze), su un nodo Risalita da solo; le stanze si
##   tolgono a ogni corsa (pesante: una corsa costruisce le stanze);
## - risalita_a_fotogrammi: la stessa richiesta e lo stesso modo d'attesa di RisalitaGioco._carica_subito corretto
##   (finché una richiesta è in corso si aspetta un fotogramma; poi load_threaded_get solo di quelle LOADED), senza
##   costruire le stanze: per molte corse.
## Ogni corsa richiede di nuovo i file (CACHE_MODE_REPLACE: il caricamento si rifà davvero). Se si blocca, il processo
## resta fermo: lo dice il timeout di chi la lancia (l'ultima riga è la corsa in cui si è fermato).
## Uso (col renderer vero, sotto il lock):
##   xvfb-run -a -s "-screen 0 320x180x24" godot --path godot --rendering-driver vulkan --resolution 320x180 \
##     --script res://tests/run.gd -- res://tests/thread/prova_attese_forse.gd audio|risalita [corse]

const Catalogo := preload("res://addons/audio/catalogo.gd")
const ELENCO_RISALITA := "res://scenes/risalita/risorse_stanze.json"
const STANZE := ["res://scenes/risalita/fiume.tscn", "res://scenes/risalita/infermeria.tscn", "res://scenes/risalita/stanza_pozze.tscn"]
## Quanti compiti finti e quanto tiene occupato un thread ognuno (ms).
const FINTI := 8
const FINTO_MS := 1500

var _ris: Node3D


func _ready() -> void:
	_run.call_deferred()


func _finto() -> void:
	OS.delay_msec(FINTO_MS)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var caso := String(args[1]) if args.size() > 1 else "audio"
	var corse := int(args[2]) if args.size() > 2 else 20
	print("PROVA ATTESE %s: %d corse, %d compiti finti da %d ms nel pool (%d thread)" % [caso, corse, FINTI, FINTO_MS, OS.get_processor_count()])
	var percorsi: Array[String] = []
	var nome_suono: StringName
	if caso == "audio":
		nome_suono = (Catalogo.SUONI.keys()[0] as StringName)
		for p in Catalogo.SUONI[nome_suono]:
			percorsi.append(String(p))
	else:
		for p in STANZE:
			percorsi.append(p)
		var elenco = JSON.parse_string(FileAccess.get_file_as_string(ELENCO_RISALITA))
		for p in elenco:
			if ResourceLoader.exists(String(p)):
				percorsi.append(String(p))
	var massimo := 0.0
	for k in corse:
		# (una richiesta già fatta e non ancora ritirata si riuserebbe, già finita: prima si ritira, a fotogrammi)
		for p in percorsi:
			while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
			if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
				ResourceLoader.load_threaded_get(p)
		var finti: Array[int] = []
		for i in FINTI:
			finti.append(WorkerThreadPool.add_task(_finto, true, "finto"))
		var in_corso := 0
		for p in percorsi:
			if ResourceLoader.load_threaded_request(p, "", false, ResourceLoader.CACHE_MODE_REPLACE) == OK:
				if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					in_corso += 1
		print("CORSA %d: %d richieste, %d in corso; aspetto sul thread principale..." % [k + 1, percorsi.size(), in_corso])
		var t0 := Time.get_ticks_usec()
		var ok := 0
		if caso == "risalita_corretta":
			if _ris == null:
				_ris = (load("res://scripts/risalita/risalita_gioco.gd") as GDScript).new()
				_ris.set(&"a_richiesta", true)
				add_child(_ris)
			_ris.set(&"_richiesti", PackedStringArray(percorsi))
			_ris.set(&"_in_caricamento", true)
			await _ris.call(&"carica_subito")
			if _ris.get(&"fiume") != null:
				ok = percorsi.size()
			_ris.call(&"_togli_stanze")
		elif caso == "risalita_a_fotogrammi":
			var in_corso_ancora := true
			while in_corso_ancora:
				in_corso_ancora = false
				for p in percorsi:
					if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
						in_corso_ancora = true
						break
				if in_corso_ancora:
					await get_tree().process_frame
			for p in percorsi:
				if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get(p) != null:
					ok += 1
		elif caso == "audio":
			Audio._stream_cache.erase(nome_suono)
			for p in percorsi:
				Audio._precaricati[p] = true
			if Audio.stream_di(nome_suono) != null:
				ok = percorsi.size()
		else:
			for p in percorsi:
				# (con PROVA_DETTAGLIO=1 il file che si aspetta: se si blocca, l'ultima riga dice quale)
				if OS.has_environment("PROVA_DETTAGLIO"):
					print("  aspetto %s (%s)" % [p, ResourceLoader.load_threaded_get_status(p)])
				if ResourceLoader.load_threaded_get(p) != null:
					ok += 1
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		massimo = maxf(massimo, ms)
		print("CORSA %d: finita in %.0f ms, %d di %d caricati" % [k + 1, ms, ok, percorsi.size()])
		for c in finti:
			while not WorkerThreadPool.is_task_completed(c):
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(c)
		await get_tree().process_frame
	print("RISULTATO: %d corse senza blocchi, la più lunga %.0f ms" % [corse, massimo])
	get_tree().quit(0)
