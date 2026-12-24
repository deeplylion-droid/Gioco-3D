extends SceneTree
# Prove tecniche dell'architettura proposta: cambio di bus a suono acceso (muro/libero), riverbero che cambia stanza,
# ducking con sidechain, riverbero d'area di Area3D
func _init(): _vai.call_deferred()

func seno(hz: float, sec: float, amp := 0.3) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 44100
	var n := int(sec * 44100); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(32767 * amp * sin(TAU * hz * i / 44100.0)))
	w.data = b; return w

func bus(nome: String, manda := "Master") -> int:
	AudioServer.add_bus(); var k := AudioServer.bus_count - 1
	AudioServer.set_bus_name(k, nome); AudioServer.set_bus_send(k, manda); return k

func registra(k: int) -> AudioEffectRecord:
	var r := AudioEffectRecord.new(); AudioServer.add_bus_effect(k, r); return r

func _vai():
	await process_frame
	var mondo := Node3D.new(); root.add_child(mondo)
	var cam := Camera3D.new(); mondo.add_child(cam); cam.make_current()
	# --- 1: muro/libero
	var kt := bus("Prova1"); var r1 := registra(kt)
	var kl := bus("Libero", "Prova1"); var km := bus("Muro", "Prova1")
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 700.0; AudioServer.add_bus_effect(km, lp)
	AudioServer.set_bus_volume_db(km, -5.0)
	var p := AudioStreamPlayer3D.new(); p.stream = seno(440.0, 6.0); p.bus = "Libero"; p.position = Vector3(0, 0, -3); p.unit_size = 3.0
	mondo.add_child(p)
	r1.set_recording_active(true); p.play()
	await create_timer(1.5).timeout
	p.bus = "Muro"
	await create_timer(1.5).timeout
	p.bus = "Libero"
	await create_timer(1.5).timeout
	r1.set_recording_active(false); r1.get_recording().save_to_wav("user://p1_bus.wav"); p.stop()
	# --- 2: riverbero che cambia stanza in 0,8 s (senza toccare il predelay)
	var k2 := bus("Prova2"); var riv := AudioEffectReverb.new()
	riv.room_size = 0.95; riv.wet = 0.35; riv.damping = 0.5; riv.predelay_msec = 30.0; riv.predelay_feedback = 0.0
	AudioServer.add_bus_effect(k2, riv); var r2 := registra(k2)
	var q := AudioStreamPlayer.new(); q.stream = seno(330.0, 6.0); q.bus = "Prova2"; root.add_child(q)
	r2.set_recording_active(true); q.play()
	await create_timer(2.0).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(riv, ^"room_size", 0.2, 0.8); tw.tween_property(riv, ^"wet", 0.08, 0.8); tw.tween_property(riv, ^"damping", 0.35, 0.8)
	await create_timer(2.0).timeout
	riv.predelay_msec = 12.0
	await create_timer(1.0).timeout
	r2.set_recording_active(false); r2.get_recording().save_to_wav("user://p2_riv.wav"); q.stop()
	# --- 3: sidechain: il fondo scende quando parla lei
	var kl3 := bus("Lei3"); var k3 := bus("Fondo3"); var c := AudioEffectCompressor.new()
	c.threshold = -40.0; c.ratio = 6.0; c.attack_us = 20000.0; c.release_ms = 900.0; c.gain = 0.0; c.sidechain = "Lei3"
	AudioServer.add_bus_effect(k3, c); var r3 := registra(k3)
	var f := AudioStreamPlayer.new(); f.stream = seno(200.0, 8.0, 0.1); f.bus = "Fondo3"; root.add_child(f)
	var l := AudioStreamPlayer.new(); l.stream = seno(600.0, 1.5, 0.2); l.bus = "Lei3"; root.add_child(l)
	r3.set_recording_active(true); f.play()
	await create_timer(1.5).timeout
	l.play()
	await create_timer(4.5).timeout
	r3.set_recording_active(false); r3.get_recording().save_to_wav("user://p3_duck.wav"); f.stop()
	# --- 4: Area3D: il riverbero della stanza dove sta la SORGENTE
	var k4 := bus("Secco4"); var r4 := registra(k4)
	var k5 := bus("StanzaSala"); var ra := AudioEffectReverb.new(); ra.dry = 0.0; ra.wet = 1.0; ra.room_size = 0.9; AudioServer.add_bus_effect(k5, ra); var r5 := registra(k5)
	var ar := Area3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4, 4, 4); cs.shape = bx; ar.add_child(cs)
	ar.position = Vector3(20, 0, 0); ar.reverb_bus_enabled = true; ar.reverb_bus_name = "StanzaSala"; ar.reverb_bus_amount = 0.8; ar.reverb_bus_uniformity = 0.5
	mondo.add_child(ar)
	await create_timer(0.3).timeout
	r4.set_recording_active(true); r5.set_recording_active(true)
	for x in [3.0, 20.0]:
		var s := AudioStreamPlayer3D.new(); s.stream = seno(500.0, 0.4); s.bus = "Secco4"; s.unit_size = 20.0; s.position = Vector3(x, 0, 0); mondo.add_child(s); s.play()
		await create_timer(2.0).timeout
	r4.set_recording_active(false); r5.set_recording_active(false)
	r4.get_recording().save_to_wav("user://p4_secco.wav"); r5.get_recording().save_to_wav("user://p4_riv.wav")
	print("fatto"); quit()
