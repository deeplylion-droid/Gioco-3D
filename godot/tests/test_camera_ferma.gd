extends Node
## L'orizzonte sta fermo (documento mani, sezione 9): camminando, fermandosi, andando di lato, atterrando e con la paura
## al massimo, la camera non gira da sola a più di 12 gradi al secondo, e il rollio resta sotto 0,8 gradi.
## Il getto resta fuori: il suo colpo di 0,6 gradi è voluto (RegiaCamera.colpo, squadra post-camera).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_camera_ferma.gd

var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var stanza := Node3D.new()
	get_tree().root.add_child(stanza)
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(200, 1, 200)
	b.add_child(cs)
	b.position.y = -0.5
	stanza.add_child(b)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	stanza.add_child(p)
	for i in 10:
		await get_tree().process_frame
	var c := Corpo.di(p)
	c.paura = 1.0
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(20.0)
	var prima := p.camera.global_basis
	var peggio := 0.0
	var rollio := 0.0
	var dove := ""
	for q in [["move_forward", 40], ["", 30], ["move_left", 40], ["move_right", 40], ["", 20], ["move_forward,sprint", 60], ["", 30], ["jump", 70], ["", 90]]:
		for a in String(q[0]).split(",", false):
			Input.action_press(a)
		for i in int(q[1]):
			await get_tree().process_frame
			var ora := p.camera.global_basis
			var g := rad_to_deg(prima.get_rotation_quaternion().angle_to(ora.get_rotation_quaternion())) / get_process_delta_time()
			if g > peggio:
				peggio = g
				dove = q[0]
			rollio = maxf(rollio, absf(rad_to_deg(asin(clampf(ora.x.y, -1.0, 1.0)))))
			prima = ora
		for a in String(q[0]).split(",", false):
			Input.action_release(a)
	print("  peggio %.1f gradi/s (%s), rollio %.2f" % [peggio, dove, rollio])
	if peggio >= 12.0:
		_ko += 1
		printerr("KO  la camera gira da sola a %.1f gradi/s" % peggio)
	if rollio >= 0.8:
		_ko += 1
		printerr("KO  rollio di %.2f gradi" % rollio)
	print("test_camera_ferma: ", 2 - _ko, " ok, ", _ko, " ko")
	get_tree().quit(1 if _ko else 0)
