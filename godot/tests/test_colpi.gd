extends Node
## La regia dell'atto I nella sala vera, senza schermo: ogni evento parte dal suo punto e non rompe niente; i colpi 1, 2 e 6
## partono al momento giusto, si saltano se il giocatore guarda, rimettono a posto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_colpi.gd

var _ok := 0
var _no := 0
var g: Player
var sala: Node
var regia: RegiaAttoUno


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Nave.attiva = true
	Regista.colpi_in_prova = true
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	while GameState.player == null or not GameState.player.is_inside_tree():
		await get_tree().process_frame
	await _passi(30)
	g = GameState.player
	sala = get_tree().current_scene
	regia = sala.get_node_or_null(^"Regia") as RegiaAttoUno
	check(regia != null, "la regia entra da sola nella sala")
	if regia == null:
		get_tree().quit(1)
		return
	Regista.attivo = true
	# (con un nome dopo il test se ne prova uno solo: eventi, orme, girata, passo, piedi, lente, sonno, ricordo)
	var solo := OS.get_cmdline_user_args().slice(1)
	for i in 3000:
		# (si comincia in piedi: il risveglio all'inizio della partita tiene la camera per terra)
		if g.input_enabled and not RegiaCamera.occupata():
			break
		await get_tree().physics_frame
	# (nel test nessuno tocca niente per minuti: il colpo del sonno partirebbe da solo in mezzo agli altri)
	(regia.get_node(^"ColpoSonno") as ColpoSonno).acceso = false
	for q in ["eventi", "orme", "girata", "passo", "cam3", "piedi", "lente", "sonno", "ricordo"]:
		if solo.is_empty() or q in solo:
			await call(StringName("_" + q))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


func _eventi() -> void:
	print("Eventi")
	var ci := {}
	for n in get_tree().get_nodes_in_group(&"punto_regista"):
		ci[(n as PuntoRegista).evento] = int(ci.get((n as PuntoRegista).evento, 0)) + 1
	var attesi := [&"stanzino_fischietto", &"stanzino_radio", &"spogliatoi_annusa", &"spogliatoi_doccia", &"spogliatoi_armadietto", &"spogliatoi_grata",
			&"lavapiedi_neon", &"sala_pallone", &"sala_orsacchiotto", &"sala_sigla", &"sala_secchio", &"sala_onda_cupola", &"sala_vasca_respira",
			&"piscina_mano", &"onde_pala", &"onde_corre_nel_tubo", &"sala_pompe_bolle"]
	var mancano := attesi.filter(func(e): return not ci.has(e))
	check(mancano.is_empty(), "%d eventi al loro posto %s" % [ci.size(), mancano if not mancano.is_empty() else ""])
	var fuori := ci.keys().filter(func(e): return not Regista.catalogo.has(e))
	check(fuori.is_empty(), "tutti nel catalogo %s" % [fuori if not fuori.is_empty() else ""])
	for e in attesi:
		if ci.has(e):
			var ok: bool = await Regista.prova(e)
			await _passi(6)
			# (la posa dell'orso vuole che non lo si guardi: prova() dà le spalle)
			check(ok, "%s parte" % e)
	await _passi(420)
	Regista.azzera()
	# un pallone vero: rotola e si ferma a due passi, appoggiato
	var palla: Node3D = null
	for n in sala.find_children("ogg_pallone_spiaggia_*", "MeshInstance3D", true, false):
		for k in 12:
			var x := (n as Node3D).global_position + Vector3(4.6, 0.05, 0.0).rotated(Vector3.UP, TAU * k / 12.0)
			g.teleport(x, 0.0)
			await _passi(2)
			if absf(g.global_position.y - x.y) < 0.1 and (n as Node3D).global_position.y > -0.05 and regia._strada_del_pallone(n as Node3D) != Vector3.INF:
				palla = n as Node3D
				break
		if palla:
			break
	check(palla != null, "c'è un pallone che può rotolare")
	regia._rotola(palla)
	await _passi(290)
	var d := Vector2(palla.global_position.x - g.global_position.x, palla.global_position.z - g.global_position.z).length()
	# (il riquadro di una palla girata è più grande della palla: si guardano il centro e il raggio della mesh)
	var box := (palla as MeshInstance3D).get_aabb()
	var sotto := (palla.global_transform * box.get_center()).y - box.size.y * 0.5 * palla.global_basis.y.length()
	check(d > 1.5 and d < 2.4 and absf(sotto) < 0.05, "il pallone si ferma a %.1f m, a terra (%.3f)" % [d, sotto])


