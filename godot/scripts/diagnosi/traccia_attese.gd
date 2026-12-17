class_name TracciaAttese
extends RefCounted
## SOLO DIAGNOSI (lavoro/controllo-vulkan): prima e dopo ogni attesa che può bloccare il thread principale, una riga su
## un file scritta subito (flush), così anche se il gioco si ferma per sempre l'ultima «ENTRO» senza «ESCO» dice dove.
## Attiva solo con la variabile d'ambiente TRACCIA_ATTESE=<file>. Righe: ENTRO|ESCO|NOTA, ms, thread, fotogramma, dove.

static var _f: FileAccess = null
static var _provato := false
static var _m := Mutex.new()
static var _main_id := OS.get_main_thread_id()


static func _scrivi(tipo: String, dove: String) -> void:
	if not _provato:
		_provato = true
		var p := OS.get_environment("TRACCIA_ATTESE")
		if p != "":
			_f = FileAccess.open(p, FileAccess.WRITE)
	if _f == null:
		return
	_m.lock()
	_f.store_line("%s|%d|%s|%d|%s" % [tipo, Time.get_ticks_msec(), "main" if OS.get_thread_caller_id() == _main_id else str(OS.get_thread_caller_id()),
			Engine.get_process_frames(), dove])
	_f.flush()
	_m.unlock()


static func entro(dove: String) -> void:
	_scrivi("ENTRO", dove)


static func esco(dove: String) -> void:
	_scrivi("ESCO", dove)


static func nota(testo: String) -> void:
	_scrivi("NOTA", testo)


## Al posto di load() e ResourceLoader.load() (lo mette tools/sonda/traccia_codemod.py): col percorso.
static func carica(dove: String, percorso: String, tipo := "", modo := ResourceLoader.CACHE_MODE_REUSE) -> Resource:
	var nel_thread := ResourceLoader.load_threaded_get_status(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var t := "load %s %s%s" % [dove, percorso, " (IN CARICAMENTO NEL THREAD)" if nel_thread else ""]
	_scrivi("ENTRO", t)
	var r := ResourceLoader.load(percorso, tipo, modo)
	_scrivi("ESCO", t)
	return r
