extends Node
## Perché un muro va bene o no per le lune, a ogni salvataggio di una scena (senza schermo). Uso: ... -- res://tests/diagnosi_lune.gd [scena]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	RenderingServer.render_loop_enabled = false      # (niente da disegnare: serve solo l'albero delle mesh)
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	get_tree().change_scene_to_file(a[1] if a.size() > 1 and a[1].begins_with("res:") else "res://tests/scene/infermeria_gioco_prova.tscn")
	for i in 600:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 30:
		await get_tree().physics_frame
	var g := GameState.player
	for c: Checkpoint in get_tree().current_scene.find_children("*", "Checkpoint", true, false):
		var t := c.get_spawn_transform()
		g.teleport(t.origin, t.basis.get_euler().y)
		for i in 5:
			await get_tree().physics_frame
		var t0 := Time.get_ticks_msec()
		var righe := []
		for n in [1, 7, 30]:
			righe.append("%d:%s" % [n, LuneSulMuro.cerca_posto(g, n)])
		print("RISULTATO ", c.name, " ", t.origin, " ", righe, " ms ", Time.get_ticks_msec() - t0)
		if not a.has("tutto"):
			continue
		var spazio := g.get_world_3d().direct_space_state
		for i in 24:
			var ang := i * TAU / 24.0
			var dir := Vector3(sin(ang), 0, cos(ang))
			var o := g.global_position + Vector3.UP * 0.8
			var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 6.0, Layers.WORLD, [g.get_rid()]))
			LuneSulMuro.ultimo_ingombro = ""
			if h:
				var n: Vector3 = h.normal
				var lato := Vector3.UP.cross(n).normalized()
				print("RISULTATO    %d° %.2f m n=%s %s libero=%s visto=%s" % [i * 15, o.distance_to(h.position), n.snapped(Vector3.ONE * 0.01), h.collider.name,
						str(LuneSulMuro._libero(spazio, h.position, n, lato, g, LuneSulMuro.foglio(1, 1))) + " " + LuneSulMuro.ultimo_ingombro, LuneSulMuro.si_vede(spazio, g, h.position + n * 0.02, lato, 0.33)])
	get_tree().quit()