func _orme() -> void:
	print("Colpo 1: le orme dentro le tue")
	var c := regia.get_node(^"Colpo1Orme") as ColpoOrme
	Regista.azzera()
	c.scena_di_prova(g)
	await _passi(3)
	var mie := c._mie.filter(func(d): return d.visible).size()
	check(mie == 4, "uscendo dall'acqua lascia le impronte (%d)" % mie)
	# guardandole non succede
	g.set_look(PI, deg_to_rad(-35.0))
	await _passi(90)
	check(c._sue.filter(func(d): return d.visible).is_empty(), "finché le guarda non cambia niente")
	g.set_look(0.0, 0.0)
	await _passi(90)
	var sue := c._sue.filter(func(d): return d.visible)
	check(sue.size() == 4 and Regista.visto(&"orme") and Regista.stato == Regista.Stato.COLPO, "di spalle: una piccola in ognuna (%d)" % sue.size())
	check(c._pari.all(func(d): return d.visible and absf((d as Node3D).global_position.distance_to(g.global_position) - 0.62) < 0.05), "e due pari dietro i talloni")
	# oltre il tornello continua, e nella sala smette
	g.velocity = Vector3(0, 0, -1.5)
	g.teleport(Vector3(0.1, 0.05, 23.6), 0.0)
	g.velocity = Vector3(0, 0, -1.5)
	c._passo(&"", true, 1.0)
	await _passi(80)
	check(c._sue.filter(func(d): return d.visible).size() == 5, "dopo il tornello ti segue ancora")
	g.teleport(Vector3(0.1, 0.05, 18.0), 0.0)
	await _passi(40)
	check(not c.in_corso and not c._pari[0].visible, "nella sala no")


func _girata() -> void:
	print("Colpo 2: si è girata")
	Regista.azzera()
	var c := regia.get_node(^"Colpo2Girata") as ColpoGirata
	var prima := c.medusa.global_transform
	g.teleport(Vector3(2.0, -2.0, 0.4), 0.0)
	g.set_look(PI, deg_to_rad(12.0))
	await _passi(10)
	c.piscina.vasca.fill = 0.05
	await _passi(5)
	c.piscina.vasca.fill = 0.0
	await _passi(30)
	check(c.medusa.global_transform.is_equal_approx(prima), "guardandola non si gira")
	g.set_look(0.0, deg_to_rad(-30.0))
	await _passi(20)
	var girata := c.medusa.global_transform
	check(not girata.is_equal_approx(prima) and absf(absf(rad_to_deg(c.medusa.global_rotation.y)) - 180.0) < 1.0, "gli occhi in basso: si è girata")
	check(Audio.in_silenzio(), "e tutto tace")
	await _passi(200)
	check(Regista.visto(&"si_e_girata") and c.piscina.attivo, "si accende il lampeggiante (attivo %s, visto %s, stato %d, lei %s, legge %s, fill %.4f)" % [c.piscina.attivo, Regista.visto(&"si_e_girata"), Regista.stato, Regista.lei_comanda(), Regista.legge(), c.piscina.vasca.fill])
	g.set_look(PI, deg_to_rad(12.0))
	await _passi(120)
	check(c.medusa.global_transform.is_equal_approx(girata), "sotto i tuoi occhi non si muove più")
	g.teleport(Vector3(0.0, -7.0, 1.4), 0.0)
	await _passi(10)
	check(c.medusa.global_transform.is_equal_approx(prima), "nel pozzo torna com'era")


