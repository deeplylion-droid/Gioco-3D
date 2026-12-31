extends Node
## (di lavoro) La traccia del suono della scena dello squalo, per il video (tests/video_risveglio.gd): il livello vero gira senza schermo a velocità vera, e
## un registratore sul bus generale prende tutto quello che si sente. Accanto al suono scrive a che punto della registrazione è ogni secondo della scena.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/suono_risveglio.gd <cartella>      (senza --fixed-fps)

const LEVEL := "res://scenes/interni/interni.tscn"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var cartella: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 60:
		await get_tree().process_frame
	Engine.max_fps = 60
	for i in AudioServer.bus_count:
		print("bus %s: %.1f dB%s" % [AudioServer.get_bus_name(i), AudioServer.get_bus_volume_db(i), " MUTO" if AudioServer.is_bus_mute(i) else ""])
	var registra := AudioEffectRecord.new()
	registra.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, registra)
	var level := get_tree().current_scene
	var s := level.get_node("Gioco/RisveglioSqualo") as RisveglioSqualo
	var suoni: Array = []
	var a := get_node(^"/root/Audio")
	var punti: Array = []
	var t0 := Time.get_ticks_usec()
	a.connect(&"suono_partito", func(nome: StringName, dove: Variant) -> void: suoni.append([float(s.get(&"_t")), String(nome), str(dove), (Time.get_ticks_usec() - t0) / 1e6]))
	registra.set_recording_active(true)
	t0 = Time.get_ticks_usec()
	level.call(&"fai_risveglio", GameState.player, true)
	var fatto := [false]
	s.finito.connect(func() -> void: fatto[0] = true)
	while not fatto[0]:
		await get_tree().process_frame
		punti.append([float(s.get(&"_t")), (Time.get_ticks_usec() - t0) / 1e6])
	for i in 60:
		await get_tree().process_frame
	var durata := (Time.get_ticks_usec() - t0) / 1e6
	registra.set_recording_active(false)
	var w := registra.get_recording()
	w.save_to_wav(cartella.path_join("scena.wav"))
	var f := FileAccess.open(cartella.path_join("scena.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"durata": durata, "registrati": w.get_length(), "frequenza": w.mix_rate, "punti": punti, "suoni": suoni}))
	f.close()
	print("RISULTATO suono: %.2f s veri, %.2f s registrati, %d suoni" % [durata, w.get_length(), suoni.size()])
	Game.esci()
