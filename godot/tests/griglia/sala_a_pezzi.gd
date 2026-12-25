extends Node
## La sala entrata dalla schermata di caricamento (a pezzi, partita nuova) contro la stessa sala entrata intera: ogni nodo 3D sta nello
## stesso posto? Trova tutto quello che si appoggia, si cerca o si costruisce troppo presto (la Polaroid dell'area bimbi, 25 dicembre).
## Uso: MODO=pezzi|intera FILE=/dove.json godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/griglia/sala_a_pezzi.gd
## (i suoni staccati dalla loro fonte sono voluti: passano dai varchi, addons/audio/stanze.gd)
## e poi godot/tests/griglia/sala_a_pezzi.py pezzi.json intera.json


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	seed(7)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.valori["qualita_provata"] = true
	var a_pezzi := OS.get_environment("MODO") != "intera"
	get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn" if a_pezzi else "res://scenes/sala_principale.tscn")
	var t0 := Time.get_ticks_msec()
	if a_pezzi:
		while not CodaSala.attiva and Time.get_ticks_msec() - t0 < 240000:
			await get_tree().process_frame
		while CodaSala.attiva:
			await get_tree().process_frame
	else:
		while get_tree().current_scene == null or GameState.player == null:
			await get_tree().process_frame
	for i in 900:
		await get_tree().process_frame
	var l := get_tree().current_scene
	print("scena %s, giocatore %s" % [l.scene_file_path, GameState.player.global_position])
	for n: Node3D in l.find_children("*", "AudioStreamPlayer3D", true, false):
		var su := n.get_parent() as Node3D
		if su and n.global_position.distance_to(su.global_position) > 0.1:
			print("SUONO STACCATO %s: locale %s, a parte %s, padre %s, vero %s, da capo %s" % [l.get_path_to(n), n.position, n.top_level, su.global_position, n.global_position,
					su.global_transform * n.position])
	var tutti := {}
	for n: Node in l.find_children("*", "", true, false):
		if n is Node3D:
			var t := (n as Node3D).global_transform
			var e := t.basis.get_euler()
			var altro := [int((n as Node3D).is_visible_in_tree())]
			if n is Light3D:
				altro.append_array([snappedf((n as Light3D).light_energy, 0.01), int((n as Light3D).shadow_enabled)])
			if n is MeshInstance3D:
				altro.append((n as MeshInstance3D).mesh.get_surface_count() if (n as MeshInstance3D).mesh else 0)
			if n is CollisionShape3D:
				altro.append(int((n as CollisionShape3D).disabled))
			if n is MultiMeshInstance3D:
				altro.append((n as MultiMeshInstance3D).multimesh.instance_count if (n as MultiMeshInstance3D).multimesh else 0)
			tutti[String(l.get_path_to(n))] = [t.origin.x, t.origin.y, t.origin.z, e.x, e.y, e.z, t.basis.get_scale().length(), altro, n.get_class()]
	var f := FileAccess.open(OS.get_environment("FILE"), FileAccess.WRITE)
	f.store_string(JSON.stringify(tutti))
	f.close()
	print("NODI %d" % tutti.size())
	OS.kill(OS.get_process_id())
