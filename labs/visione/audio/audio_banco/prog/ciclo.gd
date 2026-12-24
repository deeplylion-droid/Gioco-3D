extends SceneTree
func _init(): _vai.call_deferred()
func _vai():
	await process_frame
	var rec := {}
	for c in ["ciclo_oggi", "ciclo_battute"]:
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; AudioServer.set_bus_name(k, c)
		var e := AudioEffectRecord.new(); AudioServer.add_bus_effect(k, e); rec[c] = e
		var s := AudioStreamOggVorbis.load_from_file("res://%s.ogg" % c); s.loop = true
		if c == "ciclo_battute":
			s.bpm = 60.0; s.beat_count = 4
		var p := AudioStreamPlayer.new(); p.stream = s; p.bus = c; root.add_child(p); e.set_recording_active(true); p.play()
	await create_timer(14.0).timeout
	for c in rec:
		rec[c].set_recording_active(false); rec[c].get_recording().save_to_wav("user://%s.wav" % c)
	quit()
