extends Node
## CI: {"nome": "La dieta della memoria: i dati del rimbalzo solo coi preset che lo usano, l'atlante delle sonde a 16", "fps": 0}
## docs/visione/reparti/tecnica.md, 3.1. Le stanze degli interni e dei tecnici: a gi 0 nessun VoxelGI ha i dati, riacceso
## li riprende dal thread, rispento li lascia andare (nessuno li tiene: nemmeno LuciBianche).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tecnica/test_dieta.gd

const SCENE := ["res://scenes/interni/interni.tscn", "res://scenes/tecnici/tecnici.tscn"]
## Le sonde accese insieme non possono essere più dei posti dell'atlante.
const POSTI_SONDE := 16

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	check(int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count")) == POSTI_SONDE,
			"l'atlante delle sonde ha %d posti" % POSTI_SONDE)
	for scena in SCENE:
		var nome: String = scena.get_file()
		Grafica.imposta("gi", 0)
		var n := (load(scena) as PackedScene).instantiate()
		get_tree().root.add_child(n)
		await _frames(5)
		var gi := n.find_children("GI_*", "VoxelGI", true, false)
		check(gi.size() > 0 and gi.all(func(g): return DatiGI.percorso(g) != ""), "%s: %d griglie, tutte coi dati cotti" % [nome, gi.size()])
		check(gi.all(func(g): return g.data == null), "%s: senza rimbalzo nessun dato in memoria" % nome)
		Grafica.imposta("gi", 1)
		for i in 600:
			await get_tree().process_frame
			if gi.all(func(g): return g.data != null):
				break
		check(gi.all(func(g): return g.data != null and g.visible), "%s: riacceso, i dati tornano" % nome)
		var deboli: Array = gi.map(func(g): return weakref(g.data))
		Grafica.imposta("gi", 0)
		await _frames(5)
		check(deboli.all(func(w): return w.get_ref() == null), "%s: rispento, la memoria torna libera" % nome)
		var sonde := n.find_children("*", "ReflectionProbe", true, false).size()
		check(sonde <= POSTI_SONDE, "%s: %d sonde, stanno nell'atlante" % [nome, sonde])
		n.queue_free()
		await _frames(5)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(0 if _no == 0 else 1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