func _passo() -> void:
	print("Colpo 6: un passo in più")
	Regista.azzera()
	var c := regia.get_node_or_null(^"Colpo6Passo") as ColpoPasso
	check(c != null, "c'è")
	if c == null:
		return
	g.set_physics_process(false)
	g.global_position = c.scala.get_center()
	var conta := func() -> int: return int(Audio.conteggio.get(&"passo_eco_grata", 0))
	for giro in 3:
		var n: int = conta.call()
		g.velocity = Vector3(1.8, 0, 0)
		for k in 4:
			g.footstep.emit(&"metallo", false, 1.0)
			await _passi(24)
		g.velocity = Vector3.ZERO
		await _passi(150)
		check(int(conta.call()) - n == 4 + [1, 2, 0][giro], "fermata %d: %d passi in più" % [giro + 1, int(conta.call()) - n - 4])
	var n: int = conta.call()
	await _passi(200)
	check(int(conta.call()) == n + 1 and not c.in_corso, "poi uno da sopra")
	g.set_physics_process(true)


func _cam3() -> void:
	print("Colpo 3: CAM 3")
	var c := regia.get_node(^"Colpo3Cam3") as ColpoCam3
	check(c.acceso, "c'è")
	print("  angolo ", c.angolo, " guarda ", c.guarda)
	var insegne := sala.get_node(^"Tecnici/CuorePompe").find_children("INSEGNA*", "MeshInstance3D", true, false)
	var libero := insegne.size() == 3
	for n in insegne:
		var b := Vista.ingombro(n as Node3D)
		libero = libero and not b.grow(0.2).has_point(c.angolo) and b.intersects_segment(c.angolo, c.guarda + Vector3.UP * 0.9) == null
	check(libero, "la telecamera di carta è lontana dalle insegne, e fra lei e te non c'è niente")


func _piedi() -> void:
	print("Colpo 8: sei paia di piedi")
	Regista.azzera()
	var c := regia.get_node(^"Colpo8Piedi") as ColpoPiedi
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	g.teleport(c.serranda.to_global(Vector3(0.0, 0.05, 2.4)), c.serranda.global_rotation.y)
	await _passi(10)
	check(c._fila.size() == 6 and c.serranda.open_amount == 0.0, "a serranda chiusa sono già in fila")
	c.serranda.set(&"aperta", true)
	await _passi(80)
	var h := c.serranda.open_offset.y * c.serranda._ease(c.serranda.open_amount)
	check(c.in_corso and h > 0.15 and h < 0.3, "sale piano (%.2f m)" % h)
	await _passi(160)
	h = c.serranda.open_offset.y * c.serranda._ease(c.serranda.open_amount)
	check(absf(h - 0.6) < 0.02 and c._fila.size() == 6, "si inceppa a 60 cm")
	await _passi(130)
	check(c._fila.is_empty() and c._orme.all(func(d): return d.visible), "poi nessuno: sei file di impronte")
	await _passi(400)
	check(c.serranda.is_open and not c.in_corso, "e la serranda si apre come sempre")


