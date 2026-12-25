extends Node
## La stazione (StazioneTunnel): il giocatore vero, coi suoi piedi, entra carponi dalla bocca bassa, la grata cala, lei non può
## tornare, un minuto di silenzio, l'interruttore, le lucine (sette e una), il disegno, la porta, il pollice, e l'inseguimento
## riprende solo più avanti. Poi si riparte dai due checkpoint. Nessun suono fra la grata e l'interruttore.
##   godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/tunnel/test_stazione.gd
var _ok := 0
var _no := 0
var sala: SalaSottomarino
var st: StazioneTunnel
var p: Player


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		printerr("  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Cammina verso [param meta] con W; vero se ci arriva in [param tempo] secondi.
func _verso(meta: Vector3, tempo := 8.0, vicino := 0.35) -> bool:
	Input.action_press(&"move_forward")
	for i in int(tempo * 60):
		var d := meta - p.global_position
		d.y = 0.0
		if d.length() < vicino:
			Input.action_release(&"move_forward")
			return true
		p.set_look(atan2(-d.x, -d.z), 0.0) if p.has_method(&"set_look") else _gira(d)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	return false


func _gira(d: Vector3) -> void:
	p.rotation.y = atan2(-d.x, -d.z)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	get_tree().change_scene_to_file("res://scenes/test/sottomarino_prova.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _frames(10)
	p = GameState.player
	sala = get_tree().current_scene.get_node("SalaSottomarino") as SalaSottomarino
	sala.costruisci()
	st = sala.stazione
	check(st != null, "la stazione c'è")
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	STATO.fuori_vista = true
	# --- si entra, con lei dietro
	sala.attivo = true
	sala.carica_attiva = false
	var s_in := 200.0
	p.teleport(sala._al(sala.punto(s_in), sala.destra(s_in), Vector2(-4.4, sala.piano + 0.05)))
	sala._s_bersaglio = s_in
	sala.insegui_da(s_in - 15.0)
	await _frames(5)
	var via := StazioneTunnel.strada()
	var arriva := await _verso(sala._al(sala.punto(204.3), sala.destra(204.3), Vector2(-4.4, sala.piano)))
	Input.action_press(&"crouch")
	arriva = arriva and await _verso(via[0]) and await _verso(via[1])
	Input.action_release(&"crouch")
	check(arriva and sala.in_tubo(p.global_position), "nel collo basso, accovacciati")
	arriva = await _verso(via[2])
	check(arriva and st.fase != &"fuori", "si entra nella campana e la grata cala (%s)" % st.fase)
	await _frames(150)
	check(st.fase == &"silenzio" and sala.lei_stato == SalaSottomarino.Lei.VIA, "comincia il silenzio, lei non insegue più")
	check(not st._grata_cs.disabled and absf(st._grata.position.y) < 0.01, "la grata è giù")
	check(not p.accovacciato_forzato, "dentro si sta in piedi")
	check(not await _verso(Vector3(0.4, -30, 65.6), 2.5), "indietro non si torna")
	# --- il silenzio: niente succede da solo
	var quanti := 0
	var era := st._arancione.position
	for i in 600:
		if sala.lei_tunnel.lei.visible:
			quanti += 1
		await get_tree().physics_frame
	check(quanti < 130 and st.fase == &"silenzio", "dieci secondi: lei non si vede, non succede niente")
	check(era.distance_to(st._arancione.position) > 0.05, "la barchetta arancione gira")
	check(st._interruttore.enabled, "l'interruttore c'è")
	check(await _verso(via[3]) and await _verso(via[4]), "si arriva al quadro")
	st._interruttore.interact(p)
	var balena := Contrassegni.ID.find(&"balena")
	var accese := func() -> Array: return range(8).filter(func(i: int) -> bool: return st._appello._luci[i].emission_energy_multiplier > 0.5)
	await _frames(45)
	check(st.fase == &"luci" and accese.call().size() == 7 and not balena in accese.call(), "prima le sette rosse %s" % [accese.call()])
	await _frames(45)
	check(accese.call().size() == 8, "poi la verde, una sola")
	await _frames(130)
	check(st.fase == &"buio" and accese.call().is_empty(), "dopo tre secondi la corrente va via")
	check(not await _verso(via[7], 4.0), "la porta è ancora chiusa")
	Engine.time_scale = 4.0
	var lei_da := -1.0
	for i in 60 * 40:
		if st.fase == &"arriva" and lei_da < 0.0:
			lei_da = st._da_dentro
		if st.fase == &"guarda":
			break
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	check(lei_da >= StazioneTunnel.SILENZIO, "lei arriva solo dopo %.0f s dalla grata" % lei_da)
	check(st.fase == &"guarda", "disegna, e la porta si apre")
	check(sala.lei_tunnel.lei.visible and not StazioneTunnel.dentro(sala.lei_tunnel.global_position), "lei sta fuori dal vetro")
	await _frames(150)
	check(await _verso(via[5]) and await _verso(via[6]) and await _verso(via[7]), "si va alla porta")
	await _frames(20)
	check(st.fase == &"cancella", "sulla soglia cancella te")
	check(await _verso(via[8]), "si esce sulla banchina")
	for i in 60 * 6:
		if st.fase == &"aspetta":
			break
		await get_tree().physics_frame
	check(st.fase == &"aspetta" and not st._lanterna.visible, "la lanterna si spegne, lei va via")
	check(sala.lei_stato == SalaSottomarino.Lei.VIA, "appena fuori la strada tace")
	for s: float in [220.0, 222.5, 225.5]:
		await _verso(sala._al(sala.punto(s), sala.destra(s), Vector2(-4.3, sala.piano)))
	await _frames(20)
	var gap := sala._s_bersaglio - sala.lei_s
	check(st.fase == &"finita" and sala.lei_stato == SalaSottomarino.Lei.INSEGUE and gap > sala.distanza_min, "poi riprende, a %.1f m" % gap)
	check(sala.lei_s >= StazioneTunnel.RIENTRA_S - 0.1, "di qua dalla paratia")
	# --- le ripartenze
	var nomi := sala.checkpoint.map(func(c: Checkpoint) -> String: return "%s %d" % [c.name, c.order])
	var ordini := sala.checkpoint.map(func(c: Checkpoint) -> int: return c.order)
	var cresce := range(1, ordini.size()).all(func(i: int) -> bool: return ordini[i] > ordini[i - 1])
	check(cresce, "i checkpoint crescono: %s" % [nomi])
	for c: Checkpoint in sala.checkpoint:
		if c.name in [&"Checkpoint_211", &"Checkpoint_224"]:
			var s := float(String(c.name).get_slice("_", 1))
			p.teleport(c.get_spawn_transform().origin + Vector3.UP * 0.05)
			sala.riparti_da(s)
			await _frames(40)
			var cp_dentro := s < 220.0
			check(absf(p.global_position.y + 30.0) < 0.1, "%s: si riparte coi piedi per terra" % c.name)
			check((st.fase == (&"silenzio" if cp_dentro else &"finita")) and (sala.lei_stato == SalaSottomarino.Lei.VIA) == cp_dentro,
					"%s: %s, lei %s" % [c.name, st.fase, "non c'è" if cp_dentro else "insegue"])
			if cp_dentro:
				check(StazioneTunnel.dentro(p.global_position), "dentro la campana")
	sala.riparti_da(160.0)
	check(st.fase == &"fuori" and st._grata_cs.disabled, "da prima della stazione: aperta, tutto da rifare")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
