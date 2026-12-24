extends Node
## I primi tre ricordi di lei (jilly-mente, 6), una partita finta per ricordo:
## 1. l'hai spruzzata mentre giocava: una volta, testa dritta per cinque minuti; tre volte, il broncio: dietro l'oblò ti
##    dà le spalle; se resti quattro secondi si volta, palpebra lenta, pace fatta, e non succede più;
## 2. dove ti nascondi: il nascondiglio preferito; la terza volta che la sala ricomincia ce l'ha in braccio lei;
## 3. dove ti ha preso: ripassando guarda quel punto, non te, una volta sola;
## 4. tutto torna dopo un salvataggio, e una partita nuova lo dimentica.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ricordi.gd

const R := preload("res://scripts/game/stato_lei.gd")
var _ok := 0
var _ko := 0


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


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var pav := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(80, 0.2, 80)
	cs.shape = f
	pav.add_child(cs)
	pav.position.y = -0.1
	r.add_child(pav)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	await _fisica(5)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)

	print("1. Gli spruzzi")
	check(Lei.gioca(), "all'inizio gioca")
	R.spruzzata(Lei._orologio)
	check(not Lei.gioca() and not R.broncio(), "uno spruzzo: testa dritta, niente broncio")
	check(not R.offesa(Lei._orologio + 301.0), "dopo cinque minuti le passa")
	R.spruzzata(Lei._orologio)
	R.spruzzata(Lei._orologio)
	check(R.broncio(), "tre: il broncio")
	var o := ObloLei.new()
	o.position = Vector3(0, 1.5, -4)
	r.add_child(o)
	p.teleport(Vector3(0, 0.05, -1.4))
	p.look_at_point(Vector3(0, 1.5, 10))
	await _fisica(20)
	check(o.stato == ObloLei.Stato.PRONTA and o.lei.lei.rotation.y > 3.0, "dietro l'oblò ti dà le spalle")
	p.look_at_point(o._davanti())
	var t := 0.0
	while o._broncio and t < 10.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await _fisica(110)
	check(t > 3.8 and t < 6.0 and absf(o.lei.lei.rotation.y) < 0.01, "resti quattro secondi e si volta (%.1f s)" % t)
	check(not R.broncio() and Lei.gioca(), "pace fatta: gioca di nuovo")
	o.queue_free()
	await _fisica(5)

	print("2. I nascondigli")
	for i in 3:
		R.nascosto_in(&"Fila3_orsacchiotto")
	R.nascosto_in(&"Fila1_lettino")
	check(R.preferito() == &"Fila3_orsacchiotto", "ricorda il preferito")
	R.sale = 2
	var c := TiCerca.new()
	c.vasca = (load("res://scenes/props/water_tank.tscn") as PackedScene).instantiate() as WaterTank
	r.add_child(c.vasca)
	r.add_child(c)
	var ogg := (load("res://assets/ambiente/sala/sala_oggetti.glb") as PackedScene).instantiate()
	r.add_child(ogg)
	c.metti_la_fila(ogg)
	check(c.fila.size() == 6 and c.in_braccio != null and not c.fila.any(func(g: Node) -> bool: return "Fila3" in g.name),
			"la terza volta l'orsacchiotto non è più nella fila: ce l'ha lei")
	c.queue_free()
	ogg.queue_free()

	print("3. Dove ti ha preso")
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	r.add_child(m)
	m.global_position = Vector3(10, -1.1, 0)
	R.preso_in(Vector3(12, 0, 6))
	p.teleport(Vector3(9, 0.05, 6))
	await _fisica(5)
	check(Lei.sguardo(m, p.camera.global_position).distance_to(Vector3(12, 0.4, 6)) < 0.01, "guarda il punto, non te")
	await _fisica(200)
	Lei.sguardo(m, p.camera.global_position)
	await _fisica(3)
	check(Lei.sguardo(m, p.camera.global_position).distance_to(p.camera.global_position) < 0.01, "poi di nuovo te, e non lo rifà")

	print("4. Il salvataggio")
	R.spruzzata(0.0)
	var d: Variant = JSON.parse_string(JSON.stringify(R.salva()))
	R.azzera()
	check(R.preferito() == &"" and R.prese.is_empty() and R.spruzzi == 0, "partita nuova: non ricorda niente")
	R.carica(d)
	check(R.preferito() == &"Fila3_orsacchiotto" and R.prese.size() == 1 and R.spruzzi == 1 and R.risposte.has(&"broncio"), "dal salvataggio ricorda tutto")
	R.azzera()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