func _lente() -> void:
	print("Colpo 9: l'occhio nella lente")
	Regista.azzera()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passi(30)
	var c := regia.get_node_or_null(^"Colpo9Lente") as ColpoLente
	check(c != null and c.acceso, "c'è")
	if c == null:
		return
	var a := c.acquario
	g.teleport(a.global_position * Vector3(1, 0, 1) + Vector3(-1.0, 0.95, 2.8), 0.0)
	g.set_physics_process(false)
	g.look_at_point(a.global_position + Vector3.UP * 1.5)
	await _passi(5)
	c.scena_di_prova(g)
	g.set_physics_process(false)
	await _passi(3)
	c.prova()
	await _passi(260)
	check(c.in_corso and c._cresce >= 1.0 and c._occhio.visible, "aspirando il punto diventa un occhio che riempie il vetro")
	g.global_position += Vector3(3.4, 0.0, -0.6)
	g.look_at_point(a.global_position + Vector3.UP * 1.5)
	await _passi(10)
	check(not c._occhio.visible and c._lucina.visible, "un passo di lato e non c'è più: una lucina va sotto, laggiù")
	await _passi(260)
	check(not c._lucina.visible, "e si spegne")
	# come nella partita: si aspira davvero, il livello scende, e il colpo parte da solo sotto la soglia
	Regista.azzera()
	Regista.tempo = 5000.0
	Regista.mente.tempo = 5000.0
	Regista._metti(Regista.Stato.QUIETE)
	c._prova = false
	c.saltato = false
	c.in_corso = false
	a.set(&"suckable", true)
	g.water_pack.set_process(false)
	g.water_pack.set_physics_process(false)
	g.water_pack.is_sucking = true
	g.global_position = a.global_position * Vector3(1, 0, 1) + Vector3(0.0, 0.95, 2.8)
	g.look_at_point(a.global_position + Vector3.UP * 1.5)
	(sala.get_node(^"Gioco/LeiSbuca") as LeiSbuca).load_state({"finita": true})
	var enigma := sala.get_node(^"Gioco/EnigmaAcquari")
	enigma.process_mode = Node.PROCESS_MODE_DISABLED
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	var pieno := float(a.get(&"fill"))
	for i in 240:
		a.set(&"fill", maxf(ColpoLente.SOGLIA + 0.03, 1.0 - i * 0.002))
		await get_tree().physics_frame
	check(not c.in_corso, "sopra la soglia no")
	for i in 60:
		# (l'enigma lo apre solo quando tocca a lui: qui lo si tiene aperto)
		a.set(&"suckable", true)
		a.set(&"fill", ColpoLente.SOGLIA + 0.03 - i * 0.001)
		await get_tree().physics_frame
	check(c.in_corso and Regista.visto(&"occhio_lente"), "aspirando sotto la soglia parte da solo")
	g.water_pack.is_sucking = false
	await _passi(60)
	var fermo := c._cresce
	await _passi(60)
	check(is_equal_approx(c._cresce, fermo), "chi smette di aspirare lo ferma")
	c.pulisci()
	c.in_corso = false
	a.set(&"fill", pieno)
	for n in [enigma, a, c]:
		(n as Node).process_mode = Node.PROCESS_MODE_INHERIT
	g.water_pack.set_process(true)
	g.water_pack.set_physics_process(true)
	g.set_physics_process(true)


func _sonno() -> void:
	print("Ti sei addormentato")
	Regista.azzera()
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	var c := regia.get_node(^"ColpoSonno") as ColpoSonno
	c.acceso = true
	var prima := Cerotti.quanti()
	g.teleport(Vector3(-2.7, 0.05, 31.5), 0.0)
	g.velocity = Vector3.ZERO
	await _passi(30)
	Regista.tempo = 100.0
	check(not c.pronta(), "nei primi minuti no")
	Regista.tempo = 600.0
	check(c.pronta(), "negli spogliatoi, fermo, c'è posto")
	g.teleport(Vector3(0.1, 0.05, 25.5), 0.0)
	await _passi(20)
	check(not c._piano(g, 0.0), "davanti al tornello no")
	g.teleport(Vector3(-2.7, 0.05, 31.5), 0.0)
	await _passi(20)
	Regista.tempo = 600.0
	Regista.mente.tempo = 600.0
	c._t = ColpoSonno.QUIETO
	c._cerca = 0.0
	await _passi(60)
	check(c.fase == ColpoSonno.Fase.SI_ADDORMENTA, "dopo un minuto fermo gli occhi si chiudono")
	c._tocco = true
	await _passi(5)
	check(c.fase == ColpoSonno.Fase.SVEGLIO and not c.fatto() and g.input_enabled, "un tocco mentre si chiudono: non è successo niente")
	c._t = ColpoSonno.QUIETO
	c._cerca = 0.0
	await _passi(60 * 9)
	check(c.fase == ColpoSonno.Fase.DORME and Cerotti.quanti() == prima + 1 and Regista.visto(&"sonno"), "dorme: un cerotto in più")
	check(is_instance_valid(c._cose) and c._cose.get_child_count() == 32, "sei giocattoli e il giro di impronte (%d)" % c._cose.get_child_count())
	var male := []
	for n in c._cose.get_children():
		if not n is Decal:
			var b := Vista.ingombro(n as Node3D)
			if absf(b.position.y - g.global_position.y) > 0.03 or b.size.length() > 0.8 or b.get_center().distance_to(g.global_position) < 0.45:
				male.append([n.name, b])
	check(male.is_empty(), "tutti a terra, nessuno addosso %s" % [male if not male.is_empty() else ""])
	await _passi(300)
	c._tocco = true
	await _passi(120)
	check(g.input_enabled and c.fase == ColpoSonno.Fase.SVEGLIO and g.camera.position.length() < 0.01, "al tocco si sveglia, e in due secondi ha i comandi")
	c._t = ColpoSonno.QUIETO + 10.0
	await _passi(150)
	check(c.fase == ColpoSonno.Fase.SVEGLIO, "una volta sola")
	var salvato: Dictionary = JSON.parse_string(JSON.stringify(Regista.save_state()))
	Regista.azzera()
	Regista.load_state(salvato)
	check(Cerotti.quanti() == prima + 1, "Continua lo ritrova")


