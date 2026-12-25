extends Node
## La zona che ospita il corpo di lei viene tolta mentre un'altra scena la usa (jilly-mente). In Godot 4.7.2 chiamare una
## funzione di uno script su un oggetto liberato chiude il gioco: qui le si toglie il corpo durante la conta, il giro del faro, la
## scena da sola, la presa, e mentre la mente la sta mandando. Se il test arriva in fondo, il gioco è rimasto in piedi.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lei_sparisce.gd

var _ok := 0
var _ko := 0
var _r: Node3D
var _p: Player
var _a: AcquaDiLei
var _u: Marker3D


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _acqua(x: float) -> AcquaDiLei:
	var a := AcquaDiLei.new()
	a.pelo = -0.2
	a.letale = false
	var u := Marker3D.new()
	a.add_child(u)
	u.position = Vector3(x, -0.2, 0)
	var l: Array[Node3D] = [u]
	a.punti_uscita = l
	_r.add_child(a)
	return a


## Il corpo passa sotto lo specchio di un'altra zona, e quella zona viene tolta.
func _porta_via() -> void:
	var altra := _acqua(30.0)
	AcquaDiLei._lei.reparent(altra, true)
	altra.free()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	_r = Node3D.new()
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 0.2, 40)
	suolo.add_child(cs)
	suolo.position = Vector3(0, -0.1, 23.0)
	_r.add_child(suolo)
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_r.add_child(_p)
	_p.teleport(Vector3(0, 0.05, 6))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	_a = _acqua(0.0)
	_u = _a.punti_uscita[0]
	await _passi(5)

	print("La conta")
	var niente: Array[Node3D] = []
	for f in [ContaLei.Fase.CONTA, ContaLei.Fase.CERCA]:
		var c := ContaLei.crea(_a, _u, niente)
		c.comincia()
		for i in 60 * 30:
			await get_tree().physics_frame
			if c.fase == f:
				break
		check(c.fase == f, "è in fase %s" % ContaLei.Fase.keys()[f])
		_porta_via()
		await _passi(60)
		check(is_instance_valid(AcquaDiLei._lei), "       tolta la sua zona: il corpo si ricrea")
		await _passi(60 * 5)
		check(c.fase == ContaLei.Fase.CONTA, "       e riaffiora, e conta da capo")
		c.smetti()
		await _passi(60 * 4)
		c.free()

	print("La scena da sola")
	var s := ScenaSola.crea(_a, _u, &"il_sorriso", 20.0)
	check(s != null, "comincia")
	await _passi(60 * 4)
	s.ti_ha_visto()
	await _passi(20)
	_porta_via()
	await _passi(60 * 4)
	check(not is_instance_valid(s) or s.is_queued_for_deletion(), "si chiude da sola")

	print("La presa")
	_a.affiora(_u, _p.global_position)
	await _passi(30)
	var m := MorteLei.new()
	add_child(m)
	m.comincia(AcquaDiLei._lei, _p.camera.global_transform, &"fila")
	m.passo(0.5)
	_porta_via()
	check(m.passo(1.0).origin.is_finite(), "la camera resta dov'è")
	m.free()
	await _passi(30)

	print("La mente")
	var b := _acqua(5.0)
	var fuori := Marker3D.new()
	_r.add_child(fuori)
	Lei.specchio(&"via", &"prova", b, fuori, {}, [Vector3(0, 0, 9)])
	b.free()
	check(not Lei._vivo(&"via"), "sa che quello specchio non c'è più")
	Lei._esegui({"verbo": &"avvisa", "specchio": &"via"})
	Lei._esegui({"verbo": &"sola", "specchio": &"via", "scena": {"id": "il_sorriso"}, "durata": 5.0})
	await _passi(30)
	check(true, "gli ordini cadono nel vuoto")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
