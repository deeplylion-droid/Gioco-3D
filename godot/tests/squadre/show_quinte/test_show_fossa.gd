extends Node
## La regola del teatro d'ombre col giocatore vero (scripts/show_quinte/ombra_esca.gd): chi va da un segno all'altro non è
## mai preso, chi si ferma a metà sì, in 7-8 s; sul primo tratto si impara senza morire; dal tradimento al palco c'è margine;
## il palco, la corsia e la platea sono fuori dalla sua portata.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_show_fossa.gd
## A velocità accelerata (Engine.time_scale non si tocca: --fixed-fps 60 senza schermo gira già più veloce del vero).

var _ok := 0
var _no := 0
var zona: QuinteShow
var p: Player
var morto := 0


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  %s %s" % ["OK " if v else "NO ", cosa])


func _ready() -> void:
	_run.call_deferred()


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Cammina col giocatore vero lungo la passerella fino a [param s1], a passo (i comandi, non il teletrasporto).
func cammina(s1: float, corri := false, limite := 20.0) -> float:
	var t := 0.0
	while t < limite and not GameState.is_dying:
		var q: Array = TeatroOmbre.dove(zona.to_local(p.global_position))
		if q[0] >= s1 - 0.15:
			break
		var meta := zona.to_global(TeatroOmbre.passerella(minf(float(q[0]) + 0.9, TeatroOmbre.LUNGA)))
		verso(meta)
		Input.action_press(&"move_forward")
		if corri:
			Input.action_press(&"sprint")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	fermo()
	return t


func verso(meta: Vector3) -> void:
	var d := meta - p.global_position
	p.set_look(atan2(-d.x, -d.z), 0.0)


func fermo() -> void:
	Input.action_release(&"move_forward")
	if InputMap.has_action(&"sprint"):
		Input.action_release(&"sprint")


func stato_fino(s: OmbraEsca.Stato, limite: float) -> float:
	var t := 0.0
	while zona.regola.stato != s and t < limite and not GameState.is_dying:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


func ricomincia(da: int, posto: Vector3) -> void:
	fermo()
	zona.regola.acqua.lascia()
	zona.regola.acqua._cambia(AcquaDiLei.Fase.LONTANA)
	zona.regola._tornato = false
	zona.regola.lei.presenza = 0.0
	zona.regola.lei.voluta = 0.0
	p.teleport(zona.to_global(posto) + Vector3(0, 0.05, 0))
	p.velocity = Vector3.ZERO
	await fisica(3)
	zona.regola.comincia(da)


