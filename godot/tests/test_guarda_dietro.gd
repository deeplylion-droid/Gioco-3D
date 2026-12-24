extends Node
## Correre guardando indietro, la levetta che accelera, le mani più tolleranti e i bersagli che rispondono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_guarda_dietro.gd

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


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _gradi(a: float, b: float) -> float:
	return absf(rad_to_deg(wrapf(a - b, -PI, PI)))


func _run() -> void:
	Game.pause_on_focus_loss = false
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(200, 1, 200)
	suolo.add_child(cs)
	add_child(suolo)
	suolo.position.y = -0.5
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await _fisica(20)

	print("— tenere: lo sguardo dietro, le gambe avanti")
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _fisica(60)
	var z0 := p.global_position.z
	Input.action_press(&"guarda_dietro")
	await _fisica(17)
	check(_gradi(p.yaw, PI) < 1.0, "in un quarto di secondo guardi dietro (%.0f gradi)" % _gradi(p.yaw, 0.0))
	await _fisica(60)
	var v := Vector2(p.velocity.x, p.velocity.z)
	check(p.velocity.z < -5.0 and v.length() < 5.3 and p.global_position.z < z0 - 5.0, "e corri ancora avanti a %.1f m/s" % v.length())
	p.water_pack.set_tank_amount(20.0)
	var bersaglio := WaterHitbox.new()
	var c2 := CollisionShape3D.new()
	c2.shape = SphereShape3D.new()
	bersaglio.add_child(c2)
	add_child(bersaglio)
	bersaglio.global_position = p.global_position + Vector3(0, 1.6, 9)
	Input.action_press(&"spray")
	await _fisica(24)
	Input.action_release(&"spray")
	check(bersaglio.total_received > 2.0, "e si spara all'indietro: %.1f litri addosso a chi insegue" % bersaglio.total_received)
	p.yaw += deg_to_rad(100.0)
	await _fisica(2)
	check(absf(_gradi(p.yaw, PI) - 60.0) < 1.0, "la mira gira al più di 60 gradi per parte (%.0f)" % _gradi(p.yaw, PI))
	Input.action_release(&"guarda_dietro")
	await _fisica(17)
	check(_gradi(p.yaw, 0.0) < 1.0 and not p.guarda_dietro, "lasci: guardi di nuovo avanti (%.1f)" % _gradi(p.yaw, 0.0))
	await _fisica(20)
	check(p.velocity.z < -5.3, "e non hai mai rallentato")

	print("— un tocco: mezzo giro")
	Input.action_press(&"guarda_dietro")
	await _fisica(5)
	Input.action_release(&"guarda_dietro")
	await _fisica(15)
	check(_gradi(p.yaw, PI) < 1.0 and not p.guarda_dietro, "un tocco gira di 180 gradi")
	await _fisica(40)
	check(p.velocity.z > 5.0, "e le gambe ti seguono")
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _fisica(20)

	print("— la levetta")
	p.set_look(0.0, 0.0)
	Input.action_press(&"guarda_destra", 1.0)
	var t := 0
	while _gradi(p.yaw, 0.0) < 175.0 and t < 120:
		await get_tree().process_frame
		t += 1
	Input.action_release(&"guarda_destra")
	check(t <= 55, "in fondo gira di 180 gradi in %.2f s (erano 1,2)" % (t / 60.0))
	p.set_look(0.0, 0.0)
	Input.action_press(&"guarda_destra", 0.5)
	for i in 60:
		await get_tree().process_frame
	Input.action_release(&"guarda_destra")
	check(_gradi(p.yaw, 0.0) < 40.0, "a metà resta fine per mirare (%.0f gradi in un secondo)" % _gradi(p.yaw, 0.0))

	print("— le mani")
	var cosa := Pickup.new()
	var c3 := CollisionShape3D.new()
	c3.shape = BoxShape3D.new()
	(c3.shape as BoxShape3D).size = Vector3(0.1, 0.1, 0.02)
	cosa.add_child(c3)
	add_child(cosa)
	p.teleport(Vector3.ZERO, 0.0)
	cosa.global_position = Vector3(0, 1.6, -1.8)
	p.look_at_point(Vector3(0.14, 1.6, -1.8))
	await _fisica(3)
	check(p.interactor.current == cosa, "un oggetto a 9 cm dal mirino si prende lo stesso")
	p.look_at_point(Vector3(0.4, 1.6, -1.8))
	await _fisica(3)
	check(p.interactor.current == null, "a 35 cm no")
	var muro := StaticBody3D.new()
	var c4 := CollisionShape3D.new()
	c4.shape = BoxShape3D.new()
	(c4.shape as BoxShape3D).size = Vector3(2, 3, 0.1)
	muro.add_child(c4)
	add_child(muro)
	muro.global_position = Vector3(0, 1.5, -1.0)
	p.look_at_point(Vector3(0.14, 1.6, -1.8))
	await _fisica(3)
	check(p.interactor.current == null, "e attraverso un muro mai")
	muro.queue_free()
	cosa.queue_free()

	print("— un pulsante parla la lingua comune")
	var b := WaterButton.new()
	add_child(b)
	b.global_position = Vector3(0, 1.6, -5)
	await _fisica(2)
	var hb := b._hitbox
	var k := [0.0]
	hb.progresso.connect(func(x: float) -> void: k[0] = maxf(k[0], x))
	hb.receive_water(0.25, b.global_position, Vector3.FORWARD)
	await _fisica(2)
	check(k[0] > 0.4 and not b.is_pressed, "dal primo litro risponde (%.2f) prima di scattare" % k[0])
	p.look_at_point(Vector3(0, 1.6, -5))
	await _fisica(12)
	check(p.get_node(^"HUD").mirino.segno == Mirino.Segno.CORONA, "il mirino fa la corona")
	p.look_at_point(Vector3(5, 1.6, -5))
	await _fisica(12)
	check(p.get_node(^"HUD").mirino.segno == Mirino.Segno.PUNTO, "e altrove torna il punto")
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
