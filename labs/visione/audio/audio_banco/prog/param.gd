extends SceneTree
func _init(): _vai.call_deferred()
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * minf(1.0, i / 4410.0) * sin(TAU * hz * i / 44100.0)))
	w.data = b; return w
func _vai():
	await process_frame
	var casi := {"room_size": [0.95, 0.2], "wet": [0.35, 0.08], "damping": [0.5, 0.35], "predelay_msec": [30.0, 12.0], "hipass": [0.0, 0.2], "spread": [1.0, 0.4]}
	var rec := {}; var riv := {}
	for c in casi:
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; AudioServer.set_bus_name(k, c)
		var r := AudioEffectReverb.new(); r.room_size = 0.95; r.wet = 0.35; r.damping = 0.5; r.predelay_msec = 30.0; r.predelay_feedback = 0.0
		AudioServer.add_bus_effect(k, r); riv[c] = r
		var e := AudioEffectRecord.new(); AudioServer.add_bus_effect(k, e); rec[c] = e
		var p := AudioStreamPlayer.new(); p.stream = seno(330.0, 7.0); p.bus = c; root.add_child(p); e.set_recording_active(true); p.play()
	await create_timer(3.0).timeout
	for c in casi: create_tween().tween_property(riv[c], c, casi[c][1], 0.8)
	await create_timer(2.5).timeout
	for c in casi:
		rec[c].set_recording_active(false); rec[c].get_recording().save_to_wav("user://q_%s.wav" % c)
	quit()
