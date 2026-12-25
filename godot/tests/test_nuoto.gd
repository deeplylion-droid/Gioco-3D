extends Node
## Nuotare: a galla, l'acqua che pesa, i bordi, i gommoni che si muovono, la corrente; e i tubi fra le vasche (litri veri).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_nuoto.gd

var _ok := 0
var _ko := 0
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scatola(dim: Vector3, dove: Vector3, animato := false) -> PhysicsBody3D:
	var b: PhysicsBody3D = AnimatableBody3D.new() if animato else StaticBody3D.new()
	if animato:
		(b as AnimatableBody3D).sync_to_physics = false
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = dim
	b.add_child(cs)
	add_child(b)
	b.global_position = dove
	return b


func _tieni(azioni: Array, tick: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _f(tick)
	for a in azioni:
		Input.action_release(a)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	# una vasca di 20 x 20 profonda 4, pelo a -0,3; bordo a nord a 0 (30 cm), a sud a +0,9 (troppo alto), a est una grata vietata
	_scatola(Vector3(24, 1, 24), Vector3(0, -4.8, 0))
	_scatola(Vector3(24, 6, 4), Vector3(0, -3, -12))
	_scatola(Vector3(24, 6, 4), Vector3(0, -2.1, 12))
	_scatola(Vector3(4, 6, 20), Vector3(12, -3, 0)).add_to_group(&"non_ci_si_aggrappa")
	_scatola(Vector3(4, 6, 20), Vector3(-12, -3, 0))
	var v := WaterVolume.new()
	v.nuotabile = true
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 4, 20)
	v.add_child(cs)
	add_child(v)
	v.position = Vector3(0, -2.3, 0)
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	var n := p.nuoto
	var z := p.water_pack
	z.set_tank_amount(0.0)
	await _f(5)

	print("— cadere e tornare su")
	p.teleport(Vector3(0, 3, 0), 0.0)
	var giu := 9.0
	for i in 130:
		await get_tree().physics_frame
		giu = minf(giu, p.get_eye_position().y)
	await _f(150)
	check(n.stato == Nuoto.Stato.NUOTA and giu < -0.4, "si va sotto (occhi a %.2f, pelo a -0,30)" % giu)
	check(absf(p.get_eye_position().y - (-0.3 + n.occhi_sopra)) < 0.05, "e si sta a galla con gli occhi un palmo sopra (%.2f)" % (p.get_eye_position().y + 0.3))
	z.set_tank_amount(20.0)
	await _f(120)
	check(p.get_eye_position().y < -0.3 + n.occhi_sopra - 0.02, "con la tanica piena un po' più bassi")

	print("— l'acqua pesa")
	p.set_look(0.0, 0.0)
	Input.action_press(&"move_forward")
	await _f(12)
	var subito := Vector2(p.velocity.x, p.velocity.z).length()
	await _f(100)
	var massima := 0.0
	for i in 70:
		await get_tree().physics_frame
		massima = maxf(massima, Vector2(p.velocity.x, p.velocity.z).length())
	Input.action_release(&"move_forward")
	await _f(15)
	var dopo := Vector2(p.velocity.x, p.velocity.z).length()
	check(subito < 1.0 and massima > 1.4 and massima < 2.1, "si parte piano (%.2f), si arriva a %.2f m/s" % [subito, massima])
	check(dopo > 0.8, "e si scivola ancora dopo aver smesso (%.2f)" % dopo)

	print("— i bordi")
	p.teleport(Vector3(0, -1.6, -8.0), 0.0)
	var presi := [0]
	n.aggrappato.connect(func(_q: Vector3, _m: Vector3) -> void: presi[0] += 1)
	await _f(60)
	await _tieni([&"move_forward"], 170)
	await _f(20)
	check(presi[0] == 1 and p.is_on_floor() and p.global_position.y > -0.05 and p.global_position.z < -10.0, "contro il bordo ci si aggrappa e si risale (%s)" % p.global_position.snapped(Vector3.ONE * 0.01))
	p.teleport(Vector3(0, -1.6, 8.5), PI)
	await _f(60)
	await _tieni([&"move_forward"], 200)
	check(n.stato == Nuoto.Stato.NUOTA and presi[0] == 1, "a un bordo di 1,20 m non si arriva")
	p.teleport(Vector3(8.5, -1.6, 0), -PI * 0.5)
	await _f(60)
	await _tieni([&"move_forward"], 200)
	check(n.stato == Nuoto.Stato.NUOTA and presi[0] == 1, "dove è vietato non ci si aggrappa")
	p.teleport(Vector3(-9.0, -1.6, 0), PI * 0.5)
	await _f(90)
	await _tieni([&"jump"], 3)
	await _f(90)
	check(p.is_on_floor() and p.global_position.x < -10.0, "col salto si sale anche da fermi")
	var gommone := _scatola(Vector3(2.4, 0.5, 2.4), Vector3(0, -0.2, -3), true)
	p.teleport(Vector3(0, -1.6, 0.2), 0.0)
	await _f(60)
	Input.action_press(&"move_forward")
	for i in 150:
		gommone.global_position.x += 0.5 / 60.0
		await get_tree().physics_frame
		if n.stato == Nuoto.Stato.SALE:
			Input.action_release(&"move_forward")
	Input.action_release(&"move_forward")
	await _f(10)
	check(p.is_on_floor() and absf(p.global_position.x - gommone.global_position.x) < 1.2 and p.global_position.y > 0.0, "su un gommone che va alla deriva si sale lo stesso")
	gommone.queue_free()

	print("— le scalette")
	var isola := _scatola(Vector3(2, 6, 2), Vector3(0, -2.6, 0))
	isola.add_to_group(&"non_ci_si_aggrappa")
	p.teleport(Vector3(0, -1.6, 2.6), 0.0)
	await _f(60)
	await _tieni([&"move_forward"], 120)
	check(p.global_position.z > 1.0 and p.nuoto.attivo(), "un'isola vietata non è un appiglio")
	var gradino := Marker3D.new()
	isola.add_child(gradino)
	gradino.position = Vector3(0, 3.03, 0.55)
	v.scalette.append(gradino)
	await _tieni([&"move_forward"], 90)
	check(p.is_on_floor() and p.global_position.y > 0.3, "ma dalla sua scaletta si sale (y %.2f)" % p.global_position.y)
	v.scalette.clear()
	isola.queue_free()

	print("— la corrente")
	var bocca := Node3D.new()
	add_child(bocca)
	bocca.position = Vector3(6, -3, 0)
	v.metti_risucchio(bocca, 2.4, 8.0)
	p.teleport(Vector3(0, -1.6, 0), 0.0)
	await _f(420)
	check(p.global_position.x > 2.0, "la bocca aperta ti tira (sei a %.1f, partivi da 0)" % p.global_position.x)
	p.teleport(Vector3(2, -1.6, 0), PI * 0.5)
	await _f(30)
	await _tieni([&"move_forward", &"sprint"], 180)
	check(p.global_position.x < 1.0, "ma nuotando forte se ne esce (%.1f)" % p.global_position.x)
	v.togli_risucchio(bocca)

	print("— i tubi: litri veri")
	var alta := WaterTank.new()
	alta.inner_size = Vector3(2, 2, 2)
	alta.capacity_liters = 100.0
	alta.fill = 0.9
	add_child(alta)
	alta.global_position = Vector3(60, 2, 0)
	alta.set_mix(WaterMix.pura(WaterMix.BLU))
	var bassa := WaterTank.new()
	bassa.inner_size = Vector3(2, 3, 2)
	bassa.capacity_liters = 150.0
	bassa.fill = 0.0
	add_child(bassa)
	bassa.global_position = Vector3(64, 0, 0)
	var t := Travaso.new()
	t.da = alta
	t.a = bassa
	add_child(t)
	t.global_position = Vector3(61, 2, 0)
	var tutti := alta.get_liters() + bassa.get_liters()
	await _f(60)
	check(bassa.get_liters() == 0.0, "a valvola chiusa non passa niente")
	t.apertura = 1.0
	await _f(300)
	check(bassa.get_liters() > 20.0 and absf(alta.get_liters() + bassa.get_liters() - tutti) < 0.1, "aperta: %.0f litri scendono e nessuno si perde" % bassa.get_liters())
	check(WaterMix.frazione(bassa.mix, WaterMix.BLU) > 0.99, "e portano il loro colore")
	await _f(1500)
	check(absf(alta.get_surface_global_y() - bassa.get_surface_global_y()) < 0.08 or alta.get_liters() < 0.5, "alla fine i peli sono pari (%.2f e %.2f)" % [alta.get_surface_global_y(), bassa.get_surface_global_y()])
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
