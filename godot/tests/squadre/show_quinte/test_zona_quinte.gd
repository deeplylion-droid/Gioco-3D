extends Node
## Le quinte dentro la sala vera: dalle pozze in poi si caricano nel thread e si costruiscono a pezzi, la porta degli
## artisti resta chiusa finché non sono pronte, poi si apre e ci si entra a piedi; lontano, si tolgono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_zona_quinte.gd

var _no := 0


func check(v: bool, cosa: String) -> void:
	print("  %s %s" % ["OK " if v else "NO ", cosa])
	if not v:
		_no += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 900:
		await get_tree().process_frame
		if GameState.player and get_tree().current_scene:
			break
	for i in 30:
		await get_tree().physics_frame
	var p := GameState.player
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var z := get_tree().current_scene.find_child("ZonaQuinte", true, false) as ZonaQuinte
	check(z != null, "il caricatore è nella Risalita")
	if z == null:
		get_tree().quit(1)
		return
	check(z.quinte == null and not AttesaZone.e_pronta(&"show_quinte"), "prima delle pozze non c'è niente in memoria")
	GameState.snapshot["order"] = 148
	p.teleport(ZonaQuinte.PORTA + Vector3(0.0, 0.05, -1.1))
	for i in 5:
		await get_tree().physics_frame
	check(z._porta.rotation.y < 0.05, "la porta è chiusa finché la zona non è pronta")
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"show_quinte") and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
	check(z.quinte != null and z.quinte.costruita, "pronta in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for i in 60:
		await get_tree().physics_frame
	check(z._porta.rotation.y > 1.6, "la porta si apre")
	var meta := Vector3(-18.9, 0, 41.6)
	for i in 60 * 5:
		var d := meta - p.global_position
		if Vector2(d.x, d.z).length() < 0.35:
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	check(p.global_position.distance_to(meta) < 0.6 and absf(p.global_position.y) < 0.1, "si entra a piedi (%s)" % str(p.global_position.snapped(Vector3.ONE * 0.01)))
	check(GameState.snapshot.get("order", 0) == QuinteShow.ORDINI["porta"], "il checkpoint della porta (%s)" % str(GameState.snapshot.get("order")))
	p.teleport(Vector3(20, 0.1, -10))
	for i in 30:
		await get_tree().process_frame
	check(z.quinte == null, "lontano si toglie")
	print("RISULTATO: %d no" % _no)
	get_tree().quit(1 if _no else 0)
