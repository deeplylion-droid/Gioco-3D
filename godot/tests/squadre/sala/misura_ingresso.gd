extends Node
## Il fotogramma in cui la sala entra in scena, pezzo per pezzo: quanto costano la creazione, l'ingresso di ogni nodo nell'albero
## e il suo _ready, poi la durata dei fotogrammi dopo (le cose in differita). Stampa i più lenti.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/sala/misura_ingresso.gd [quanti=25]

var _t := 0
var _entra := {}
var _pronto := {}
var _via := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	if FileAccess.file_exists("res://scripts/ui/menu/precarica_sala.gd"):
		for f in Innesti.di(&"sala") if Innesti.has_method(&"di") else []:
			load(f)
	var t0 := Time.get_ticks_usec()
	var pac := load("res://scenes/sala_principale.tscn") as PackedScene
	print("I lettura %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await get_tree().process_frame
	t0 = Time.get_ticks_usec()
	var l := pac.instantiate()
	print("I creazione %.0f ms, %d nodi" % [(Time.get_ticks_usec() - t0) / 1000.0, l.find_children("*", "", true, false).size()])
	for n: Node in [l] + l.find_children("*", "", true, false):
		_via[n] = String(l.get_path_to(n))
		n.tree_entered.connect(_segna.bind(n, _entra), CONNECT_ONE_SHOT)
		n.ready.connect(_segna.bind(n, _pronto), CONNECT_ONE_SHOT)
	await get_tree().process_frame
	t0 = Time.get_ticks_usec()
	_t = t0
	get_tree().root.add_child(l)
	get_tree().current_scene = l
	var tutto := (Time.get_ticks_usec() - t0) / 1000.0
	print("I ingresso %.0f ms: entrare %.0f, _ready %.0f" % [tutto, _somma(_entra), _somma(_pronto)])
	var quanti := 25
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quanti="):
			quanti = int(a.trim_prefix("quanti="))
	for d: Array in [["entrare", _entra], ["_ready", _pronto]]:
		var ks: Array = d[1].keys()
		ks.sort_custom(func(a, b): return d[1][a] > d[1][b])
		for k in ks.slice(0, quanti):
			var s := (k as Node).get_script() as Script if is_instance_valid(k) else null
			print("I %-8s %7.1f ms  %s  %s" % [d[0], d[1][k] / 1000.0, _via[k], s.resource_path.get_file() if s else (k as Node).get_class()])
	var riga := []
	var tf := Time.get_ticks_usec()
	for i in 200:
		await get_tree().process_frame
		var o := Time.get_ticks_usec()
		if o - tf > 40000:
			riga.append("%d: %.0f" % [i, (o - tf) / 1000.0])
		tf = o
	print("I fotogrammi dopo, sopra i 40 ms: ", ", ".join(riga))
	get_tree().quit()


func _segna(n: Node, dove: Dictionary) -> void:
	var o := Time.get_ticks_usec()
	dove[n] = o - _t
	_t = Time.get_ticks_usec()


func _somma(d: Dictionary) -> float:
	var s := 0.0
	for k in d:
		s += d[k]
	return s / 1000.0
