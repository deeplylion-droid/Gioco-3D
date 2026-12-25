extends Node
## Sonda per la regia: dove stanno (nel mondo) i nodi il cui nome contiene una delle parole date, con ingombro e corpi.
## ... sonda_regia.gd <scena> parola,parola,... [quanti per parola]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	get_tree().change_scene_to_file(a[1])
	for i in 240:
		await get_tree().process_frame
		if GameState.player and i > 30:
			break
	var parole := a[2].split(",")
	var quanti := int(a[3]) if a.size() > 3 else 12
	var conta := {}
	var pila: Array[Node] = [get_tree().current_scene]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		if not n is Node3D:
			continue
		for w in parole:
			if String(n.name).to_lower().contains(w):
				conta[w] = int(conta.get(w, 0)) + 1
				if conta[w] > quanti:
					break
				var b := Vista.ingombro(n as Node3D)
				print("N %s | %s | pos %s | rot %s | ing %s..%s | corpi %d" % [get_tree().current_scene.get_path_to(n), n.get_class(),
						(n as Node3D).global_position.snapped(Vector3.ONE * 0.01), (n as Node3D).global_rotation_degrees.round(),
						b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01), n.find_children("*", "CollisionObject3D", true, false).size() + int(n is CollisionObject3D)])
				break
	print("CONTA ", conta)
	get_tree().quit()
