extends "res://tests/squadre/tunnel/giro_mare.gd"
## Lei che ti supera e ti aspetta davanti (MosseTunnel), e la carica muta con le lampade che si spengono, dagli occhi di chi corre.
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_mosse.gd cartella=/tmp/mosse


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/mosse")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	await _carica(["v2_soglia", "v2_palombaro"] if o.has("lampade") else ["p3_pesci", "p3_macerie"], false)
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	STATO.fuori_vista = true
	STATO.davanti_visto = false
	sala.battito = null
	sala.attivo = true
	sala.riparti_da(272.0)
	var s := 274.0
	sala._s_bersaglio = s
	sala.lei_s = s - 8.0
	sala._rimetti_lampade(s - 30.0)
	sala._banchina_t = 5.0
	if o.has("lampade"):
		# lampade=1: ti volti mentre corri: lei passa sotto le lampade, e muoiono una dopo l'altra (tre scatti, la stessa inquadratura)
		var qui := 198.0
		var occhi := sala._al(sala.punto(qui), sala.destra(qui), Vector2(-3.9, sala.piano + 1.62))
		giocatore.global_position = occhi - Vector3(0, 1.6, 0)
		cam.fov = 75.0
		cam.look_at_from_position(occhi, sala._al(sala.punto(qui - 14.0), sala.destra(qui - 14.0), Vector2(0.0, sala.piano + 2.2)))
		sala._rimetti_lampade(100.0)
		sala.insegui_da(150.0)
		sala.lei_tunnel._insegui()
		for q: Array in [[164.0, "a"], [174.6, "b"], [184.0, "c"]]:
			sala.lei_s = float(q[0]) - 1.5
			while sala.lei_s < float(q[0]):
				sala.lei_s += 5.0 * get_process_delta_time()
				sala._metti_lei(get_process_delta_time())
				sala._spegni_lampade()
				await get_tree().process_frame
			# (il lampo della seconda, fermato sul colmo; poi le altre spente)
			if q[1] == "b":
				for l: Array in sala._lampade:
					if float(l[0]) > 171.0 and float(l[0]) < 176.0:
						(l[1] as OmniLight3D).visible = true
						(l[1] as OmniLight3D).light_energy = float(l[4]) * SalaSottomarino.LAMPO_MORTE
						sala._globo(l, true)
			for i in 14 if q[1] != "b" else 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("lampade_%s.jpg" % q[1]), 0.93)
			_buio_ancora()
			print("salvato lampade ", q[1])
		print("SCATTI: finito")
		OS.kill(OS.get_process_id())
	sala.mosse.comincia()
	sala.set_process(true)
	sala.scene.set_process(true)
	var t := 0.0
	var tempi: Array = String(o.get("tempi", "2.0,3.0,4.6,5.6,6.6")).split_floats(",")
	for q: float in tempi:
		while t < q:
			# (si disegnano solo gli ultimi fotogrammi prima dello scatto)
			RenderingServer.render_loop_enabled = q - t < 0.10
			var d := get_process_delta_time()
			t += d
			if not sala.mosse.passo in [&"sale", &"aspetta", &"scatto", &"via"]:
				s += 5.0 * d
			var p := sala._al(sala.punto(s), sala.destra(s), Vector2(-3.9, sala.piano + 1.62))
			giocatore.global_position = p - Vector3(0, 1.6, 0)
			cam.fov = 75.0
			cam.look_at_from_position(p, sala._al(sala.punto(s + 14.0), sala.destra(s + 14.0), Vector2(-0.5, sala.piano + 1.7)))
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("mossa_%.1f.jpg" % q), 0.93)
		print("salvato ", q, " passo ", sala.mosse.passo, " s ", snappedf(s, 0.1), " lei ", snappedf(sala.lei_s, 0.1), " t mossa ", snappedf(sala.mosse._t, 0.01))
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())


func _buio_ancora() -> void:
	for l: Array in sala._lampade:
		if float(l[0]) < sala.lei_s + 3.0:
			l[3] = false
			(l[1] as OmniLight3D).visible = false
			sala._globo(l, false)
