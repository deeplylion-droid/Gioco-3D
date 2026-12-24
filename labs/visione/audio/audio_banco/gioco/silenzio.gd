extends SceneTree
# Audio.silenzio() provato sul codice audio vero: un AudioEffectAmplify in coda al bus Mondo, attacco 0,12 s
func _init(): _vai.call_deferred()
func _vai():
	await process_frame
	var A = root.get_node("Audio"); AudioLoop.forza_riproduzione(true)
	var scena := Node3D.new(); root.add_child(scena); current_scene = scena
	scena.add_child(Tempesta.new())
	var p := Player.new(); scena.add_child(p); var c := Camera3D.new(); p.add_child(c); c.make_current(); root.get_node("GameState").player = p
	var am := AudioEffectAmplify.new(); AudioServer.add_bus_effect(AudioServer.get_bus_index("Mondo"), am)
	var r := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, r)
	await create_timer(6.0).timeout
	r.set_recording_active(true)
	await create_timer(4.0).timeout
	A.suona(&"lei_canto_prima_vicino", Vector3(0, 0, -3))
	await create_timer(3.0).timeout
	create_tween().tween_property(am, ^"volume_db", -70.0, 0.12)
	await create_timer(0.72).timeout
	am.volume_db = 0.0
	A.suona(&"lei_insegue_grata", Vector3(0, 0, -2))
	await create_timer(3.0).timeout
	r.set_recording_active(false); r.get_recording().save_to_wav("user://silenzio.wav"); A.ferma_tutto(); quit()
