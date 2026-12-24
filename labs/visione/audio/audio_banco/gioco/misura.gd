extends SceneTree
# Il codice audio vero della 0.6.1 in una stanza finta: il giocatore e tre ponti sotto la cupola, la Tempesta e
# nell'albero come nel gioco. Registra il Master e conta cosa suona.
func _init():
	_vai.call_deferred()
func _vai():
	await process_frame
	var A = root.get_node("Audio")
	AudioLoop.forza_riproduzione(true)
	var scena := Node3D.new(); scena.name = "Scena"
	root.add_child(scena); current_scene = scena
	var t := Tempesta.new(); t.name = "Tempesta"; scena.add_child(t)
	var w := WetSurfaceConverter.new(); scena.add_child(w)
	var p := Player.new(); p.name = "Player"; scena.add_child(p); p.position = Vector3(0, -9, 0)
	var c := Camera3D.new(); c.position = Vector3(0, 1.6, 0); p.add_child(c); c.make_current()
	root.get_node("GameState").player = p
	var r := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, r)
	print("bus: ", range(AudioServer.bus_count).map(func(i): return "%s %.1f dB -> %s" % [AudioServer.get_bus_name(i), AudioServer.get_bus_volume_db(i), AudioServer.get_bus_send(i)]))
	await create_timer(6.0).timeout
	A.conteggio.clear()
	r.set_recording_active(true)
	# 25 s fermo
	await create_timer(25.0).timeout
	# 25 s che cammina: un passo al metro a 2,6 m/s, su superfici diverse e asciutte
	var sup := [&"generico", &"gomma", &"legno", &"metallo", &"scivolo"]
	for i in 65:
		p.footstep.emit(sup[int(i / 13)], false, 1.0)
		await create_timer(1.0 / 2.6).timeout
	r.set_recording_active(false)
	r.get_recording().save_to_wav("user://oggi.wav")
	print("fondi: ", A._fondi.keys().map(func(k): return "%s %.2f" % [k, A._fondi[k].volume]))
	print("suonati: ", A.conteggio)
	print("tuono a -9 m: volume ", A.taratura(&"tuono_vicino"))
	print("riverberi: ", range(AudioServer.bus_count).map(func(i): return AudioServer.get_bus_effect_count(i)))
	A.ferma_tutto()
	quit()
