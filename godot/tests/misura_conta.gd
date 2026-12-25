extends Node
## La conta del deposito giocata coi comandi (jilly-mente), dalla tessera al canyon nord. Tre giocatori: "calma" aspetta che conti,
## "fretta" corre e si nasconde solo quando lei smette di contare, "ostinata" gira l'argano e non si nasconde mai.
## Uso: ... run.gd -- res://tests/misura_conta.gd [calma|fretta|ostinata]

const F := DepositoPremi.PIANO
var p: Player
var c: ContaDeposito
var m: Montacarichi
var argano: ArganoMontacarichi
var _t := 0.0


func _ready() -> void:
	_run.call_deferred()


func _passo() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0


func _vai(x: float, z: float) -> void:
	Input.action_press(&"move_forward")
	for i in 900:
		var q := Vector3(x, 0, z) - p.global_position
		if Vector2(q.x, q.z).length() < 0.45 or GameState.is_dying:
			break
		p.set_look(atan2(-q.x, -q.z), 0.0)
		await _passo()
		if i > 200 and i % 200 == 0:
			var urti := []
			for k in p.get_slide_collision_count():
				var h := p.get_slide_collision(k)
				urti.append([(h.get_collider() as Node).name, h.get_position().snapped(Vector3.ONE * 0.01), h.get_normal().snapped(Vector3.ONE * 0.1)])
			print("fermo ", p.global_position.snapped(Vector3.ONE * 0.01), " verso ", x, " ", z, " vel ", p.velocity.snapped(Vector3.ONE * 0.1), " urti ", urti)
	Input.action_release(&"move_forward")


func _gira_finche(si: Callable) -> void:
	Input.action_press(&"interact")
	argano.interact(p)
	while m.stato != Montacarichi.Stato.FERMO_GIU and si.call() and not GameState.is_dying:
		await _passo()
	Input.action_release(&"interact")
	await _passo()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var modo: String = a[1] if a.size() > 1 else "calma"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var s := DepositoPremi.new()
	r.add_child(s)
	m = Montacarichi.new()
	r.add_child(m)
	argano = ArganoMontacarichi.new()
	argano.montacarichi = m
	r.add_child(argano)
	argano.position = Vector3(-33.35, F + 1.15, DepositoPremi.Z0)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	# (davanti alla cassetta, in fondo alla rulliera)
	p.teleport(Vector3(-39.0, F + 0.05, 23.9))
	var t := TesseraRubata.new()
	t.stato = TesseraRubata.Stato.RIPRESA
	c = ContaDeposito.monta(s, t)
	c.argano = argano
	var preso := [false]
	c.acqua.presa.connect(func() -> void: preso[0] = true)
	var giri := [0]
	c.conta.cerca.connect(func() -> void:
		giri[0] += 1
		var q: Vector3 = c.conta._mete[0][0]
		print("  ricerca %d a %.1f s: guarda per prima cosa a %.1f m dall'argano; tu sei a %.1f; manca %.2f" % [giri[0], _t,
				AcquaDiLei._in_pianta(q, argano.global_position), AcquaDiLei._in_pianta(p.global_position, argano.global_position), m.manca()]))
	c.conta.scoperto.connect(func(n: int) -> void: print("  scoperto %d a %.1f s" % [n, _t]))
	var nascosto := 0
	if modo == "calma":
		while c.conta.fase != ContaLei.Fase.CONTA:
			await _passo()
	else:
		Input.action_press(&"sprint")
	await _vai(-38.4, 21.5)
	while m.stato != Montacarichi.Stato.FERMO_GIU and _t < 120.0 and not GameState.is_dying and not preso[0]:
		await _vai(-33.35, 21.3)
		if modo == "ostinata":
			await _gira_finche(func() -> bool: return not preso[0])
			break
		await _gira_finche(func() -> bool: return c.conta.fase in [ContaLei.Fase.AFFIORA, ContaLei.Fase.CONTA])
		if m.stato == Montacarichi.Stato.FERMO_GIU:
			break
		await _vai(-32.0, 21.5)
		nascosto += 1
		Input.action_press(&"crouch")
		while c.conta.fase != ContaLei.Fase.CONTA and _t < 120.0 and not preso[0]:
			await _passo()
		Input.action_release(&"crouch")
	var giu := _t
	await _vai(-29.0, 21.4)
	print("%s: cabina %s a %.1f s, nel canyon a %.1f s; nascosto %d volte, ricerche %d, scoperto %d, preso %s" % [modo,
			"giù" if m.stato == Montacarichi.Stato.FERMO_GIU else "a %.2f" % m.manca(), giu, _t, nascosto, giri[0], c.conta.volte, preso[0]])
	t.free()
	get_tree().quit()
