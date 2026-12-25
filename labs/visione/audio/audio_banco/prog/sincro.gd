extends SceneTree
func _init(): _vai.call_deferred()
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100; w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * sin(TAU * hz * i / 44100.0)))
	w.data = b; w.loop_end = n; return w
func _vai():
	await process_frame
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "S")
	var am := AudioEffectAmplify.new(); AudioServer.add_bus_effect(1, am)
	var e := AudioEffectRecord.new(); AudioServer.add_bus_effect(1, e)
	var s := AudioStreamSynchronized.new(); s.stream_count = 2
	# due copie in opposizione di fase: se restano in passo al campione, la somma e zero
	var a := seno(441.0, 2.0); var b := seno(441.0, 2.0, -0.3)
	s.set_sync_stream(0, a); s.set_sync_stream(1, b)
	var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "S"; root.add_child(p); e.set_recording_active(true); p.play()
	await create_timer(3.0).timeout
	s.set_sync_stream_volume(1, -60.0)
	await create_timer(1.0).timeout
	e.set_recording_active(false); e.get_recording().save_to_wav("user://sincro.wav")
	print("metodi: ", ClassDB.class_get_method_list("AudioStreamSynchronized", true).map(func(m): return m.name))
	quit()
