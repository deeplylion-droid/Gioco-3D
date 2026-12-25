extends Node
## La conta montata nel deposito dei premi (jilly-mente): comincia quando riprendi la tessera; ogni riparo della passerella ti
## copre davvero e fra uno e l'altro no; il riparo portato via sparisce nel boccaporto, col suo urto; nel canyon smette.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_conta_deposito.gd

const F := DepositoPremi.PIANO
var _ok := 0
var _ko := 0
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Il faro puntato sul giocatore da dove sta l'occhio di lei: lo vede?
func _coperto(c: ContaDeposito, q: Vector3) -> bool:
	_p.teleport(q)
	await _fisica(20)
	# (affiorata verso la passerella, l'occhio sta un metro e mezzo più a nord del centro: si prova da lì e dal centro)
	for avanti: float in [0.0, 1.6]:
		var o := Vector3(ContaDeposito.CENTRO.x, DepositoPremi.ACQUA + 1.5, ContaDeposito.CENTRO.y - avanti)
		var liberi := 0
		for alto: float in [0.3, 0.7, 1.0]:
			var r := PhysicsRayQueryParameters3D.create(o, _p.global_position + Vector3.UP * alto, Layers.WORLD | Layers.PROPS, [_p.get_rid()])
			if c.get_world_3d().direct_space_state.intersect_ray(r).is_empty():
				liberi += 1
		if liberi >= 2:
			return false
	return true


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var s := DepositoPremi.new()
	r.add_child(s)
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(_p)
	_p.teleport(Vector3(-38.6, F + 0.05, 26.0))
	await _fisica(10)
	var t := TesseraRubata.new()
	t.stato = TesseraRubata.Stato.RUBATA
	var c := ContaDeposito.monta(s, t)
	await _fisica(60)
	check(c.conta.fase == ContaLei.Fase.FERMA, "la tessera è ancora sulla cassa: lei non conta")

	print("I ripari")
	for i in DepositoPremi.RIPARI.size():
		var x: Array = DepositoPremi.RIPARI[i]
		var via := Vector3(x[0] - ContaDeposito.CENTRO.x, 0, x[1] - ContaDeposito.CENTRO.y)
		# (dietro: in pianta sta lungo il lato del boccaporto)
		var dietro := Vector3(0, 0, signf(via.z)) if is_zero_approx(x[2]) else Vector3(signf(via.x), 0, 0)
		var q := Vector3(x[0], F + 0.05, x[1]) + dietro * 0.68
		var si := await _coperto(c, q)
		check(si, "accovacciato dietro il riparo %d non ti vede %s" % [i, _p.global_position.snapped(Vector3.ONE * 0.1)])
		check(c.conta.riparo_di(_p.global_position) == c.ripari[i], "       e sa che è quello")
	check(not await _coperto(c, Vector3(-33.3, F + 0.05, 21.8)), "fra uno e l'altro sei allo scoperto")

	print("La conta")
	_p.teleport(Vector3(-38.6, F + 0.05, 26.0))
	t.stato = TesseraRubata.Stato.RIPRESA
	var n := [0]
	c.conta.nota.connect(func(_i: int, _q: int) -> void: n[0] += 1)
	await _fisica(60 * 16)
	check(n[0] == 10, "ripresa la tessera affiora e conta: dieci note (%d)" % n[0])
	var occhio := AcquaDiLei._lei.get_eye_position()
	check(Vector2(occhio.x - ContaDeposito.CENTRO.x, occhio.z - 25.35).length() < 2.0 and occhio.y < DepositoPremi.SOFFITTO - 0.3 and occhio.y > DepositoPremi.ACQUA,
			"sta nel boccaporto, sotto il soffitto (occhio %s)" % occhio.snapped(Vector3.ONE * 0.1))
	c._nel_boccaporto(c.ripari[-1])
	await _fisica(100)
	check(c.ripari.size() == DepositoPremi.RIPARI.size() - 1 and not await _coperto(c, Vector3(-32.0, F + 0.05, 21.67)), "il riparo portato via non copre più")
	print("L'argano")
	var m := Montacarichi.new()
	r.add_child(m)
	var g := ArganoMontacarichi.new()
	g.montacarichi = m
	r.add_child(g)
	g.position = Vector3(-33.35, F + 1.15, DepositoPremi.Z0)
	c.argano = g
	_p.teleport(Vector3(-33.35, F + 0.05, 21.4))
	for i in 60 * 40:
		await get_tree().physics_frame
		if c.conta.fase == ContaLei.Fase.CONTA and c.conta._t < 0.1:
			break
	c.conta.volte = 0
	# (coi tasti e con le mani vere: si guarda la ruota e si tiene giù E)
	_p.look_at_point(g.centro())
	await _fisica(4)
	await _fisica(20)
	check(g._anello != null and g._anello.visible and not g.gira(), "guardi la ruota: l'anello si riempie un poco, come un invito a tenere")
	Input.action_press(&"interact")
	for i in 90:
		await get_tree().physics_frame
		if g.gira():
			break
	check(g.gira(), "guardi la ruota e tieni il tasto: le mani la prendono")
	await _fisica(60 * 2)
	check(g._anello.visible and absf(g._anello.value - (1.0 - m.manca())) < 0.02, "mentre giri l'anello dice quanto è scesa")
	check(absf(m.manca() - 9.0 / 11.0) < 0.03, "due secondi di manovella: la cabina scende di due undicesimi (%.2f)" % m.manca())
	for i in 60 * 12:
		await get_tree().physics_frame
		if c.conta.fase == ContaLei.Fase.ASCOLTA:
			break
	var qui := m.manca()
	await _fisica(20)
	check(g.bloccato and is_equal_approx(m.manca(), qui) and c.conta.volte == 0, "smette di contare: la catena la tiene lei, e un attimo per mollare c'è")
	await _fisica(40)
	check(c.conta.volte == 1, "chi continua a tirare non fa più ridere")
	Input.action_release(&"interact")
	await _fisica(3)
	check(not g.gira() and not g._anello.visible, "molli: le mani lasciano, e l'anello sparisce")
	m.load_state(m.save_state())
	check(is_equal_approx(m.manca(), qui) and m.chiamabile(), "salvata e ricaricata, la cabina è dov'era")
	_p.teleport(Vector3(-29.0, F + 0.05, 21.6))
	await _fisica(5)
	check(c.conta.fase == ContaLei.Fase.FINITA, "nel canyon nord smette")
	var via := 0
	while (c.acqua.fase != AcquaDiLei.Fase.LONTANA or AcquaDiLei._lei.visible) and via < 720:
		await get_tree().physics_frame
		via += 1
	check(via < 300, "e se ne va in %.1f s" % (via / 60.0))
	t.free()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
