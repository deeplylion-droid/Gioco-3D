extends Node
## Scrive le due partenze di F9 delle quinte (res://assets/prova/camerini.json e passerella.json). Lo stato del gioco è quello
## della partenza «pozze» con la stanza delle pozze risolta (presa da «sala_buio»); checkpoint, posto e ordine li dà il gioco.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/genera_partenze_quinte.gd

const PARTENZE := {"camerini": "CheckpointPorta", "passerella": "CheckpointSegnoA"}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	while GameState.player == null or get_tree().current_scene == null or get_tree().current_scene.find_child("ZonaQuinte", true, false) == null:
		await get_tree().process_frame
	var zona := get_tree().current_scene.find_child("ZonaQuinte", true, false) as ZonaQuinte
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	GameState.snapshot["order"] = 148
	GameState.player.teleport(ZonaQuinte.PORTA + Vector3(0.0, 0.05, -1.1))
	while not AttesaZone.e_pronta(&"show_quinte"):
		await get_tree().process_frame
	zona.quinte._accendi_checkpoint()
	var errori := 0
	for id: String in PARTENZE:
		var cp := zona.quinte.get_node(PARTENZE[id]) as Checkpoint
		var f := -cp.get_spawn_transform().basis.z
		GameState.player.teleport(cp.global_position, atan2(-f.x, -f.z), 0.0)
		var chiave := GameState.persist_key(cp)
		for i in 120:
			await get_tree().physics_frame
			if String(GameState.snapshot.get("checkpoint", "")) == chiave:
				break
		if String(GameState.snapshot.get("checkpoint", "")) != chiave:
			errori += 1
			printerr("  NO %s: il checkpoint non si è acceso" % id)
			continue
		var s := MenuProva.istantanea("pozze")
		var dopo := MenuProva.istantanea("sala_buio")
		for k: String in dopo["objects"]:
			if k.begins_with("Risalita/StanzaPozze"):
				s["objects"][k] = dopo["objects"][k]
		var g: Dictionary = s["player"]
		g["position"] = GameState.snapshot["player"]["position"]
		g["yaw"] = GameState.snapshot["player"]["yaw"]
		s["checkpoint"] = chiave
		s["order"] = GameState.snapshot["order"]
		s["partenza_prova"] = id
		var file := FileAccess.open(MenuProva.CARTELLA + id + ".json", FileAccess.WRITE)
		file.store_string(JSON.stringify(s, " ", false))
		file.close()
		print("  OK  %s.json (%s, ordine %d)" % [id, chiave, s["order"]])
	print("RISULTATO: %d no" % errori)
	get_tree().quit(1 if errori else 0)
