extends Node
## Costruisce le quinte da sole, senza schermo, e controlla che ci sia tutto: veloce, per trovare gli errori di script.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_quinte_costruzione.gd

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
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var t0 := Time.get_ticks_msec()
	var z := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as QuinteShow
	z.position = QuinteShow.ORIGINE
	r.add_child(z)
	check(z.costruita, "costruita in %d ms" % (Time.get_ticks_msec() - t0))
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.teleport(Vector3(-18.6, 0.05, 40.5))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var tri := 0
	var draw := 0
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			draw += (n as MeshInstance3D).mesh.get_surface_count()
			tri += (n as MeshInstance3D).mesh.get_faces().size() / 3
	print("  triangoli %d, superfici %d, luci %d" % [tri, draw, z.find_children("*", "Light3D", true, false).size()])
	# le zone si chiamano come le chiamano la curva, la nave e i colori; il Regista ha i suoi punti, e partono
	for n in z.find_children("*", "ZonaRegista", true, false):
		check(Regista.curva["zone"].has(String((n as ZonaRegista).id)), "la zona «%s» è nella curva" % (n as ZonaRegista).id)
	var punti := z.find_children("*", "PuntoRegista", true, false)
	check(punti.size() >= 6, "%d punti del Regista" % punti.size())
	for n: PuntoRegista in punti:
		check(n.parti(), "parte «%s»" % n.evento)
	for f in ["sx", "dx"]:
		check(ResourceLoader.exists("res://assets/storia_disegni/impronta_%s.png" % f), "l'orma %s c'è" % f)
	for i in 240:
		await get_tree().process_frame
	var l: Array = z.camerini.lampada_costumi
	check(is_equal_approx((l[0] as OmniLight3D).light_energy, l[2]), "la lampadina dei costumi torna com'era")
	# il giro a piedi: da ogni posto si arriva al successivo
	var strada := [Vector3(-18.6, 0, 40.5), Vector3(-19.2, 0, 42.1), Vector3(-26, 0, 42.1), Vector3(-32.4, 0, 42.1), Vector3(-34.0, 0, 42.6), Vector3(-34.0, 0, 44.75),
		Vector3(-34.0, 0, 46.3), Vector3(-40.3, 0, 46.4), Vector3(-40.8, 0, 47.0), Vector3(-42.6, 0, 47.0), Vector3(-44.6, 0, 46.62), Vector3(-46.9, 0, 46.5), Vector3(-46.9, -0.36, 44.8),
		Vector3(-45.8, -0.36, 39.0), Vector3(-45.8, 0, 31.2), Vector3(-48.3, 0, 30.75)]
	p.teleport(strada[0] + Vector3(0, 0.05, 0))
	for i in 5:
		await get_tree().physics_frame
	for i in range(1, strada.size()):
		var meta: Vector3 = strada[i]
		var t := 0
		while Vector2(p.global_position.x - meta.x, p.global_position.z - meta.z).length() > 0.3 and t < 60 * 9:
			var d := meta - p.global_position
			p.set_look(atan2(-d.x, -d.z), 0.0)
			Input.action_press(&"move_forward")
			await get_tree().physics_frame
			t += 1
		check(t < 60 * 9, "a piedi fino a %s (%.1f s, sei a %s)" % [str(meta), t / 60.0, str(p.global_position.snapped(Vector3.ONE * 0.1))])
		if t >= 60 * 9:
			p.teleport(meta + Vector3(0, 0.1, 0))
	Input.action_release(&"move_forward")
	print("RISULTATO: %d no" % _no)
	get_tree().quit(1 if _no else 0)
