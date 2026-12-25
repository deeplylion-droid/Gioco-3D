extends Node
## Quanto è piatta la partita: in ogni checkpoint del livello vero, sette secondi (due e mezzo camminando, il resto fermo), il
## Master registrato in tempo reale. Lo legge assets_src/audio/misura_partita.py.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/banco_partita.gd <parte> <parti> [secondi nome,nome]
## (coi nomi: solo i checkpoint che li contengono, fermi per quei secondi; per vedere se un posto resta piatto a lungo)
const LEVEL := "res://scenes/sala_principale.tscn"
const SOSTA := 7.0


func _ready() -> void:
	_run.call_deferred()


func _aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	var parte := int(arg[1])
	var parti := int(arg[2])
	var sosta := float(arg[3]) if arg.size() > 3 else SOSTA
	var solo := arg[4].split(",") if arg.size() > 4 else PackedStringArray()
	AudioLoop.forza_riproduzione(true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Audio.salva_su_disco = false
	Audio.ripristina_volumi()
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	for i in 3000:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.scene_file_path == LEVEL and GameState.player:
			break
	await _aspetta(1.0)
	var liv := get_tree().current_scene
	if liv.has_node(^"Risalita"):
		liv.get_node(^"Risalita").call(&"carica_subito")
	Nave.attiva = true
	Nave.onde_grandi = false
	await _aspetta(1.0)
	var posti := []
	var visti := {}
	for c in liv.find_children("*", "Area3D", true, false):
		if &"spawn_point" in c and not String(c.name).contains("Buio"):
			var sp: Node3D = c.get(&"spawn_point") if c.get(&"spawn_point") else c
			var k := (sp.global_position / 3.0).round()
			if not visti.has(k) and (solo.is_empty() or Array(solo).any(func(n): return String(c.name).contains(n))):
				visti[k] = true
				posti.append([String(c.name).trim_prefix("Checkpoint"), sp.global_position, sp.global_rotation.y])
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	var t0 := Time.get_ticks_usec()
	var segni := []
	var g: Player = GameState.player
	for i in posti.size():
		if i % parti != parte:
			continue
		g.teleport(posti[i][1] + Vector3.UP * 0.05, posti[i][2], 0.0)
		g.input_enabled = true
		await _aspetta(1.2)
		var a := (Time.get_ticks_usec() - t0) / 1.0e6
		Input.action_press(&"move_forward")
		await _aspetta(2.5)
		Input.action_release(&"move_forward")
		await _aspetta(sosta - 2.5)
		segni.append(["%s · %s" % [Audio.stanze.nome, posti[i][0]], a, (Time.get_ticks_usec() - t0) / 1.0e6])
	var durata := (Time.get_ticks_usec() - t0) / 1.0e6
	rec.set_recording_active(false)
	DirAccess.make_dir_recursive_absolute("user://banco")
	rec.get_recording().save_to_wav("user://banco/partita_%d.wav" % parte)
	var f := FileAccess.open("user://banco/partita_%d.json" % parte, FileAccess.WRITE)
	f.store_string(JSON.stringify({"segni": segni, "durata": durata, "generale_db": AudioServer.get_bus_volume_db(0)}))
	f.close()
	print("PARTITA ", parte, " ", segni.size(), " posti")
	get_tree().quit()
