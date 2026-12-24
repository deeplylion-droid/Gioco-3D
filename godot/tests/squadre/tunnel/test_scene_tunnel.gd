extends Node
## Le scene di lei fuori dal vetro (SceneTunnel): l'entrata (compare alla prima curva anche se non guardi, camminando e di
## corsa; poi la miccia e l'inseguimento a 18 m; dopo una ripartenza niente scena) e l'occhio dell'abisso (una volta a
## partita, mai mentre lei carica, e poi l'inseguimento riprende).
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tunnel/test_scene_tunnel.gd
const STATO := preload("res://scripts/game/stato_tunnel.gd")
var _ok := 0
var _no := 0
var sala: SalaSottomarino
var pl: Player


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  ok    " if v else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	radice.add_child(pl)
	GameState.player = pl
	sala = SalaSottomarino.new()
	radice.add_child(sala)
	sala._coda = sala._passi()
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		if c.get_method() in [&"_lei_crea", &"_mare_fuori"] or c.get_object() is MareFuori:
			c.call()
	sala.costruita = true
	Engine.time_scale = 4.0
	SceneTunnel.entrata_di_vetro = true          # (nella 0.7.0 è spenta: si prova lo stesso)
	for v: float in [1.6, 4.4]:
		await _entrata(v)
	await _ripartenza()
	await _vecchia()
	await _abisso()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _metti(s: float, u := -5.0) -> void:
	pl.global_position = sala._al(sala.punto(s), sala.destra(s), Vector2(u, sala.piano))


func _pulisci() -> void:
	sala.scene.azzera()
	sala.lei_tunnel.via()
	sala.lei_stato = SalaSottomarino.Lei.VIA
	sala._s_bersaglio = 0.0
	sala.attivo = false
	STATO.azzera()


func _entrata(v: float) -> void:
	_pulisci()
	sala.attiva_tunnel()
	var s := 3.0
	var prima := INF
	var fuori := [0]
	var mic := [0]
	var su := func() -> void: fuori[0] += 1
	var sm := func(_x: float) -> void: mic[0] += 1
	sala.scene.fuori_cominciata.connect(su)
	sala.scene.miccia.connect(sm)
	var vicino := INF
	var sopra := 0.0
	var t := 0.0
	while t < 60.0 and sala.lei_stato != SalaSottomarino.Lei.INSEGUE:
		var d := get_process_delta_time()
		t += d
		s = minf(s + v * d, 120.0)
		_metti(s)
		if sala.lei_tunnel.stato == LeiTunnel.Stato.FUORI:
			prima = minf(prima, s)
			var q := sala.proietta(sala.lei_tunnel.global_position)
			# (di lato o sopra: mai dentro il tubo)
			var u := absf(float(q[1]))
			var volta := sala.imposta + (sala.chiave - sala.imposta) * sqrt(maxf(1.0 - pow(u / sala.muro, 2.0), 0.0))
			vicino = minf(vicino, maxf(u - sala.muro, sala.lei_tunnel.global_position.y - volta))
			sopra = maxf(sopra, s if u < 1.5 and sala.lei_tunnel.global_position.y > sala.chiave else 0.0)
		await get_tree().process_frame
	check(fuori[0] == 1 and prima > 30.0 and prima < 36.0, "a %.1f m/s: compare fuori dal vetro alla prima vetrata (s %.1f)" % [v, prima])
	check(vicino > 0.8, "a %.1f m/s: resta fuori dal tubo (al più vicino %.1f m dal vetro)" % [v, vicino])
	check(sopra > 40.0 and sopra < 64.5, "a %.1f m/s: ti passa sopra finché c'è il vetro (s %.0f)" % [v, sopra])
	check(mic[0] == 1, "a %.1f m/s: una miccia sola" % v)
	check(sala.lei_stato == SalaSottomarino.Lei.INSEGUE, "a %.1f m/s: poi insegue (dopo %.1f s, a s %.0f)" % [v, t, s])
	check(absf(s - sala.lei_s - 18.0) < 2.5, "a %.1f m/s: comincia a 18 m (%.1f)" % [v, s - sala.lei_s])
	sala.scene.fuori_cominciata.disconnect(su)
	sala.scene.miccia.disconnect(sm)


func _ripartenza() -> void:
	_pulisci()
	_metti(6.0)
	sala.riparti_da(6.0)
	check(sala.scene.aspetta_il_vetro(), "da F9 o da Continua, se non l'hai mai vista, l'entrata dal vetro c'è")
	_pulisci()
	STATO.fuori_vista = true
	sala.riparti_da(6.0)
	var t := 0.0
	var fuori := false
	while t < 6.0:
		t += get_process_delta_time()
		_metti(6.0)
		fuori = fuori or sala.scene.occupata()
		await get_tree().process_frame
	check(not fuori and sala.lei_stato != SalaSottomarino.Lei.VIA, "dopo una morte niente scena: riemerge dalla presa come oggi")


func _vecchia() -> void:
	_pulisci()
	SceneTunnel.entrata_di_vetro = false
	sala.attiva_tunnel()
	var s := 3.0
	while s < 18.0:
		s += 4.0 * get_process_delta_time()
		_metti(s)
		await get_tree().process_frame
	check(sala.lei_stato != SalaSottomarino.Lei.VIA and not sala.scene.occupata(), "con entrata_di_vetro spenta riemerge a 14 m, come nella 0.6.1")
	SceneTunnel.entrata_di_vetro = true


func _abisso() -> void:
	_pulisci()
	STATO.fuori_vista = true
	sala.ripartito = true
	sala.attivo = true
	var aperti := [0]
	var mezzo := [0]
	sala.scene.occhio_aperto.connect(func() -> void: aperti[0] += 1)
	sala.scene.in_mezzo.connect(func() -> void: mezzo[0] += 1)
	for giro in 2:
		_metti(424.0, -7.3)
		sala._s_bersaglio = 424.0
		sala.insegui_da(406.0)
		var s := 424.0
		var t := 0.0
		var preso := false
		while t < 24.0:
			var d := get_process_delta_time()
			t += d
			s = minf(s + 1.0 * d, 436.5)
			_metti(s, -7.3)
			preso = preso or sala.lei_stato == SalaSottomarino.Lei.PRESA
			await get_tree().process_frame
		check(aperti[0] == 1 and mezzo[0] == 1, "giro %d: l'occhio si è aperto una volta sola a partita" % (giro + 1))
		check(not preso, "giro %d: lì non prende nessuno" % (giro + 1))
		check(sala.lei_stato != SalaSottomarino.Lei.VIA and not sala.scene.occupata(), "giro %d: poi l'inseguimento c'è" % (giro + 1))
