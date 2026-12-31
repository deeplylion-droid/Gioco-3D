extends Node
## Il tunnel intero, dall'ingresso al titolo, senza schermo: il tunnel vero costruito tutto, lei che insegue, il giocatore
## portato lungo la strada a passo di corsa (4 m/s; carponi 1,2 nelle gallerie). Non prova i salti sui gommoni né gli
## urti (quelli sono di test_tunnel_attraversamenti e test_gallerie_sottomarino): prova che le scene cominciano, finiscono
## e non fermano nessuno, che lei non resta bloccata, che il portello si chiude anche senza toccare niente e che il finale
## arriva al titolo. Scrive i secondi di gioco di ogni tappa.
const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")
var _ok := 0
var _no := 0


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  ok    " if v else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _stazione(sala: SalaSottomarino, pl: Player) -> float:
	var via := StazioneTunnel.strada()
	var t := 0.0
	var i := 0
	pl.global_position = via[0]
	while i < via.size() and t < 200.0:
		var d := get_process_delta_time()
		t += d
		var st := sala.stazione
		if i == 5 and st.fase != &"guarda" and st.fase != &"cancella":
			st.accendi()                 # (davanti al quadro: si resta qui finché la porta non si apre)
		else:
			pl.global_position = pl.global_position.move_toward(via[i], (1.2 if i < 2 else 2.6) * d)
			if pl.global_position.distance_to(via[i]) < 0.05:
				i += 1
		await get_tree().process_frame
	print("  la stazione: %.0f s" % t)
	return t


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(pl)
	GameState.player = pl
	var sala := SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	radice.add_child(sala)
	await sala.costruisci_a_pezzi(100.0)
	check(sala.costruita, "il tunnel intero si costruisce")
	var visto := {}
	sala.scene.occhio_aperto.connect(func() -> void: visto["occhio"] = true)
	sala.scene.occhio_chiuso.connect(func() -> void: visto["chiuso"] = true)
	sala.lei_riemersa.connect(func() -> void: visto["riemersa"] = true)
	var finita := [false]
	sala.fine_demo.connect(func() -> void: finita[0] = true)
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	sala.attiva_tunnel()
	Engine.time_scale = 6.0
	var s := 2.5
	var t := 0.0
	var preso := false
	while s < sala.lunghezza() - 1.0 and t < 400.0:
		var d := get_process_delta_time()
		t += d
		if s > 204.0 and s < 218.0 and sala.stazione and sala.stazione.fase != &"finita":
			# la stazione: portato per la sua strada, gira l'interruttore, aspetta la porta, esce
			t += await _stazione(sala, pl)
			check(sala.stazione.fase == &"aspetta" or sala.stazione.fase == &"cancella", "la stazione si passa (%s)" % sala.stazione.fase)
			s = 218.6
			continue
		var galleria := s > 424.0 and s < 438.0
		s += (1.2 if galleria else 4.0) * d
		pl.global_position = sala._al(sala.punto(s), sala.destra(s), Vector2(-7.4 if galleria else -5.0, sala.piano + 0.02))
		preso = preso or sala.lei_stato == SalaSottomarino.Lei.PRESA
		if preso:
			# (la presa qui non conta: chi è portato non spruzza; lei torna indietro come dopo un getto)
			break
		if sala.lei_stato == SalaSottomarino.Lei.CARICA:
			sala.respingi()
		if sala.mosse.passo in [&"sale", &"aspetta", &"scatto", &"via"]:
			s -= 4.0 * d                 # (lei è davanti: ci si ferma, e si spruzza)
			visto["davanti"] = true
			if sala.mosse.passo == &"aspetta":
				sala.lei_tunnel.getto_in_faccia.emit()
		await get_tree().process_frame
	check(not preso, "respingendo le cariche non ti prende")
	check(s >= sala.lunghezza() - 1.0, "si arriva all'approdo (%.0f s di gioco, a s %.0f)" % [t, s])
	check(visto.has("riemersa"), "lei riemerge e insegue")
	check(visto.has("davanti"), "una volta ti supera e ti aspetta davanti")
	check(visto.has("occhio") and visto.has("chiuso"), "l'occhio si apre e si richiude")
	check(not sala.scene.occupata() and sala.lei_stato != SalaSottomarino.Lei.VIA, "dopo l'occhio l'inseguimento riprende")
	# dentro la camera stagna: si chiude il portello senza toccare più niente
	var L := sala.lunghezza()
	pl.process_mode = Node.PROCESS_MODE_INHERIT
	pl.teleport(sala._al(sala.punto(L) + sala.direzione(L) * 1.6, sala.destra(L), Vector2(0.0, sala.piano + SalaSottomarino.SOGLIA + 0.05)))
	for i in 5:
		await get_tree().physics_frame
	var da := Time.get_ticks_msec()
	var tf := 0.0
	var fasi: Array = []
	sala.fase_finale_cambiata.connect(func(f: String) -> void: fasi.append("%s %.0f" % [f, (Time.get_ticks_msec() - da) / 1000.0 * 6.0]))
	sala.chiudi_portello()
	var schianto := -1.0
	while not finita[0] and tf < 260.0:
		tf += get_process_delta_time()
		if schianto < 0.0 and not fasi.is_empty():
			schianto = tf
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(schianto > 0.0 and schianto < 11.0, "il portello si chiude da solo se non tocchi niente (schianto dopo %.1f s)" % schianto)
	check(finita[0], "senza toccare niente si arriva al titolo (%.0f s dal portello)" % tf)
	# (il tempo qui va a 6x: con passi così lunghi la molla dell'atterraggio portava la testa all'infinito)
	check(pl.camera.global_transform.is_finite(), "la testa e la camera restano al loro posto fino alla fine")
	print("  fasi (s, circa): ", fasi)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
