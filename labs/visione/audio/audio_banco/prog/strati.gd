extends SceneTree
# (A) un'area per categoria, stesso volume, strati di fisica diversi: il diretto resta sul bus della categoria, il riverbero e' uno
# (B) il muro come filtro della singola sorgente (attenuation_filter_*, emission_angle_*), senza bus in piu'
# (C) lo stesso filtro mosso a suono acceso: fa scatti?
func _init(): _vai.call_deferred()
func onda(n: int, f: Callable) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * f.call(i)))
	w.data = b; return w
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	return onda(int(sec * 44100), func(i): return amp * sin(TAU * hz * i / 44100.0))
func rumore(sec: float, amp := 0.25) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new(); r.seed = 7
	return onda(int(sec * 44100), func(_i): return r.randf_range(-amp, amp))
func bus(nome: String, manda := "Master") -> int:
	AudioServer.add_bus(); var k := AudioServer.bus_count - 1
	AudioServer.set_bus_name(k, nome); AudioServer.set_bus_send(k, manda); return k
func picco(n: String) -> float: return AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(n), 0)
func area(mondo: Node3D, forma: Shape3D, dove: Vector3, strato: int, b: StringName) -> Area3D:
	var ar := Area3D.new(); var cs := CollisionShape3D.new(); cs.shape = forma; ar.add_child(cs); ar.position = dove
	ar.collision_layer = 1 << strato; ar.collision_mask = 0; ar.monitoring = false
	ar.audio_bus_override = true; ar.audio_bus_name = b
	ar.reverb_bus_enabled = true; ar.reverb_bus_name = &"Riv"; ar.reverb_bus_amount = 0.5; ar.reverb_bus_uniformity = 0.0
	mondo.add_child(ar); return ar
func _vai():
	await process_frame
	var mondo := Node3D.new(); root.add_child(mondo); current_scene = mondo
	var cam := Camera3D.new(); mondo.add_child(cam); cam.make_current()
	for n in ["Riv", "Stanza", "Lei", "Altro"]: bus(n)
	var bx := BoxShape3D.new(); bx.size = Vector3(6, 6, 6)
	area(mondo, bx, Vector3(20, 0, 0), 28, &"Stanza"); area(mondo, bx, Vector3(20, 0, 0), 29, &"Lei")
	for i in 5: await physics_frame
	for caso in [["mondo, maschera 28", 1 << 28], ["lei, maschera 29", 1 << 29], ["nessuna maschera", 0]]:
		var s := AudioStreamPlayer3D.new(); s.stream = seno(500.0, 1.0); s.bus = &"Altro"; s.unit_size = 20.0; s.area_mask = caso[1]; s.position = Vector3(20, 0, 0); mondo.add_child(s); s.play()
		await create_timer(0.5).timeout
		print("A ", caso[0], ": Stanza %.1f  Lei %.1f  Altro %.1f  Riv %.1f" % [picco("Stanza"), picco("Lei"), picco("Altro"), picco("Riv")])
		s.queue_free(); await create_timer(0.6).timeout
	# --- B
	var kp := bus("Prova"); var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(kp, rec)
	var ru := rumore(1.6)
	var casi := {"libero": [20500.0, 0.0, 0.0, 0.0], "muro1": [1200.0, -24.0, -14.0, -5.0], "muro2": [450.0, -40.0, -34.0, -10.0], "vetro": [900.0, -30.0, -24.0, -7.0]}
	for dist in [1.5, 9.0]:
		for nome in casi:
			var c: Array = casi[nome]
			var s := AudioStreamPlayer3D.new(); s.stream = ru; s.bus = &"Prova"; s.unit_size = 6.0; s.position = Vector3(0, 0, -dist)
			s.attenuation_filter_cutoff_hz = c[0]; s.attenuation_filter_db = c[1]; s.volume_db = c[3]
			if c[2] < 0.0: s.emission_angle_enabled = true; s.emission_angle_degrees = 0.1; s.emission_angle_filter_attenuation_db = c[2]; s.rotation.y = 0.0
			mondo.add_child(s); rec.set_recording_active(true); s.play()
			await create_timer(1.4).timeout
			rec.set_recording_active(false); rec.get_recording().save_to_wav("user://st_%s_%d.wav" % [nome, int(dist * 10)]); s.queue_free(); await create_timer(0.3).timeout
	# --- C
	var q := AudioStreamPlayer3D.new(); q.stream = seno(2600.0, 6.0); q.bus = &"Prova"; q.unit_size = 6.0; q.position = Vector3(0, 0, -5.0); q.emission_angle_enabled = true; q.emission_angle_degrees = 0.1
	q.attenuation_filter_cutoff_hz = 5000.0; q.attenuation_filter_db = -1.0; q.emission_angle_filter_attenuation_db = 0.0
	mondo.add_child(q); rec.set_recording_active(true); q.play()
	await create_timer(1.5).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(q, ^"attenuation_filter_cutoff_hz", 450.0, 0.25); tw.tween_property(q, ^"emission_angle_filter_attenuation_db", -34.0, 0.25); tw.tween_property(q, ^"volume_db", -10.0, 0.25)
	await create_timer(1.5).timeout
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(q, ^"attenuation_filter_cutoff_hz", 5000.0, 0.25); tw2.tween_property(q, ^"emission_angle_filter_attenuation_db", 0.0, 0.25); tw2.tween_property(q, ^"volume_db", 0.0, 0.25)
	await create_timer(1.5).timeout
	rec.set_recording_active(false); rec.get_recording().save_to_wav("user://st_spazzata.wav")
	quit()
