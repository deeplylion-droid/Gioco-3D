extends Node
## «Fai finta di dormire» nella Galleria della nanna (NinnaNanna; docs/visione/reparti/risalita_fiume.md, 4 e 8), nel fiume
## vero, con quattro giocatori finti:
## 1. fermo (non tocca niente): passa alla prima, l'asciugamano addosso, e arriva all'approdo;
## 2. che trema con la levetta (6 gradi al secondo): passa lo stesso;
## 3. che si guarda intorno: ricomincia due volte, alla terza lo prende, e riparte dall'ingresso della Galleria sulla ciambella;
## 4. che spara: è sveglio subito, e la corrente riparte lo stesso.
## E: le stelle si accendono entrando, l'acqua diventa specchio e poi torna corrente, gli occhi scendono a 0,33 m dal pelo, la mano
## arriva vicino alla fronte senza entrarci, il canale nuovo non ha lati storti.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ninna_nanna.gd

const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
const F := preload("res://scripts/risalita/fiume_gioco.gd")
var _ok := 0
var _ko := 0
var p: Player
var fl: FiumeLento
var casa: Node3D
var nn: NinnaNanna
var _ev := {"ric": 0, "presa": 0, "fine": 0}


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FAIL ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _fino(cond: Callable, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _entra() -> void:
	_ev = {"ric": 0, "presa": 0, "fine": 0}
	fl.arrivato = false
	fl.load_state({"arrivato": false})
	nn.fase = NinnaNanna.Fase.ATTESA
	nn.gia_presa = false
	await _passi(3)
	fl.sali(p)
	await _passi(10)
	fl.ricomincia_da(&"Uscita", 6.0)


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	p = GameState.player
	casa = get_tree().current_scene.get_node(^"Fiume")
	fl = casa.fiume
	nn = casa.ninna
	fl.squalo_attivo = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	nn.ricomincia.connect(func(_v: int) -> void: _ev.ric += 1)
	nn.presa.connect(func() -> void: _ev.presa += 1)
	nn.finita.connect(func() -> void: _ev.fine += 1)
	await _passi(10)
	var storti: Dictionary = casa.lati_storti()
	check(int(storti["pareti"]) == 0 and int(storti["barriere"]) == 0, "nessun lato storto lungo il canale nuovo %s" % str(storti["dove"]))
	var l := (fl.get_node(^"Uscita") as TrattoFiume).lunghezza()
	check(l > 48.0 and l < 58.0, "il ramo d'uscita è lungo %.1f m" % l)

	# (prima si accendeva salendo, davanti agli occhi, e i due angoli sporgevano di undici centimetri sull'acqua)
	var largo := 0.0
	var basso := INF
	for v: Vector3 in ((nn._telo_mesh.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		largo = maxf(largo, Vector2(v.x, v.z).length())
		basso = minf(basso, v.y)
	check(nn._telo.is_visible_in_tree() and nn._su == 0.0, "l'asciugamano sta sulla ciambella da prima che ci si salga")
	check(largo < 0.63 and basso > 0.13, "steso sulla gomma: non sporge (%.2f m dal centro) e non tocca l'acqua (%.2f m)" % [largo, basso])

	print("1. Fermo")
	await _entra()
	check(casa.galleria._forza < 0.01, "prima di entrare le stelle sono spente")
	check(await _fino(func() -> bool: return nn.in_corso(), 40.0), "la corrente si ferma")
	check(absf(fl.s - GalleriaNanna.FERMATA_S) < 0.1 and casa.galleria._forza > 0.9, "a %.1f m, sotto le stelle" % fl.s)
	var mano := INF
	var via := false
	var specchio := 0.0
	var occhi := INF
	var pend := 0.0
	var sosta := 0
	for i in 60 * 30:
		await get_tree().physics_frame
		sosta += 1
		specchio = maxf(specchio, casa.acqua.calma)
		occhi = minf(occhi, casa.to_local(p.get_eye_position()).y - F.ACQUA)
		pend = maxf(pend, fl.pendenza())
		if nn._mano > 0.95 and nn.fase == NinnaNanna.Fase.CULLA:
			mano = minf(mano, nn._braccio.polso.distance_to(p.get_eye_position()))
			via = via or LanciaRiposta.via(p)
		if _ev.fine > 0:
			break
	check(_ev.fine == 1 and _ev.ric == 0 and _ev.presa == 0, "chi non tocca niente passa alla prima")
	check(sosta <= 15 * 60 and fl.in_fermata() == &"", "la corrente riparte da sola dopo %.1f s" % (sosta / 60.0))
	check(specchio > 0.99, "l'acqua è diventata uno specchio")
	check(occhi > 0.28 and occhi < 0.42, "sdraiato, gli occhi a %.2f m dal pelo" % occhi)
	check(mano > 0.12 and mano < 0.4, "la mano sulla fronte, a %.2f m dagli occhi" % mano)
	check(via, "la lancia non sta in mezzo")
	check(pend > 3.0 and pend < 7.5, "la culla, fino a %.1f gradi" % pend)
	check(nn._su > 0.99 and nn._telo.visible, "l'asciugamano resta addosso")
	var fuori := [false]
	fl.uscito.connect(func() -> void: fuori[0] = true)
	check(await _fino(func() -> bool: return fuori[0], 60.0), "e si arriva all'approdo")
	await _passi(150)
	check(casa.acqua.calma < 0.05 and not p.seduto, "l'acqua corre di nuovo e si è in piedi")
	check(p.water_pack.view_model.visible and p.get_node_or_null(^"LanciaRiposta") == null, "con la lancia in mano")
	check(nn._su == 0.0 and nn._telo.is_visible_in_tree(), "l'asciugamano è tornato sul bordo della ciambella")
	var q := casa.to_local(p.global_position)
	check(p.is_on_floor() and absf(q.y) < 0.1 and q.z < 2.4, "sulla banchina, davanti alla porta (%s)" % str(q.snappedf(0.1)))

	print("2. Che trema con la levetta")
	await _entra()
	await _fino(func() -> bool: return nn.in_corso(), 40.0)
	for i in 60 * 30:
		p.set_look(p.yaw + deg_to_rad(6.0) / 60.0 * signf(sin(i * 0.35)), p.pitch)
		await get_tree().physics_frame
		if _ev.fine > 0 or _ev.presa > 0:
			break
	check(_ev.fine == 1 and _ev.ric == 0, "passa lo stesso (%s)" % str(_ev))

	print("3. Che si guarda intorno")
	await _entra()
	await _fino(func() -> bool: return nn.in_corso(), 40.0)
	var morti := GameState.morti_totali
	for i in 60 * 60:
		p.set_look(p.yaw + deg_to_rad(110.0) / 60.0 * signf(sin(i * 0.05)), p.pitch)
		await get_tree().physics_frame
		if _ev.presa > 0 or _ev.fine > 0:
			break
	check(_ev.ric == 2 and _ev.presa == 1, "due ninne nanne in più, poi lo prende (%s)" % str(_ev))
	await _passi(200)
	check(fl.a_bordo() and fl.tratto.name == &"Uscita" and fl.s < 14.0 and GameState.morti_totali == morti + 1, "riparte dall'ingresso della Galleria, sulla ciambella (%.1f m)" % fl.s)
	check(casa.acqua.calma_voluta < 0.9 and not nn.lei.visible, "e lei non c'è più")

	var ancora := [false]
	fl.uscito.connect(func() -> void: ancora[0] = true, CONNECT_ONE_SHOT)
	check(await _fino(func() -> bool: return ancora[0], 60.0) and _ev.presa == 1, "la volta dopo passa comunque, fino all'approdo")

	print("4. Che spara")
	await _entra()
	p.water_pack.set_tank_amount(20.0)
	await _fino(func() -> bool: return nn.t > 4.0, 60.0)
	Input.action_press(&"spray")
	var sveglio := await _fino(func() -> bool: return _ev.ric > 0, 3.0)
	check(sveglio, "è sveglio subito")
	check(await _fino(func() -> bool: return fl.in_fermata() == &"", 20.0), "e anche sparando sempre la corrente riparte")
	Input.action_release(&"spray")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
