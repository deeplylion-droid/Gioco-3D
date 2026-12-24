extends SceneTree
func _init(): _vai.call_deferred()
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * sin(TAU * hz * i / 44100.0)))
	w.data = b; return w
func _vai():
	await process_frame
	var o := []
	for caso in [[-20.0, 2.0], [-20.0, 4.0], [-12.0, 1.5], [-30.0, 2.0]]:
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; AudioServer.set_bus_name(k, "C%d" % k)
		var c := AudioEffectCompressor.new(); c.threshold = caso[0]; c.ratio = caso[1]; c.attack_us = 2000; c.release_ms = 100; AudioServer.add_bus_effect(k, c)
		var p := AudioStreamPlayer.new(); p.stream = seno(500.0, 2.0, db_to_linear(-6.0)); p.bus = "C%d" % k; root.add_child(p); p.play(); o.append([k, caso])
	await create_timer(1.2).timeout
	for q in o:
		var picco: float = AudioServer.get_bus_peak_volume_left_db(q[0], 0); var sopra: float = -6.0 - float(q[1][0])
		print("soglia %.0f rapporto %.1f: ingresso -6, atteso %.1f, uscita %.1f" % [q[1][0], q[1][1], -6.0 - sopra * (1.0 - 1.0 / q[1][1]), picco])
	quit()
