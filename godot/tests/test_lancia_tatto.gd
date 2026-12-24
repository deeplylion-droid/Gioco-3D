extends Node
## La lancia (24 dicembre): ritardo zero, colpo, mira vera, un'acqua sola.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lancia_tatto.gd

var _ok := 0
var _ko := 0
var p: Player
var z: WaterPack
var disco: WaterHitbox
var colpi := []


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


func _scatola(dim: Vector3, dove: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = dim
	cs.shape = f
	b.add_child(cs)
	add_child(b)
	b.global_position = dove
	return b


## Fermo, pressione piena, 20 litri, disco a [param d] m davanti.
func _pronti(d: float, alto := 1.6) -> void:
	Input.action_release("spray")
	await _fisica(70)
	p.teleport(Vector3.ZERO, 0.0)
	disco.global_position = Vector3(0.0, alto, -d)
	z.set_tank_amount(20.0)
	z.pressione = 1.0
	p.look_at_point(disco.global_position)
	await _fisica(4)
	colpi.clear()


func _run() -> void:
	_scatola(Vector3(80, 1, 80), Vector3(0, -0.5, 0))
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	z = p.water_pack
	disco = WaterHitbox.new()
	var cs := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = 0.05
	f.height = 0.04
	cs.shape = f
	cs.rotation.x = PI * 0.5
	disco.add_child(cs)
	add_child(disco)
	disco.water_hit.connect(func(l: float, pt: Vector3, _d: Vector3) -> void: colpi.append([l, pt]))
	var muro := _scatola(Vector3(30, 20, 1), Vector3(0, 5, -60))
	await _fisica(20)

	print("— ritardo zero")
	await _pronti(6.0)
	Input.action_press("spray")
	var t := 0
	while z.stream.litri_in_volo() <= 0.0 and t < 60:
		await get_tree().physics_frame
		t += 1
	check(t <= 2, "il primo pezzetto esce entro 2 tick (%d)" % t)
	await _fisica(1)
	Input.action_release("spray")
	await _fisica(60)
	var usciti := 20.0 - z.tank_amount
	check(absf(usciti - 2.7) < 0.3, "un tocco a pressione piena è il colpo intero: %.2f l" % usciti)
	z.pressione = 0.0
	z.set_tank_amount(20.0)
	Input.action_press("spray")
	await _fisica(3)
	Input.action_release("spray")
	await _fisica(20)
	usciti = 20.0 - z.tank_amount
	check(usciti >= 0.5 and usciti < 0.9, "senza pressione un tocco sputa comunque %.2f l" % usciti)
	z.pressione = 0.0
	var pronta := [0]
	z.pressione_pronta.connect(func() -> void: pronta[0] = Engine.get_physics_frames())
	var da := Engine.get_physics_frames()
	await _fisica(110)
	check(absi(pronta[0] - da - 96) <= 3, "il manometro torna su in 1,6 s e fa tic (%d tick)" % (pronta[0] - da))

	print("— mira vera")
	for passo in ["", "move_right", "move_left"]:
		for d: float in [3.0, 6.0, 10.0, 14.0, 17.5]:
			for alto: float in ([1.6, 4.0] if passo == "" else [1.6]):
				await _pronti(d, alto)
				if passo != "":
					Input.action_press(passo)
					await _fisica(30)
				# mira sempre il centro, come un giocatore perfetto
				Input.action_press("spray")
				for i in 75:
					# (dove sarà l'occhio quando esce l'acqua: il corpo si muove prima della pompa)
					p.look_at_point(disco.global_position - p.velocity / 60.0)
					await get_tree().physics_frame
				Input.action_release("spray")
				if passo != "":
					Input.action_release(passo)
				var l := 0.0
				for c in colpi:
					l += c[0]
				var tot := 20.0 - z.tank_amount - z.stream.litri_in_volo()
				check(l > tot * 0.8, "disco di 10 cm a %.1f m, alto %.1f, %s: %.0f%% dell'acqua" \
						% [d, alto, "fermo" if passo == "" else passo, 100.0 * l / maxf(tot, 0.01)])

	print("— un'acqua sola")
	muro.global_position.z = -8.0
	disco.global_position = Vector3(0, -20, 0)
	await _fisica(60)
	p.teleport(Vector3.ZERO, 0.0)
	z.set_tank_amount(20.0)
	z.litri_arrivati = 0.0
	Input.action_press("spray")
	for i in 100:
		p.set_look(sin(i * 0.1) * 0.5, sin(i * 0.17) * 0.2)
		await get_tree().physics_frame
	Input.action_release("spray")
	await _fisica(90)
	usciti = 20.0 - z.tank_amount
	check(absf(usciti - z.litri_arrivati) < 0.01, "usciti %.2f l, arrivati %.2f l" % [usciti, z.litri_arrivati])
	for d: float in [0.6, 1.2, 1.45, 1.9]:
		muro.global_position.z = -d - 0.5
		await _fisica(3)
		p.teleport(Vector3.ZERO, 0.0)
		z.set_tank_amount(20.0)
		z.litri_arrivati = 0.0
		Input.action_press("spray")
		await _fisica(20)
		Input.action_release("spray")
		await _fisica(60)
		usciti = 20.0 - z.tank_amount
		check(absf(usciti - z.litri_arrivati) < 0.01 and absf(z._last_impact_point.z + d) < 0.06,
				"muro a %.2f m: arriva tutto, sul muro (%.2f, z %.2f)" % [d, z.litri_arrivati, z._last_impact_point.z])
	muro.global_position.z = -60.0

	print("— lei a tre metri")
	await _pronti(3.0)
	(cs.shape as CylinderShape3D).radius = 0.4
	disco.classe = WaterHitbox.Classe.TENUTA
	disco.riarma()
	var quando := [0]
	disco.riuscito.connect(func() -> void: quando[0] = Engine.get_physics_frames())
	await _fisica(3)
	da = Engine.get_physics_frames()
	Input.action_press("spray")
	await _fisica(60)
	Input.action_release("spray")
	check(quando[0] > 0 and quando[0] - da <= 24, "tre litri in faccia da 3 m in %.2f s dal tasto" % ((quando[0] - da) / 60.0))
	disco.classe = WaterHitbox.Classe.LIBERO

	print("— si versa, non si spara")
	var vasca: WaterTank = WaterTank.new()
	vasca.inner_size = Vector3(1.2, 0.5, 1.2)
	vasca.capacity_liters = 100.0
	vasca.fill = 0.8
	add_child(vasca)
	vasca.global_position = Vector3(0, 0, -2.2)
	await _pronti(30.0)
	p.look_at_point(Vector3(0, 0.4, -2.4))
	await _fisica(8)
	var prima := vasca.get_liters()
	Input.action_press("spray")
	await _fisica(3)
	Input.action_release("spray")
	await _fisica(60)
	usciti = 20.0 - z.tank_amount
	check(usciti < 0.9 and absf(vasca.get_liters() - prima - usciti) < 0.02, "dentro una vasca un tocco versa %.2f l, e ce ne arrivano %.2f" % [usciti, vasca.get_liters() - prima])
	vasca.queue_free()

	print("— quanto costa con 34 vasche")
	for i in 34:
		var v := WaterTank.new()
		v.inner_size = Vector3(1, 1, 1)
		v.fill = 0.5
		add_child(v)
		v.global_position = Vector3(-10.0 + (i % 6) * 4.0, 0, -6.0 - (i / 6) * 3.0)
	await _pronti(17.0, 3.0)
	Input.action_press("spray")
	await _fisica(40)
	Input.action_release("spray")
	var us := 0
	z.set_physics_process(false)
	Input.action_press("spray")
	for i in 60:
		z.set_tank_amount(20.0)
		var t0 := Time.get_ticks_usec()
		z._physics_process(1.0 / 60.0)
		us += Time.get_ticks_usec() - t0
		await get_tree().physics_frame
	Input.action_release("spray")
	z.set_physics_process(true)
	check(us / 60.0 < 400.0, "un tick di getto: %.0f µs" % (us / 60.0))
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
