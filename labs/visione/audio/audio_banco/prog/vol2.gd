extends SceneTree
func _init(): _vai.call_deferred()
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * minf(1.0, i / 4410.0) * sin(TAU * hz * i / 44100.0)))
	w.data = b; return w
func _vai():
	await process_frame
	# tre modi di abbassare di 13 dB in 0,8 s: volume del bus, volume del lettore, taglio del filtro
	var rec := {}; var pl := {}
	for c in ["bus", "lettore", "filtro", "amplify"]:
		AudioServer.add_bus(); var o := AudioServer.bus_count - 1; AudioServer.set_bus_name(o, "O_" + c)
		var e := AudioEffectRecord.new(); AudioServer.add_bus_effect(o, e); rec[c] = e
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; AudioServer.set_bus_name(k, c); AudioServer.set_bus_send(k, "O_" + c)
		var p := AudioStreamPlayer.new(); p.stream = seno(330.0, 6.0); p.bus = c; root.add_child(p); pl[c] = p; e.set_recording_active(true); p.play()
	var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 18000.0; AudioServer.add_bus_effect(AudioServer.get_bus_index("filtro"), f)
	var am := AudioEffectAmplify.new(); AudioServer.add_bus_effect(AudioServer.get_bus_index("amplify"), am)
	await create_timer(2.5).timeout
	create_tween().tween_property(am, ^"volume_db", -13.0, 0.8)
	create_tween().tween_method(func(v): AudioServer.set_bus_volume_db(AudioServer.get_bus_index("bus"), v), 0.0, -13.0, 0.8)
	create_tween().tween_property(pl["lettore"], ^"volume_db", -13.0, 0.8)
	create_tween().tween_property(f, ^"cutoff_hz", 500.0, 0.8)
	await create_timer(2.0).timeout
	for c in rec:
		rec[c].set_recording_active(false); rec[c].get_recording().save_to_wav("user://v_%s.wav" % c)
	quit()
