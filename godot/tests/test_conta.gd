extends Node
## La conta (ContaLei), in una stanza di prova con quattro ripari:
## 1. chi si sposta mentre conta e poi sta dietro un riparo non viene mai scoperto; le note e i secondi dei giri;
## 2. impara: chi resta sempre dietro lo stesso riparo riceve il cucù, poi il riparo se ne va;
## 3. chi resta allo scoperto: la prima volta fa finta di niente, la seconda sale con l'avviso intero.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_conta.gd

var _ok := 0
var _ko := 0
var _r: Node3D
var _p: Player
var _a: AcquaDiLei
var _u: Marker3D
var _casse: Array[Node3D] = []


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _corpo(pos: Vector3, mis: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = mis
	cs.shape = f
	cs.position.y = mis.y * 0.5
	b.add_child(cs)
	b.position = pos
	b.set_meta(&"misure", mis)
	_r.add_child(b)
	return b


func _stanza() -> void:
	if _r:
		_r.free()
	GameState.reset_progress()
	_r = Node3D.new()
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	_casse.clear()
	for l in [[Vector3(0, -0.4, -16), Vector3(40, 0.4, 25)], [Vector3(0, -0.4, 16), Vector3(40, 0.4, 25)], [Vector3(-12, -0.4, 0), Vector3(17, 0.4, 8)],
			[Vector3(12, -0.4, 0), Vector3(17, 0.4, 8)]]:
		_corpo(l[0], l[1])
	for k in 4:
		var c := _corpo(Vector3(-6.0 + 4.0 * k, 0, 7.0), Vector3(1.4, 1.5, 1.0))
		c.name = "Cassa%d" % k
		_casse.append(c)
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	_r.add_child(_p)
	_p.teleport(Vector3(-6, 0.05, 8.2))
	_a = AcquaDiLei.new()
	_a.pelo = -0.2
	_a.letale = false
	_a.pausa_dopo = 0.2
	_u = Marker3D.new()
	_a.add_child(_u)
	_u.position = Vector3(0, -0.2, 0)
	var l2: Array[Node3D] = [_u]
	_a.punti_uscita = l2
	_r.add_child(_a)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)


func _dietro(c: Node3D) -> Vector3:
	var via := ((c.global_position - _u.global_position) * Vector3(1, 0, 1)).normalized()
	var q := c.global_position + via * 1.05
	q.y = 0.05
	return q


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false

	print("1. Chi rispetta la regola")
	_stanza()
	await _fisica(5)
	var c := ContaLei.crea(_a, _u, _casse)
	var note := [0, 0]
	var tempi: Array = []
	var ore := [0.0]
	c.nota.connect(func(i: int, _q: int) -> void:
		note[0] += 1
		if i == 0:
			ore[0] = Engine.get_physics_frames())
	c.ascolta.connect(func() -> void: tempi.append((Engine.get_physics_frames() - ore[0]) / 60.0))
	c.comincia()
	Input.action_press(&"crouch")
	var qui := 0
	for i in 60 * 75:
		await get_tree().physics_frame
		if c.fase == ContaLei.Fase.CONTA and c._t < 0.02:
			qui = (qui + 1) % 4
		if c.fase == ContaLei.Fase.CONTA:
			var d := (_dietro(_casse[qui]) - _p.global_position) * Vector3(1, 0, 1)
			if d.length() > 0.03:
				var q := _p.global_position + d.normalized() * minf(d.length(), 3.4 / 60.0)
				q.y = 0.05
				_p.teleport(q)
		if tempi.size() >= 4:
			break
	check(tempi.size() >= 4 and absf(tempi[0] - 12.0) < 0.2 and absf(tempi[1] - 8.0) < 0.2 and absf(tempi[2] - 5.0) < 0.2, "i giri: %s s" % [tempi])
	check(note[0] >= 10 + 8 + 6, "le note: %d" % note[0])
	check(c.volte == 0, "dietro i ripari non lo scopre mai (%d)" % c.volte)
	c.smetti()
	Input.action_release(&"crouch")

	print("2. Chi non si sposta mai")
	_stanza()
	await _fisica(5)
	c = ContaLei.crea(_a, _u, _casse)
	var cucu := [0]
	var tolto := [null]
	c.cucu.connect(func(_x: Node3D) -> void: cucu[0] += 1)
	c.riparo_tolto.connect(func(x: Node3D) -> void: tolto[0] = x)
	var da := _casse[1].global_position
	_p.teleport(_dietro(_casse[1]))
	Input.action_press(&"crouch")
	c.comincia()
	for i in 60 * 90:
		await get_tree().physics_frame
		if tolto[0]:
			break
	await _fisica(80)
	check(cucu[0] >= 1, "la seconda volta fa cucù (%d)" % cucu[0])
	check(tolto[0] == _casse[1] and _casse[1].global_position.distance_to(da) > 1.8, "la terza il riparo se ne va (%.1f m)" % _casse[1].global_position.distance_to(da))
	Input.action_release(&"crouch")
	c.smetti()

	print("3. Chi resta allo scoperto")
	_stanza()
	await _fisica(5)
	c = ContaLei.crea(_a, _u, _casse)
	var volte: Array = []
	c.scoperto.connect(func(n: int) -> void: volte.append(n))
	c.comincia()
	var allo_scoperto := Vector3(0.0, 0.05, 6.6)
	var finta := false
	var avviso := 0.0
	var esce := false
	for i in 60 * 90:
		_p.teleport(allo_scoperto)
		await get_tree().physics_frame
		finta = finta or c.fase == ContaLei.Fase.FINTA
		if _a.fase in [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO]:
			avviso += 1.0 / 60.0
		if _a.fase == AcquaDiLei.Fase.ESCE:
			esce = true
			break
	check(volte == [1, 2] and finta, "la prima volta fa finta di niente (%s)" % [volte])
	check(esce and avviso >= 3.45, "la seconda sale con l'avviso intero (%.2f s)" % avviso)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
