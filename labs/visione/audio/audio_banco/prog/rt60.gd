extends SceneTree
# misura l'RT60 vero di AudioEffectReverb per vari room_size/damping: un impulso per bus, registrato in coda
var casi := []
var rec := []
func _init():
	for r in [0.0, 0.2, 0.35, 0.5, 0.65, 0.8, 0.86, 0.95, 1.0]:
		for d in [0.35, 0.85]:
			casi.append([r, d])
	_vai.call_deferred()
func _vai():
	await process_frame
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	var b := PackedByteArray(); b.resize(2 * 441)
	b.encode_s16(0, 30000)
	w.data = b
	for i in casi.size():
		AudioServer.add_bus()
		var k := AudioServer.bus_count - 1
		AudioServer.set_bus_name(k, "B%d" % i)
		var e := AudioEffectReverb.new()
		e.room_size = casi[i][0]; e.damping = casi[i][1]; e.dry = 0.0; e.wet = 1.0; e.predelay_msec = 20.0; e.predelay_feedback = 0.0; e.hipass = 0.0
		AudioServer.add_bus_effect(k, e)
		var c := AudioEffectRecord.new()
		AudioServer.add_bus_effect(k, c)
		rec.append(c)
	await process_frame
	for c in rec: c.set_recording_active(true)
	await create_timer(0.2).timeout
	for i in casi.size():
		var p := AudioStreamPlayer.new()
		p.stream = w; p.bus = "B%d" % i
		root.add_child(p); p.play()
	await create_timer(9.0).timeout
	for i in casi.size():
		rec[i].set_recording_active(false)
		var s: AudioStreamWAV = rec[i].get_recording()
		if s == null:
			print("vuoto ", i); continue
		s.save_to_wav("user://r_%.2f_%.2f.wav" % casi[i])
	print("fatto ", ProjectSettings.globalize_path("user://"), " driver ", AudioServer.get_driver_name(), " mix ", AudioServer.get_mix_rate())
	quit()
