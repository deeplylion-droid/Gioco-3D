extends SceneTree
## Avvia uno script di test (un Node) come figlio della radice, così sopravvive ai cambi
## di scena (morte e ripartenza ricaricano il livello).
## Lo script viene caricato a runtime: gli script che usano gli autoload (GameState) non si
## possono compilare prima che gli autoload esistano.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_mechanics.gd
## Quando comincia a chiudersi con la riga RISULTATO verde scrive su stderr «PROVA FINITA: verde»: se poi Godot crolla liberando la
## memoria (il renderer finto di --headless, docs/tecnico/crash_renderer_finto.md) l'involucro della CI sa che la prova era riuscita.


## Legge quello che la prova stampa: il risultato, e se qualche controllo è caduto.
class Esito extends Logger:
	var verde := false
	var caduti := 0
	var _m := Mutex.new()

	func _log_message(message: String, _error: bool) -> void:
		_m.lock()
		if message.begins_with("RISULTATO"):
			verde = message.contains(" 0 falliti") or message.contains("tutto a posto") or message.contains(" 0 no")
		elif message.begins_with("  FALLITO") or message.begins_with("  KO") or message.begins_with("  NO "):
			caduti += 1
		_m.unlock()


var _esito := Esito.new()


func _initialize() -> void:
	OS.add_logger(_esito)
	root.tree_exiting.connect(func() -> void:
		if _esito.verde and _esito.caduti == 0:
			printerr("PROVA FINITA: verde"))
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() > 0 else "res://tests/test_mechanics.gd"
	var script: GDScript = load(path)
	# (uno script che non compila si carica lo stesso: senza questo il test restava fermo fino al limite di tempo)
	if script == null or not script.can_instantiate():
		printerr("Script di test non trovato o che non compila: ", path)
		quit(2)
		return
	var node: Node = script.new()
	node.name = "TestRunner"
	# REGIA=spenta: la luce di prima della 0.7 (RegiaLuce.attiva falso), per vedere le stanze nuove con l'ambiente e le lampade di com'era
	if OS.get_environment("REGIA") == "spenta":
		(func() -> void: root.get_node(^"RegiaLuce").set(&"attiva", false)).call_deferred()
	root.add_child.call_deferred(node)
