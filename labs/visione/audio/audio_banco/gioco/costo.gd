extends SceneTree
# quanto costa la mistura: lettori 3D veri (ogg del gioco) e riverberi attivi. Uso: -- <lettori> <riverberi>
func _init(): _vai.call_deferred()
func _vai():
	Engine.max_fps = 30
	await process_frame
	var A = root.get_node("Audio"); A.set_process(false); A.ferma_tutto()
	var arg := OS.get_cmdline_user_args(); var nl := int(arg[0]); var nr := int(arg[1])
	var mondo := Node3D.new(); root.add_child(mondo); var cam := Camera3D.new(); mondo.add_child(cam); cam.make_current()
	var bus := []
	for i in maxi(nr, 1):
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; AudioServer.set_bus_name(k, "R%d" % i); bus.append("R%d" % i)
		if nr > 0:
			var r := AudioEffectReverb.new(); r.room_size = 0.8; AudioServer.add_bus_effect(k, r)
			var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 6000.0; AudioServer.add_bus_effect(k, f)
	var nomi := ["res://audio/lei/lei_canto_prima_vicino_01.ogg", "res://audio/ambiente/nave_loop.ogg", "res://audio/effetti/neon_ronzio_loop.ogg", "res://audio/effetti/turbina_loop.ogg"]
	for i in nl:
		var p := AudioStreamPlayer3D.new(); var s: AudioStreamOggVorbis = load(nomi[i % 4]); s.loop = true
		p.stream = s; p.bus = bus[i % bus.size()]; p.position = Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)); mondo.add_child(p); p.play()
	await create_timer(1.0).timeout
	var t0 := _cpu(); var w0 := Time.get_ticks_msec()
	await create_timer(8.0).timeout
	print("lettori %d riverberi %d: %.1f%% di un nucleo" % [nl, nr, (_cpu() - t0) * 10.0 / float(Time.get_ticks_msec() - w0) * 100.0])
	quit()
func _cpu() -> float:
	var c := FileAccess.get_file_as_bytes("/proc/self/stat").get_string_from_ascii() if false else _leggi()
	var v := c.substr(c.rfind(")") + 2).split(" ")
	return float(v[11]) + float(v[12])
func _leggi() -> String:
	var o := []; OS.execute("cat", ["/proc/%d/stat" % OS.get_process_id()], o); return o[0]
