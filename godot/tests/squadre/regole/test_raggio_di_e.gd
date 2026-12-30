extends Node
## Il raggio di E (Interactor), com'era nella 0.6.1, con due aggiunte:
## 1. una cosa di prima si prende solo se sta esattamente sotto il mirino;
## 2. una cosa spenta davanti non copre quella dietro;
## 3. le cose delle zone nuove (gruppo Interactor.LARGHE) si prendono anche mancandole di dieci centimetri, non di trenta;
## 4. ma mai attraverso un muro, e quella sotto il mirino vince sempre.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/regole/test_raggio_di_e.gd

var _ok := 0
var _ko := 0
var _r: Node3D
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cosa(dove: Vector3, larga := false) -> Interactable:
	var i := Interactable.new()
	i.prompt = "Prova"
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.1
	f.shape = s
	i.add_child(f)
	if larga:
		i.add_to_group(Interactor.LARGHE)
	_r.add_child(i)
	i.global_position = dove
	return i


func _solido(dove: Vector3, misure: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misure
	f.shape = s
	b.add_child(f)
	b.position = dove
	_r.add_child(b)
	return b


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	_r = Node3D.new()
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	_solido(Vector3(0, -0.5, 0), Vector3(20, 1, 20))
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_r.add_child(_p)
	_p.position.y = 0.05
	await _passi(30)
	_p.set_look(0.0, 0.0)
	await _passi(4)
	var o := _p.get_eye_position()
	var trova := func() -> Interactable:
		await _passi(20)
		return _p.interactor.current

	print("1. Le cose di prima")
	var a := _cosa(o + Vector3(0, 0, -1.5))
	check(await trova.call() == a, "sotto il mirino si prende")
	a.global_position = o + Vector3(0.18, 0, -1.5)
	check(await trova.call() == null, "mancata di otto centimetri no, come nella 0.6.1")

	print("2. Una cosa spenta davanti")
	a.global_position = o + Vector3(0, 0, -1.5)
	var davanti := _cosa(o + Vector3(0, 0, -1.0))
	davanti.enabled = false
	check(await trova.call() == a, "si prende quella dietro")
	davanti.enabled = true
	check(await trova.call() == davanti, "accesa, si prende lei")
	davanti.free()
	a.free()

	print("3. Le cose delle zone nuove")
	var n := _cosa(o + Vector3(0.18, 0, -1.5), true)
	check(await trova.call() == n, "mancata di otto centimetri si prende")
	n.global_position = o + Vector3(0.40, 0, -1.5)
	check(await trova.call() == null, "di trenta no")
	n.global_position = o + Vector3(0.18, 0, -3.0)
	check(await trova.call() == null, "troppo lontana no")

	print("4. I muri e il mirino")
	n.global_position = o + Vector3(0.18, 0, -1.5)
	var muro := _solido(o + Vector3(0.3, 0, -1.0), Vector3(0.45, 2.0, 0.05))
	check(await trova.call() == null, "dietro un muro no")
	muro.free()
	var b := _cosa(o + Vector3(0, 0, -1.8))
	check(await trova.call() == b, "quella sotto il mirino vince su quella accanto")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
