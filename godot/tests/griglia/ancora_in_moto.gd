extends "res://tests/squadre/tunnel/giro_mare.gd"
## L'àncora che dondola, dagli occhi di chi la guarda. modo=fermo: da s 499 (posto=), uno scatto ogni 0,5 s per due periodi.
## modo=corsa: correndo da s 478 a dopo il colpo, guardandola, uno scatto ogni 0,25 s.


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/am")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	MareEntra.ancora_c_e = true
	MareEntra.mare_entra = true
	await _carica(["v5_ancora", "p5_approdo"], false)
	Nave.attiva = true
	Nave.ferma(7.0)
	sala.mare.cose_affondano = false
	sala.attivo = true
	var e := sala.entra
	e.set_process(false)
	var corre: bool = o.get("modo", "fermo") == "corsa"
	e.azzera(400.0)
	e._fi = float(o.get("fi", "0"))
	var s := 440.0
	var t := 0.0
	var dt := 1.0 / 60.0
	var da := 478.0 if corre else float(o.get("posto", "499"))
	while s < da:
		s = minf(s + 5.8 * dt, da)
		_passo(e, s, 5.8, dt)
	var passo := float(o.get("passo", "0.25" if corre else "0.5"))
	var lato := -4.6 if o.get("banchina", "sinistra") == "sinistra" else 4.6
	var quanti := int(o.get("quanti", "28" if corre else "43"))
	var su := float(o.get("su", "3.6"))
	cam.fov = 75.0
	while corre and s < float(o.get("da", "478")):
		_mira(e, s, lato, su)
		s += 5.8 * dt
		_passo(e, s, 5.8, dt)
	for n in quanti:
		var x := sin(e._ang) * MareEntra.FUNE
		_mira(e, s, lato, su)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/t%05.2f_s%.0f_x%+.1f.jpg" % [cartella, t, s, x], 0.92)
		print("salvato t %.2f s %.1f x %.2f %s" % [t, s, x, e.fase])
		for k in int(passo * 60.0):
			if corre:
				s += 5.8 * dt
			_passo(e, s, 5.8 if corre else 0.0, dt)
			t += dt
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())


func _mira(e: MareEntra, s: float, lato: float, su: float) -> void:
	cam.global_position = sala.to_global(sala._al(sala.punto(s), sala.destra(s), Vector2(lato, sala.piano + 1.62)))
	cam.look_at(sala.to_global(sala._al(sala.punto(e._mezzo()), sala.destra(e._mezzo()), Vector2(9.0, sala.piano + su))))


func _passo(e: MareEntra, s: float, v: float, dt: float) -> void:
	sala._s_bersaglio = s
	sala._v_bersaglio = v
	giocatore.camera.global_transform = cam.global_transform if s >= 478.0 else Transform3D(Basis.looking_at(sala.direzione(s)), giocatore.camera.global_position)
	e._process(dt)
