extends Node
## Quali shader conta il bilancio nella sala, e chi li porta: per decidere cosa togliere quando test_conti sfora.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/nave/sonda_shader_sala.gd

var _chi := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	for i in 40:
		await get_tree().process_frame
	var sala := get_tree().current_scene
	_visita(sala, sala, [sala.get_node(^"Interni"), sala.get_node(^"Tecnici"), sala.get_node(^"Risalita"), GameState.player])
	for k: String in _chi:
		print("SHADER %s <- %s" % [k, _chi[k]])
	print("TOTALE %d" % _chi.size())
	get_tree().quit()


func _visita(n: Node, radice: Node, senza: Array) -> void:
	if n in senza or (n is Node3D and not (n as Node3D).visible):
		return
	var t := {}
	var s := {}
	var c := {}
	for v: String in Bilancio.VOCI:
		c[v] = 0
	if n is GeometryInstance3D:
		Bilancio._geometria(n, c, t, s)
	for k: Variant in s:
		if not _chi.has(str(k)):
			_chi[str(k)] = str(radice.get_path_to(n))
	for f in n.get_children():
		_visita(f, radice, senza)
