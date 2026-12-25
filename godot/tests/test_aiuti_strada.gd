extends Node
## Chi si perde: i quattro gradini nell'ordine, verso il prossimo checkpoint; mai mentre comanda lei, mai se gli aiuti sono spenti.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_aiuti_strada.gd

var _ok := 0
var _no := 0
var gradi: Array[int] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var pav := StaticBody3D.new()
	pav.collision_layer = Layers.WORLD
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = Vector3(80, 1, 80)
	f.position.y = -0.5
	pav.add_child(f)
	r.add_child(pav)
	var cp: Array[Checkpoint] = []
	for d in [[10, Vector3(0, 1, 0)], [30, Vector3(-20, 1, 0)], [20, Vector3(0, 1, 18)]]:
		var c := Checkpoint.new()
		c.order = d[0]
		c.position = d[1]
		r.add_child(c)
		cp.append(c)
	var luci: Array[OmniLight3D] = []
	for z in [3.0, 16.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(1, 2.6, z)
		r.add_child(l)
		luci.append(l)
	var g := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(g)
	g.teleport(Vector3(0, 0.05, 0), 0.0)     # guarda verso -Z: la meta è alle spalle
	g.camera.make_current()
	await _passi(10)
	GameState.snapshot = {"order": 10}
	Regista.attivo = true
	Regista.azzera()
	Regista.aiuto_chiesto.connect(func(n: int, _z): gradi.append(n))
	var a := Regista.get_node(^"AiutiStrada") as AiutiStrada
	check(AiutiStrada.prossima_meta() == cp[2], "la meta è il prossimo in ordine, non il più vicino")
	Regista.aiuti = false
	Regista.smarrimento = 100.0
	await _passi(30)
	check(gradi.is_empty(), "modo «Da solo»: nessun aiuto")
	Regista.aiuti = true
	await _passi(12)
	check(gradi == [1] and a.ultimo.get("lampada") == luci[1], "75 s: esita la lampada vicino alla meta %s" % [gradi])
	var minima := 1.0
	for i in 60:
		await get_tree().physics_frame
		minima = minf(minima, luci[1].light_energy)
	await _passi(120)
	check(minima < 0.5 and is_equal_approx(luci[1].light_energy, 1.0) and is_equal_approx(luci[0].light_energy, 1.0), "cala e torna com'era (%.2f)" % minima)
	check((a.ultimo["dove"] as Vector3).z > 10.0, "le gocce dalla parte giusta")
	Regista.smarrimento = 151.0
	await _passi(12)
	var orme: Array = a.ultimo.get("impronte", [])
	check(gradi == [1, 2] and orme.size() == 6, "150 s: sei impronte (%d)" % orme.size())
	check(orme.all(func(d): return d.global_position.z > 14.0 and -d.global_basis.z.z > 0.9), "vicino alla meta e rivolte alla meta")
	Regista.smarrimento = 241.0
	await _passi(12)
	Regista.smarrimento = 361.0
	await _passi(12)
	check(gradi == [1, 2, 3, 4], "gli altri due nell'ordine %s" % [gradi])
	Regista.progresso(&"prova")
	check(Regista.smarrimento == 0.0, "chi si ritrova ricomincia da capo")
	g.set_look(PI, 0.0)
	await _passi(5)
	a.aiuta(2)
	check((a.ultimo["impronte"] as Array).is_empty(), "guardando lì non compaiono impronte")
	AiutiStrada.meta = cp[1]
	check(AiutiStrada.prossima_meta() == cp[1], "un enigma può dire la sua meta")
	AiutiStrada.meta = null
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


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
