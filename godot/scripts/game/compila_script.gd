class_name CompilaScript
extends RefCounted
## Compila gli script di una scena in un thread suo, prima che i thread del motore leggano la scena ([method Game.carica_in_thread]).
## In Godot 4.7.2 chi compila uno script tiene chiusi gli script di tutti finché non ha finito, anche mentre aspetta una scena che quello
## script precarica. Se la sta leggendo un altro thread del pool, e dentro c'è uno script ancora da compilare, nessuno dei due va avanti: il
## caricamento resta fermo per sempre, senza errori. Succede solo dove il pool fa due caricamenti insieme (da 7 thread in su), quindi mai
## sulle macchine della CI. Con un compilatore solo, fuori dal pool, e le scene date al pool a script pronti, lì non compila più nessuno
## (docs/tecnico/thread/LEGGIMI.md, settima regola).

## I file che possono portarsi dietro uno script.
const CON_SCRIPT: Array[String] = ["gd", "tscn", "scn", "tres", "res", "glb", "gltf"]
## Quanto si aspetta il thread quando il gioco si chiude da solo, senza Game.esci() (ms).
const CHIUSURA_MS := 5000

var _thread: Thread
var _m := Mutex.new()
## I file che si possono dare al pool. Per tutta la partita: uno script compilato resta in memoria.
var _pronti := {}
## In lista e in mano al thread: percorso -> true, nell'ordine in cui sono arrivati.
var _da_fare := {}
var _in_corso := {}
## Quelli in mano al thread che non servono più ([method lascia]).
var _lasciati := {}
var _smetti := false
## Quello che il thread sta facendo adesso, per i registri.
var _punto := ""
## Gli script di ogni file guardato, coi file che usa (solo il thread).
var _script := {}


## Vero se il pool può leggere [param percorso] adesso. Se no lo mette in lista: si richiede al prossimo fotogramma.
func pronto(percorso: String) -> bool:
	if not percorso.get_extension().to_lower() in CON_SCRIPT:
		return true
	_m.lock()
	var si := _pronti.has(percorso)
	_lasciati.erase(percorso)
	_m.unlock()
	if not si and not _in_corso.has(percorso) and not _smetti:
		_da_fare[percorso] = true
	return si


## A ogni fotogramma: se il thread ha finito, comincia con quelli che si sono messi in lista.
func avanti() -> void:
	if _thread and not _thread.is_alive():
		_thread.wait_to_finish()
		_thread = null
		_in_corso = {}
		_lasciati = {}
	if _thread == null and not _da_fare.is_empty() and not _smetti:
		_in_corso = _da_fare
		_da_fare = {}
		_thread = Thread.new()
		_thread.start(_lavora.bind(_in_corso.keys()))


## (anche con la lista piena e il thread non ancora partito: comincia al prossimo fotogramma)
func occupato() -> bool:
	return _thread != null or not _da_fare.is_empty()


## Quelli di [param percorsi] non servono più: chi se ne va aspetta solo lo script a metà. Chi li richiede li rimette in lista.
func lascia(percorsi: Array) -> void:
	_m.lock()
	for p: String in percorsi:
		_da_fare.erase(p)
		if _in_corso.has(p):
			_lasciati[p] = true
	_m.unlock()


## Non comincia altro: chi esce aspetta solo lo script a metà.
func smetti() -> void:
	_smetti = true
	_da_fare = {}


## Per chi chiude senza aspettare a fotogrammi (get_tree().quit() nelle prove): il thread può avere bisogno del principale, che intanto risponde.
func chiudi() -> void:
	smetti()
	var t := Time.get_ticks_msec()
	while _thread and _thread.is_alive() and Time.get_ticks_msec() - t < CHIUSURA_MS:
		RenderingServer.force_sync()
		OS.delay_msec(1)
	avanti()


func _lavora(percorsi: Array) -> void:
	# (prima si guarda che cosa serve a ognuno: chi non ha niente da compilare passa subito, senza aspettare gli altri)
	var restano: Array[String] = []
	for p: String in percorsi:
		if _mancano(p).is_empty():
			_passa(p)
		else:
			restano.append(p)
	for p in restano:
		var tutto := true
		for s: String in _mancano(p):
			if _smetti:
				return
			if _lasciato(p):
				tutto = false
				break
			_segna(s)
			load(s)
		if tutto:
			_passa(p)


func _segna(s: String) -> void:
	_m.lock()
	_punto = s
	_m.unlock()


## Per i registri: lo script che si sta compilando.
func a_che_punto() -> String:
	_m.lock()
	var s := _punto
	_m.unlock()
	return s.trim_prefix("res://") if _thread else "in lista"


func _lasciato(p: String) -> bool:
	_m.lock()
	var si := _lasciati.has(p)
	_m.unlock()
	return si


func _passa(p: String) -> void:
	_m.lock()
	_pronti[p] = true
	_m.unlock()


func _mancano(p: String) -> Array:
	return _script_di(p).filter(func(s: String) -> bool: return not ResourceLoader.has_cached(s) and ResourceLoader.exists(s))


func _script_di(p: String) -> Array:
	if p.get_extension() == "gd":
		return [p]
	if _script.has(p):
		return _script[p]
	var out := []
	_script[p] = out
	for d in ResourceLoader.get_dependencies(p):
		var via := d.get_slice("::", 2) if d.contains("::") else d
		if via.get_extension().to_lower() in CON_SCRIPT:
			for s: String in _script_di(via):
				if not s in out:
					out.append(s)
	return out