func rinasci() -> void:
	var seq := GameState._death_sequence
	if seq and is_instance_valid(seq):
		if seq.finished.is_connected(GameState._on_death_sequence_finished):
			seq.finished.disconnect(GameState._on_death_sequence_finished)
		seq.queue_free()
	GameState._death_sequence = null
	zona.regola.acqua.scena._smetti()
	GameState.is_dying = false
	p.input_enabled = true
	get_tree().paused = false
	var l := AcquaDiLei._lei
	if l and is_instance_valid(l):
		l.visible = false
		l.remove_from_group(&"medusa_che_prende")


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	r.name = "ProvaFossa"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate()
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	# (l'ombra rubata ha la sua prova: test_show_paure.gd)
	zona.regola.ruba = false
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	# (la ripartenza vera ricaricherebbe la scena: qui il giocatore resta)
	GameState._ripartenza_in_corso = true
	GameState.player_died.connect(func(_c): morto += 1)
	await fisica(5)
	var g := zona.regola
	zona.stato_recita = 2
	print("1. La geometria")
	for i in 3:
		var x := g.x_ombra(zona.to_global(TeatroOmbre.passerella(OmbraEsca.SEGNI[i])))
		check(absf(x) < 8.2, "l'ombra al segno %d cade sul telo (x %.2f)" % [i, x])
	for q: Array in [[Vector3(-1, 0, -1.2), "il palco"], [Vector3(7.7, -0.36, 5), "la corsia"], [Vector3(0, -0.36, 10), "la platea"]]:
		var d := INF
		for u in g.acqua.punti_uscita:
			d = minf(d, Vector2(u.position.x - q[0].x, u.position.z - q[0].z).length())
		check(d > g.acqua.portata + 0.3, "%s è fuori portata (%.1f m)" % [q[1], d])

	print("2. Chi va da un segno all'altro non è mai preso")
	await ricomincia(0, TeatroOmbre.passerella(0.2))
	await cammina(OmbraEsca.SEGNI[0])
	check(g.stato == OmbraEsca.Stato.SEGNO, "sul segno A lei arriva (%s)" % OmbraEsca.Stato.keys()[g.stato])
	for i in 2:
		var t := await stato_fino(OmbraEsca.Stato.BUIO, 14.0)
		check(t > 9.5 and t < 11.5, "la luce dura %.1f s, poi si spegne" % t)
		var tc := await cammina(OmbraEsca.SEGNI[i + 1])
		var tl := await stato_fino(OmbraEsca.Stato.SEGNO, 6.0)
		check(g.segno == i + 1 and not GameState.is_dying, "segno %d: arrivi in %.1f s, la luce torna dopo altri %.1f" % [i + 1, tc, tl])
		check(tc + tl <= 3.5, "al buio %.1f s in tutto" % (tc + tl))
	await stato_fino(OmbraEsca.Stato.SFILATA, 6.0)
	check(g.stato == OmbraEsca.Stato.SFILATA, "al segno C comincia la sfilata")
	var ts := 0.0
	while g.stato == OmbraEsca.Stato.SFILATA and ts < 25.0:
		await cammina(g.passo_faro, false, 0.2)
		await get_tree().physics_frame
		ts += 1.0 / 60.0
	check(g.stato == OmbraEsca.Stato.TRADIMENTO, "poi il tradimento")
	var t0 := Engine.get_physics_frames()
	await fisica(30)            # mezzo secondo per capire
	await cammina(TeatroOmbre.LUNGA)
	var meta := zona.to_global(Vector3(-4.2, 0, -1.2))
	while Engine.get_physics_frames() - t0 < 900 and g.stato != OmbraEsca.Stato.PALCO and not GameState.is_dying:
		verso(meta)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	fermo()
	var tt := (Engine.get_physics_frames() - t0) / 60.0
	check(g.stato == OmbraEsca.Stato.PALCO and morto == 0, "sul palco in %.1f s a passo, vivo" % tt)
	check(tt < 7.4 - 1.5, "margine sul tradimento %.1f s (almeno 1,5)" % (7.4 - tt))

	print("3. Chi si ferma a metà")
	await ricomincia(0, TeatroOmbre.passerella(0.75))
	await stato_fino(OmbraEsca.Stato.BUIO, 14.0)
	await cammina(2.7)
	var uscita := [0]
	g.acqua.uscita.connect(func(): uscita[0] += 1)
	await fisica(60 * 9)
	check(uscita[0] >= 1 and morto == 0, "primo tratto: esce, sbatte sulla rete e non prende (%d uscite)" % uscita[0])
	await ricomincia(1, TeatroOmbre.passerella(OmbraEsca.SEGNI[1]))
	await stato_fino(OmbraEsca.Stato.BUIO, 14.0)
	var f0 := Engine.get_physics_frames()
	await cammina(6.6)
	while morto == 0 and Engine.get_physics_frames() - f0 < 900:
		await get_tree().physics_frame
	var tm := (Engine.get_physics_frames() - f0) / 60.0
	check(morto == 1 and tm > 6.4 + 2.4 and tm < 8.4 + 2.4, "secondo tratto: ti prende a %.1f s, poi 2,4 s di scena" % (tm - 2.4))
	check(GameState.last_death_cause == &"medusa" and not g.acqua.scena.in_corso(), "la presa è in ombra, dolce, e finisce")
	rinasci()

	print("3b. Ripartire")
	for q: Array in [[153, 0, OmbraEsca.Stato.INVITO], [154, 2, OmbraEsca.Stato.INVITO], [155, 3, OmbraEsca.Stato.PALCO]]:
		zona.riprendi(q[0])
		check(g.segno == q[1] and g.stato == q[2] and zona.stato_recita == 2, "dall'ordine %d si riparte dal segno %d" % [q[0], q[1]])
	zona.sipario.fase = SiparioBagnato.Fase.ASPETTA
	print("4. Se te ne vai dalla luce, il telo resta vuoto e viene")
	await ricomincia(1, TeatroOmbre.passerella(OmbraEsca.SEGNI[1]))
	await fisica(120)
	await cammina(6.8)
	await fisica(270)
	check(g.acqua.fase != AcquaDiLei.Fase.LONTANA, "telo vuoto a faro acceso: lei parte (%s)" % AcquaDiLei.Fase.keys()[g.acqua.fase])
	p.teleport(zona.to_global(TeatroOmbre.passerella(OmbraEsca.SEGNI[1])))
	await fisica(60 * 3)
	check(morto == 1 and g.lei.presenza > 0.9, "torni nella luce e la mano ricompare")

	print("5. Il sipario bagnato")
	await ricomincia(3, SiparioBagnato.POSTO)
	zona.sipario.comincia()
	await fisica(60 * 15)
	var sp := zona.sipario
	check(sp.fase == SiparioBagnato.Fase.PRONTO, "i cartoni sono scesi, la boa aspetta (%s)" % SiparioBagnato.Fase.keys()[sp.fase])
	check(zona.teatro.telo.barriera.collision_layer != 0, "il telo chiude ancora la strada")
	p.look_at_point(sp.boa.global_position)
	var nel_mirino := 99.0
	for i in 60 * 5:
		if sp.fase < SiparioBagnato.Fase.CEDE:
			sp.bersaglio.receive_water(0.03, sp.boa.global_position, Vector3.FORWARD)
		await get_tree().physics_frame
		if sp._dal_colpo >= 1.0 and nel_mirino > 98.0:
			var occhio := sp.lei.get_eye_position()
			nel_mirino = rad_to_deg((occhio - p.get_eye_position()).angle_to(p.get_aim_direction()))
	check(nel_mirino < 8.0, "a un secondo dal primo colpo l'occhio è a %.1f gradi dal mirino" % nel_mirino)
	check(sp.fase == SiparioBagnato.Fase.FINITO and zona.teatro.telo.barriera.collision_layer == 0, "il nodo cede e si passa")
	check(sp.lei == null or sp.lei.lei == null or not sp.lei.lei.visible, "dietro non c'è nessuno")

	print("RISULTATO: %d ok, %d no" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