func _passi(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)


func _ricordo() -> void:
	print("L'acqua ricorda")
	Regista.azzera()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var r := regia.get_node(^"RicordoSala") as RicordoSala
	var p := r.piscina
	p.attivo = true
	p.piena_di_nuovo = false
	p.vasca.fill = 0.0
	r._via = -1.0
	(r.lei_sbuca as LeiSbuca).load_state({})
	g.set_physics_process(false)
	g.teleport(Vector3(0.0, 0.0, -9.0), 0.0)
	g.look_at_point(Vector3(0, -1.6, 0.5))
	Regista.tempo = 5000.0
	await _passi(480)
	check(p.vasca.fill == 0.0 and not r.in_corso, "finché lei c'è la piscina resta vuota")
	# (il cambio di luci gira il giocatore: si riguarda la piscina)
	g.look_at_point(Vector3(0, -1.6, 0.5))
	await _passi(5)
	var sbuca := r.lei_sbuca as LeiSbuca
	sbuca.load_state({"finita": true})
	await _passi(480)
	check(p.vasca.fill == 0.0, "mentre la guardi non si riempie")
	g.look_at_point(Vector3(0, 1.6, -20.0))
	await _passi(60)
	check(p.vasca.fill > 0.99, "di spalle: è di nuovo piena")
	await _passi(120)
	check(p.vasca.fill > 0.99, "e ci resta")
	r._via = 60.0
	g.look_at_point(Vector3(0, -1.6, 0.5))
	Regista.meraviglia(&"finta")
	Regista._ultimo = 0.0
	await _passi(120)
	check(not r.in_corso, "a meno di tre minuti da un'altra meraviglia no")
	Regista._meraviglie.clear()
	await _passi(90)
	check(r.in_corso and Regista.stato == Regista.Stato.COPIONE and Regista.visto(RicordoSala.ID), "la guardi dalla spiaggia: comincia")
	check(not r.massa.has_node(^"Ricordo"), "prima due secondi di niente")
	await _passi(120)
	check(r.massa.has_node(^"Ricordo"), "l'onda passa")
	check(not Regista.chiedi(&"altro") and not Regista.chiedi_colpo(&"altro"), "intanto il Regista non concede niente")
	var t := 0
	while r.massa.has_node(^"Ricordo") and t < 1200:
		await _passi(10)
		t += 10
	check(t < 900, "finisce in %.1f s" % (t / 60.0))
	check(r.in_corso, "poi si resta in silenzio")
	await _passi(960)
	check(not r.in_corso and Regista.stato != Regista.Stato.COPIONE, "e il gioco riprende")
	check(not Regista.chiedi_meraviglia(RicordoSala.ID) and not Regista.chiedi_meraviglia(&"grande_onda"), "una volta sola, e la grande onda aspetta tre minuti")
	Regista.tempo += 181.0
	check(Regista.chiedi_meraviglia(&"grande_onda"), "poi tocca all'onda")
	g.set_physics_process(true)
