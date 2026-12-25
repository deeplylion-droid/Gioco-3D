extends Node
## Chi suona in un punto del livello vero, dal più forte. Uso: ... -- res://tests/audio/sonda_chi_suona.gd x y z
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var dove := Vector3(float(a[1]), float(a[2]), float(a[3]))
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
	GameState.player.teleport(dove, 0.0, 0.0)
	await get_tree().create_timer(5.0).timeout
	var o: Vector3 = Audio.ascoltatore()
	var r := []
	for t in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for p in get_tree().root.find_children("*", t, true, false):
			if p.playing and p.stream:
				var db: float = p.volume_db
				var d := 0.0
				if p is AudioStreamPlayer3D:
					d = o.distance_to(p.global_position)
					db += minf(20.0 * log(p.unit_size / maxf(d, 0.01)) / log(10.0), p.max_db - p.volume_db)
				var n: String = String(p.get_parent().name) if p.get_parent() is AudioLoop == false else String(p.get_parent().nome) + " su " + String(p.get_parent().get_parent().get_path())
				r.append([db, d, p.bus, p.stream.resource_path.get_file(), n])
	r.sort_custom(func(x, y): return x[0] > y[0])
	for x in r.slice(0, 12):
		print("SUONA %.0f dB a %.1f m, %s, %s, %s" % x)
	get_tree().quit()
