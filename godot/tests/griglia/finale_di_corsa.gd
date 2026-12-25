extends "res://tests/squadre/tunnel/giro_mare.gd"
## La fuga dopo l'àncora corsa davvero: il giocatore vero, coi tasti, lungo la banchina da s 472 al portello; l'àncora batte da sola.
## Senza schermo: SFASA giri con l'àncora in punti diversi del dondolo; dice quando la cresta sorpassa chi corre e quando ha i piedi
## nell'acqua. Con cartella=<dove>: un giro solo e uno scatto ogni 0,4 s dal vetro rotto, dagli occhi, guardando dritto.

const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "")
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "basso"))
	sala = SCENA.costruisci(get_tree(), true, 466.0)
	giocatore = GameState.player
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	sala.set_process(false)
	var e := sala.entra
	e.set_process(false)
	for c in giocatore.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	sala.lei_tunnel.riemergi(sala.punto(470.0), sala.direzione(470.0), 0.5)
	for i in 60:
		await get_tree().process_frame
	sala.lei_tunnel.insegui()
	print("CRESTA_V ", MareEntra.CRESTA_V, " corsa ", giocatore.run_speed)
	if cartella != "":
		DirAccess.make_dir_recursive_absolute(cartella)
	for giro in ([int(o.get("giro", "3"))] if cartella != "" else range(24)):
		await _corri(e, TAU * giro / 24.0, cartella)
	print("FINITO")
	OS.kill(OS.get_process_id())


func _corri(e: MareEntra, fi: float, cartella: String) -> void:
	giocatore.input_enabled = true
	giocatore.teleport(sala.to_global(sala._al(sala.punto(472.0), sala.destra(472.0), Vector2(-4.7, sala.piano + 0.05))))
	e.azzera(400.0)
	e._fi = fi
	var s := 472.0
	var t := 0.0
	var rotto := -1.0
	var s_rotto := 0.0
	var passa := ""
	var piedi := ""
	var prossimo := 0.0
	var ultima := 0.0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while t < 25.0 and s < 546.0:
		var q := sala.to_global(sala._al(sala.punto(s + 4.0), sala.destra(s + 4.0), Vector2(-4.7, sala.piano)))
		var d := q - giocatore.global_position
		giocatore.set_look(atan2(-d.x, -d.z), deg_to_rad(-6.0))
		get_viewport().disable_3d = cartella != "" and not (rotto >= 0.0 and rotto + 0.12 >= prossimo)
		await get_tree().process_frame
		var delta := get_process_delta_time()
		t += delta
		var ora: float = sala.proietta_vicino(sala.to_local(giocatore.global_position), s)[0]
		sala._s_bersaglio = ora
		sala._v_bersaglio = maxf((ora - s) / delta, 0.0)
		s = ora
		sala.lei_s = s - 9.0
		sala.lei_stato = SalaSottomarino.Lei.INSEGUE
		sala._metti_lei(delta)
		e._process(delta)
		if e.fase != &"entra":
			continue
		if rotto < 0.0:
			rotto = 0.0
			s_rotto = s
			ultima = s
		rotto += delta
		if passa == "" and e._cresta > s:
			passa = "la cresta lo sorpassa dopo %.1f s a s %.0f" % [rotto, s]
		if piedi == "" and e.alta(s) > 0.02:
			piedi = "acqua ai piedi (2 cm) dopo %.1f s a s %.0f" % [rotto, s]
		if cartella != "" and rotto >= prossimo:
			prossimo += 0.4
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/t%04.1f_s%.0f_cresta%.0f_acqua%+.0fcm.jpg" % [cartella, rotto, s, e._cresta, e.alta(s) * 100.0], 0.93)
			print("salvato %.1f s %.0f cresta %.0f acqua %.2f" % [rotto, s, e._cresta, e.alta(s)])
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	print("GIRO %.2f: vetro rotto con lui a s %.0f; %s; %s; ai piedi della scala dopo %.1f s (s %.0f, %.1f m/s) con %.0f cm d'acqua" % [fi, s_rotto, passa if passa else "la cresta NON lo sorpassa", piedi if piedi else "MAI acqua ai piedi",
			rotto, s, (s - s_rotto) / maxf(rotto, 0.01), e.alta(s) * 100.0])
