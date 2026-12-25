extends Node
## I gesti di lei nelle pozze (GestiPozze): lo specchio, la pianola, mosca cieca (fermi: 0 prese su 10; un passo: presa; il
## rumore lontano sceglie la pozza), i sandaletti, l'applauso allo sbaglio, la mano tesa quando è risolto. E la cassaforte
## che risponde (PozzettoInfermeria).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/infermeria/test_mosca_cieca.gd

const F := AcquaDiLei.Fase
var _ok := 0
var _no := 0
var g: Player
var e: EnigmaPozze
var acqua: AcquaDiLei
var gesti: GestiPozze


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	print(("  ok  " if vero else "  NO  ") + cosa)
	if vero:
		_ok += 1
	else:
		_no += 1


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func _fase(f: F, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if acqua.fase == f:
			return true
		await get_tree().physics_frame
	return acqua.fase == f


func _togli(c: String) -> void:
	for t: WaterTank in e.pozze_del_colore(c):
		t.drain_time = 0.3
		t.fill_time = 0.5
		t.fill = e.pieno - 0.03
	for i in 600:
		if c in e.tolti or e.stato != EnigmaPozze.Stato.APERTO:
			break
		await get_tree().physics_frame


func _metti(q: Vector3) -> void:
	g.teleport(e.to_global(q) + Vector3(0, 0.05, 0), 0.0, 0.0)
	await _secondi(1.2)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	preload("res://scripts/game/stato_storia.gd").agnellino_pozze = true   # (l'agnellino ha il suo test)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	e = poz.get_node(^"EnigmaPozze") as EnigmaPozze
	acqua = e.lei.acqua
	gesti = e.lei.gesti
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.camera.make_current()

	print("1. Lo specchio")
	await _metti(Vector3(-2.2, 0, 3.35))
	await _secondi(1.0)
	var q := e.to_local(acqua.punto_luce)
	check(acqua.in_giro() and absf(q.x - 2.2) < 0.2 and absf(q.z + 2.2) < 0.2, "sta nella pozza di fronte (%.1f, %.1f)" % [q.x, q.z])
	g.teleport(e.to_global(Vector3(-1.1, 0.05, 3.35)), 0.0, 0.0)
	await _secondi(1.5)
	q = e.to_local(acqua.punto_luce)
	check(absf(q.x - 1.1) < 0.2, "fai un passo, lo fa anche lei (%.1f)" % q.x)

	print("2. La pianola")
	e.lei.prima_attesa = 14.0
	await _togli(WaterMix.VIOLA)
	await _secondi(12.0)
	var giuste := true
	var i0 := -1
	for n in gesti.suonate:
		var c := WaterMix.VIOLA if n == &"tonfo" else String(n)
		var i := GestiPozze.SPARTITO.find(c)
		if i0 >= 0 and i != (i0 + 1) % 5:
			giuste = false
		i0 = i
	check(gesti.suonate.size() >= 5 and giuste, "suona la ninna nanna nell'ordine, col tonfo al posto del viola (%s)" % str(gesti.suonate))
	check(int(Audio.conteggio.get(&"pozza_re", 0)) == 0 and int(Audio.conteggio.get(&"pozza_mi", 0)) > 0, "il re non si sente più")

	print("3. I sandaletti")
	await _metti(Vector3(-3.35, 0, 0))
	e.lei._t = 0.0
	var prima := gesti._sandali[0].transform
	check(await _fase(F.SU, 14.0) and gesti.gesto == &"sandali", "la prima uscita trova i sandaletti (%s)" % gesti.gesto)
	await _secondi(1.65)
	var vicino := INF
	var sk := acqua._scheletro()
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with(".R") and sk.get_bone_name(i).get_slice("_", 0) in ["indice", "medio", "anulare", "mignolo", "pollice"]:
			for s in gesti._sandali:
				vicino = minf(vicino, (sk.global_transform * sk.get_bone_global_pose(i).origin).distance_to(_centro(s)))
	check(vicino < 0.09, "le dita sono sui sandaletti (%.0f cm)" % (vicino * 100.0))
	check(await _fase(F.CALMA, 12.0) and e.lei.prese == 0, "li lascia e torna giù")
	check(not gesti._sandali[0].transform.is_equal_approx(prima), "e non sono più com'erano")

	print("4. Mosca cieca")
	var prese := 0
	var tastate := 0
	var largo := 0.0
	for k in 10:
		if not await _chiama(Vector3(0, 0, 3.65)):
			continue
		if await _fase(F.SU, 6.0) and gesti.gesto == &"cerca":
			tastate += 1
			if k == 1:
				var m := (poz.get_node(^"Vetrata") as VetrataPozze).mano
				await _secondi(1.6)
				var te := e.to_local(g.global_position)
				var d := m.punta.distance_to(Vector2(te.x, te.z))
				check(m.su_di_te and m.forza > 0.95 and d < 1.6, "sul soffitto le dita della sua ombra sono sopra di te (a %.1f m)" % d)
				check(m.polso.distance_to(m.punta) > 1.8, "ed è enorme (%.1f m dal polso alla punta)" % m.polso.distance_to(m.punta))
				await _fase(F.CALMA, 8.0)
				for i in 180:
					if m.forza <= 0.0 or not m.su_di_te:
						break
					await get_tree().process_frame
				check(m.forza <= 0.01 or not m.su_di_te, "torna giù, e la mano ti lascia")
			if k == 0:
				var a := INF
				var b2 := -INF
				while acqua.fase == F.SU:
					var x := (acqua._punto.global_transform.affine_inverse() * _dita()).x
					a = minf(a, x)
					b2 = maxf(b2, x)
					await get_tree().physics_frame
				largo = b2 - a
		if k != 1:
			await _fase(F.CALMA, 8.0)
		if GameState.is_dying:
			prese += 1
			break
	check(largo > 0.25, "la mano spazza %.0f cm da una parte all'altra" % (largo * 100.0))
	check(tastate == 10 and prese == 0, "fermo a 85 cm: tasta %d volte su 10 e non ti trova (%d prese)" % [tastate, prese])
	await _chiama(Vector3(0, 0, 3.65))
	await _fase(F.SU, 6.0)
	await _secondi(0.8)
	Input.action_press(&"move_left")
	for i in 90:
		await get_tree().physics_frame
		if GameState.is_dying:
			break
	Input.action_release(&"move_left")
	check(GameState.is_dying and e.lei.prese == 1, "un passo, e ti ha trovato")
	var seq: Node = GameState.get(&"_death_sequence")
	if is_instance_valid(seq):
		seq.free()
	GameState.is_dying = false
	GameState.player = g
	g.input_enabled = true
	await _fine_presa()
	await _metti(Vector3(0, 0, 3.35))
	SensoDiLei.rumore(e.to_global(Vector3(-3.6, 0.5, 0.0)), 0.9, &"lamiera", 2.0)
	await _secondi(0.3)
	var b := e.lei._bersaglio()
	check(b != null and e.to_local(b.global_position).x < -2.0, "un rumore sul muro ovest, e va là (%s)" % (str(b.name) if b else "niente"))

	print("5. L'applauso e la mano tesa")
	e.lei.prima_attesa = 1000.0
	e.lei._t = -1000.0
	e.call(&"_fine_ricarica")
	await _secondi(0.5)
	check(gesti.gesto == &"applauso", "l'acqua è tornata: arriva in mezzo")
	check(await _fase(F.ESCE, 5.0) and int(Audio.conteggio.get(&"applauso_bagnato", 0)) == 1, "e applaude")
	check(await _fase(F.LONTANA, 12.0) and gesti.gesto == &"" and e.lei.prese == 1, "poi torna sotto, senza prendere nessuno")
	await _metti(Vector3(2.0, 0, 3.35))
	for c in EnigmaPozze.GIUSTI:
		await _togli(c)
	check(e.stato == EnigmaPozze.Stato.RISOLTO, "risolto")
	check(await _fase(F.SU, 14.0) and gesti.gesto == &"offre", "dalla pozza accanto alla porta tende la mano")
	await _secondi(2.0)
	check(acqua.fase == F.SU, "e aspetta")
	await _metti(Vector3(-1.1, 0, -3.5))
	Input.action_press(&"move_right")
	await _secondi(0.6)
	Input.action_release(&"move_right")
	await _secondi(3.0)
	check(acqua.fase != F.SU and not GameState.is_dying and e.lei.prese == 1, "le passi vicino: si chiude sul niente")

	print("6. La cassaforte risponde")
	var inf := (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	inf.position = Vector3(60, 0, 0)
	add_child(inf)
	await _secondi(0.2)
	var cassa := inf.get_node(^"Cassaforte") as CassaforteRotelle
	var fatti := 0
	for r in 3:
		for k in cassa.codice[r]:
			if r == 2 and k == cassa.codice[r] - 1:
				break
			cassa.gira(r)
			fatti += 1
			await _secondi(0.75)
	check(int(Audio.conteggio.get(&"lei_nocca", 0)) == fatti and fatti == 11, "undici scatti, undici risposte (%d)" % int(Audio.conteggio.get(&"lei_nocca", 0)))
	await _secondi(1.6)
	check(int(Audio.conteggio.get(&"lei_nocca", 0)) == 12, "ne manca uno, ti fermi: batte lei per prima")
	await _secondi(2.0)
	check(int(Audio.conteggio.get(&"lei_nocca", 0)) == 12, "una volta sola")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


## La punta del medio di lei, nel mondo.
func _dita() -> Vector3:
	var sk := acqua._scheletro()
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("medio_3.R")).origin


func _centro(n: Node3D) -> Vector3:
	var m := (n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	return m.global_transform * m.get_aabb().get_center()


## Il giocatore in [param q], zitto, e lei chiamata nella pozza in mezzo al lato sud, coi tempi corti.
func _chiama(q: Vector3) -> bool:
	acqua.pausa_dopo = 0.1
	acqua.avviso = 1.0
	acqua.spegnimento = 0.2
	acqua.silenzio = 0.2
	e.lei._t = -1000.0
	await _fase(F.LONTANA, 10.0)
	acqua.lascia()
	await _metti(q)
	return acqua.chiama(e.lei.uscita_di(e.get_node(^"Pozza_2_4") as WaterTank))


func _fine_presa() -> void:
	acqua._cambia(F.CALMA)
	acqua._lei.visible = false
	acqua._luce.visible = false
	await _secondi(1.0)
