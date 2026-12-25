extends Node
## Test: la ripartenza nella risalita col thread che sta ancora caricando le stanze (correzione del 17 dicembre,
## docs/tecnico/thread/LEGGIMI.md). GameState.respawn toglie il giocatore e aspetta a fotogrammi i caricamenti nel
## thread; intanto RisalitaGioco, senza giocatore, vuole le stanze subito (_carica_subito). Prima lì il thread
## principale chiamava load_threaded_get con le stanze ancora in caricamento: un caricamento che aveva bisogno del thread
## principale lo fermava per sempre (prova di rottura: 1 volta su 33). Col thread rallentato apposta
## (Game.ritardo_thread_test, come test_attesa_zone):
## - chieste subito (carica_subito, strumenti e prove) le stanze non si costruiscono prima che il thread le dia per
##   caricate (nessuna load_threaded_get prima di THREAD_LOAD_LOADED): si aspetta a fotogrammi;
## - la ripartenza arriva in fondo e nella sala nuova le stanze ci sono; si stampa quanto ha aspettato.
## A tempo vero (senza --fixed-fps), come il thread.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_risalita_ripartenza_thread.gd

const SCENA := "res://scenes/sala_principale.tscn"
const SCENA_FIUME := "res://scenes/risalita/fiume.tscn"
const RITARDO := 6.0

var level: Node
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _run() -> void:
	# (la strada di prima della 0.8.0: qui le rapide, che vengono prima del fiume, non servono)
	Engine.set_meta(&"senza_rapide", true)
	Game.pause_on_focus_loss = false
	Engine.set_meta(&"precarica_torre_spento", true)
	GameState.reset_progress()
	get_tree().change_scene_to_file(SCENA)
	await _aspetta_livello()
	var ris := level.get_node(^"Risalita")
	GameState.imposta_luci(GameState.Luci.FLASH)
	await _secondi(1.2)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _secondi(1.0)
	check(ris.get(&"fiume") == null, "all'inizio le stanze della risalita non ci sono")

	print("Il checkpoint della sala pompe: le stanze si chiedono al thread (rallentato a %.0f s)" % RITARDO)
	Game.ritardo_thread_test = RITARDO
	GameState.capture_snapshot("prova_sala_pompe", 60, GameState.player.global_transform)
	var f := 0
	var t_richiesta := Time.get_ticks_msec()
	while not bool(ris.get(&"_in_caricamento")) and f < 600:
		await get_tree().process_frame
		f += 1
	check(bool(ris.get(&"_in_caricamento")), "le stanze sono chieste al thread")

	print("Le stanze chieste subito (carica_subito, come strumenti e prove) col thread ancora in corso")
	var t0 := Time.get_ticks_msec()
	ris.call(&"carica_subito")
	var prima_del_thread := false
	var comparse := false
	# (col thread rallentato le richieste risultano in corso per RITARDO s dalla richiesta: le stanze che compaiono prima
	# sono state prese con load_threaded_get mentre il thread le dava ancora in corso)
	while Time.get_ticks_msec() - t0 < 60000 and not comparse:
		if ris.get(&"fiume") != null:
			comparse = true
			var dalla_richiesta := (Time.get_ticks_msec() - t_richiesta) / 1000.0
			prima_del_thread = dalla_richiesta < RITARDO * 0.95
			print("    le stanze compaiono %.1f s dopo la richiesta al thread (che le dà in corso per %.0f s)" % [dalla_richiesta, RITARDO])
		else:
			await get_tree().process_frame
	check(comparse and not prima_del_thread, "nessuna load_threaded_get delle stanze prima che il thread le dia per caricate; le stanze arrivano")

	print("La ripartenza nella risalita col thread che le richiede di nuovo")
	GameState.capture_snapshot("prova_sala_pompe", 60, GameState.player.global_transform)
	t0 = Time.get_ticks_msec()
	GameState.respawn()
	await _aspetta_livello()
	var arrivo := (Time.get_ticks_msec() - t0) / 1000.0
	check(GameState.player != null and is_instance_valid(GameState.player) and not GameState.is_dying,
			"la ripartenza arriva in fondo (%.1f s; aspettati i caricamenti nel thread %.1f s)" % [arrivo, GameState.attesa_ripartenza])
	ris = level.get_node(^"Risalita")
	var t1 := Time.get_ticks_msec()
	while ris.get(&"fiume") == null and Time.get_ticks_msec() - t1 < 60000:
		await get_tree().process_frame
	check(ris.get(&"fiume") != null, "nella sala nuova le stanze ci sono (dopo %.1f s)" % ((Time.get_ticks_msec() - t1) / 1000.0))
	Game.ritardo_thread_test = 0.0
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _secondi(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().process_frame


func _aspetta_livello() -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and not GameState.is_dying and get_tree().current_scene:
			break
	level = get_tree().current_scene
	await _secondi(0.2)
