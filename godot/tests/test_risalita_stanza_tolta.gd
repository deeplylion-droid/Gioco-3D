extends Node
## Test: la stanza delle pozze tolta mentre lei posa per il riscaldamento non dà errori (collaudo della candidata
## 0.6.0, 18 dicembre). La Risalita da sola, senza richiesta (le stanze si costruiscono subito e lei delle pozze si
## disegna fuori vista, RisalitaGioco._riscalda_lei_delle_pozze); a metà della posa le stanze si tolgono come quando il
## giocatore va lontano (_togli_stanze). Prima, finita la posa, _rifai_se_interrotta si chiamava con la stanza già
## liberata e il suo parametro tipizzato dava «SCRIPT ERROR: Invalid type in function '_rifai_se_interrotta' ...
## (previously freed)». Poi le funzioni che si chiamano con call_deferred o dopo un await (lei delle pozze, lo squalo
## del fiume, il riscaldamento rifatto) chiamate con call_deferred con un nodo già liberato, o liberato prima che la
## chiamata parta.
## Vuole 0 errori del motore e degli script.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_risalita_stanza_tolta.gd

const RISALITA := "res://scenes/risalita/risalita.tscn"

var _ok := 0
var _ko := 0
var _errori := RaccoltaErrori.new()


## Gli errori del motore e degli script (non gli avvisi).
class RaccoltaErrori extends Logger:
	var errori: Array = []
	var _mutex := Mutex.new()

	func _log_error(function: String, file: String, _line: int, _code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		# (il renderer finto di --headless non è protetto fra i thread: vedi test_torre.gd)
		if error_type == Logger.ERROR_TYPE_WARNING or file.contains("rendering/dummy"):
			return
		# (il renderer finto di --headless si lamenta dei materiali con parametri per istanza; quello vero no)
		if function == "material_get_instance_shader_parameters":
			return
		_mutex.lock()
		errori.append("%s: %s" % [function, rationale])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func quanti() -> int:
		_mutex.lock()
		var n := errori.size()
		_mutex.unlock()
		return n

	func da(k: int) -> Array:
		_mutex.lock()
		var out := errori.slice(k)
		_mutex.unlock()
		return out


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _senza_errori(k: int, cosa: String) -> void:
	var nuovi := _errori.da(k)
	check(nuovi.is_empty(), "%s: nessun errore (%d)" % [cosa, nuovi.size()])
	for e in nuovi.slice(0, 5):
		print("        ", e)


func _run() -> void:
	OS.add_logger(_errori)
	Game.pause_on_focus_loss = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()

	print("1. La stanza delle pozze tolta mentre lei posa per il riscaldamento")
	var k := _errori.quanti()
	var ris := (load(RISALITA) as PackedScene).instantiate() as Node3D
	ris.set(&"a_richiesta", false)
	add_child(ris)
	ris.call(&"carica_subito")
	var posa := false
	for i in 120:
		await get_tree().process_frame
		if ris.get(&"riscaldo_pozze"):
			posa = true
			break
	check(posa, "lei delle pozze posa per il riscaldamento")
	var pozze: Variant = ris.get(&"pozze")
	check(is_instance_valid(pozze), "c'è la stanza delle pozze")
	# (senza richiesta e senza giocatore la Risalita le rimetterebbe subito: il suo _process si ferma, i lavori in
	# corso vanno avanti. Tolte con call_deferred, dopo che la posa ha già guardato in questo fotogramma: al
	# fotogramma dopo la stanza è liberata, come nel collaudo; tolte prima, la posa vedeva la stanza fuori
	# dall'albero ma non ancora liberata e l'errore non usciva)
	ris.set_process(false)
	ris.call_deferred(&"_togli_stanze")
	await _frames(60)
	check(not is_instance_valid(pozze), "la stanza è liberata")
	check(not ris.get(&"riscaldo_pozze"), "il riscaldamento è finito")
	_senza_errori(k, "stanza tolta a metà della posa")

	print("2. Le funzioni chiamate dopo un await o con call_deferred, con un nodo già liberato")
	# (con call_deferred: un errore nei parametri di una chiamata diretta fermerebbe anche il test)
	for nome in [&"_rifai_se_interrotta", &"_riscalda_lei_delle_pozze", &"_riscalda_squalo_del_fiume"]:
		k = _errori.quanti()
		var morto := Node3D.new()
		morto.free()
		ris.call_deferred(nome, morto)
		await _frames(2)
		_senza_errori(k, "%s con un nodo già liberato" % nome)
		k = _errori.quanti()
		var morto2 := Node3D.new()
		add_child(morto2)
		ris.call_deferred(nome, morto2)
		morto2.free()
		await _frames(2)
		_senza_errori(k, "%s col nodo liberato prima che la chiamata parta" % nome)

	ris.queue_free()
	await _frames(5)
	_fine()


func _fine() -> void:
	OS.remove_logger(_errori)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
