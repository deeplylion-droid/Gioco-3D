extends Node
## La conta del deposito giocata davvero, coi comandi (jilly-mente): quanto ci si nasconde e quanto ci si mette, dalla tessera al
## montacarichi. "fretta": di corsa all'argano e poi nel canyon. "calma": gira l'argano, si nasconde quando cerca, va quando conta.
## Uso: ... run.gd -- res://tests/misura_conta.gd [fretta|calma]

const F := DepositoPremi.PIANO
var p: Player
var c: ContaDeposito
var m: Montacarichi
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


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var fretta: bool = a.size() > 1 and a[1] == "fretta"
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
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.teleport(Vector3(-38.4, F + 0.05, 25.4))
	var t := TesseraRubata.new()
	t.stato = TesseraRubata.Stato.RIPRESA
	c = ContaDeposito.monta(s, t)
	var scoperti := [0]
	c.conta.scoperto.connect(func(_n: int) -> void: scoperti[0] += 1)
	var giri := [0]
	c.conta.cerca.connect(func() -> void: giri[0] += 1)
	if fretta:
		Input.action_press(&"sprint")
	await _vai(-38.0, 21.5)
	await _vai(-33.35, 21.5)
	m.chiama()
	SensoDiLei.rumore(p.global_position, 0.9, &"leva", 20.0)
	var tirata := _t
	if fretta:
		await _vai(-29.0, 21.4)
		print("nel canyon a %.1f s, lei è in fase %s, ricerche viste %d" % [_t, ContaLei.Fase.keys()[c.conta.fase], giri[0]])
	else:
		await _vai(-34.6, 21.65)
		Input.action_press(&"crouch")
		var pronto := false
		while _t < tirata + 60.0 and not GameState.is_dying:
			await _passo()
			pronto = pronto or m.stato == Montacarichi.Stato.FERMO_GIU
			if pronto and c.conta.conta_adesso() and c.conta._t < 1.0:
				break
		Input.action_release(&"crouch")
		await _vai(-29.0, 21.4)
	await _vai(-27.7, 21.4)
	await _vai(-27.7, 23.2)
	await _vai(-23.4, 23.2)
	print("%s: argano a %.1f s, davanti al montacarichi a %.1f s; ricerche %d, scoperto %d, preso %s; montacarichi %s" % [
			"fretta" if fretta else "calma", tirata, _t, giri[0], scoperti[0], GameState.is_dying, Montacarichi.Stato.keys()[m.stato]])
	t.free()
	get_tree().quit()
