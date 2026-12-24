extends SceneTree
func _init(): _vai.call_deferred()
func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * sin(TAU * hz * i / 44100.0)))
	w.data = b; return w
func _vai():
	await process_frame
	var mondo := Node3D.new(); root.add_child(mondo); current_scene = mondo
	var cam := Camera3D.new(); mondo.add_child(cam); cam.make_current()
	for n in ["Riv", "Secco", "Forzato"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	var ar := Area3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(6, 6, 6); cs.shape = bx; ar.add_child(cs)
	ar.position = Vector3(20, 0, 0); mondo.add_child(ar)
	ar.reverb_bus_enabled = true; ar.reverb_bus_name = &"Riv"; ar.reverb_bus_amount = 0.8; ar.reverb_bus_uniformity = 0.0
	for i in 5: await physics_frame
	var q := PhysicsPointQueryParameters3D.new(); q.position = Vector3(20, 0, 0); q.collide_with_areas = true; q.collide_with_bodies = false; q.collision_mask = 1
	print("area trovata: ", cam.get_world_3d().direct_space_state.intersect_point(q).size(), " nome bus ", ar.reverb_bus_name)
	for caso in [["fuori", 3.0, 0.0, false], ["dentro unif 0", 20.0, 0.0, false], ["dentro unif 0.5", 20.0, 0.5, false], ["dentro, bus dell'area", 20.0, 0.0, true]]:
		ar.reverb_bus_uniformity = caso[2]; ar.audio_bus_override = caso[3]; ar.audio_bus_name = &"Forzato"
		await physics_frame
		var s := AudioStreamPlayer3D.new(); s.stream = seno(500.0, 1.0); s.bus = &"Secco"; s.unit_size = 20.0; print("  area_mask di serie ", s.area_mask); s.area_mask = 1; s.position = Vector3(caso[1], 0, 0); mondo.add_child(s); s.play()
		await create_timer(0.5).timeout
		var o := []
		for n in ["Secco", "Riv", "Forzato"]:
			o.append("%s %.1f" % [n, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(n), 0)])
		print(caso[0], ": ", o)
		await create_timer(0.8).timeout
	quit()
