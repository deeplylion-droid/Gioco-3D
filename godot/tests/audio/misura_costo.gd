extends Node
## Quanto costa l'audio al processore, nella sala vera: i millisecondi di Audio._process per fotogramma, e il processo intero.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/misura_costo.gd [--audio-vecchio]
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioLoop.forza_riproduzione(true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and get_tree().current_scene and get_tree().current_scene.scene_file_path.ends_with("sala_principale.tscn"):
			break
	Nave.attiva = true
	await get_tree().create_timer(2.0).timeout
	GameState.player.teleport(Vector3(0, 0.05, 8), 0.0, 0.0)
	await get_tree().create_timer(4.0).timeout
	Audio.set_process(false)
	var t := 0
	var peggio := 0
	for i in 600:
		await get_tree().process_frame
		var a := Time.get_ticks_usec()
		Audio._process(1.0 / 60.0)
		var d := Time.get_ticks_usec() - a
		t += d
		peggio = maxi(peggio, d)
	for n in ["stanze", "respiro", "acqua", "corpo", "orchestra", "bimbi", "nascosta"]:
		if Audio.get(n):
			var a := Time.get_ticks_usec()
			for i in 300:
				Audio.get(n).aggiorna(1.0 / 60.0)
			print("  COSTO ", n, " %.3f ms" % ((Time.get_ticks_usec() - a) / 300000.0))
	print("COSTO Audio._process %.3f ms in media, %.2f al peggio" % [t / 600.0 / 1000.0, peggio / 1000.0])
	get_tree().quit()
