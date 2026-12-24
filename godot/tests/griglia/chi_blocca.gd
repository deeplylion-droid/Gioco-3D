extends Node
## Chi ferma il giocatore? Carica la sala con la Risalita, mette il corpo vero del giocatore in un punto e lo spinge verso un
## altro: stampa i nodi che tocca, e i corpi entro 1 m. Senza schermo.
## Uso: ... --script res://tests/run.gd -- res://tests/griglia/chi_blocca.gd "x,y,z>x,y,z" ["x,y,z>x,y,z" ...]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"risalita_subito", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 400:
		await get_tree().physics_frame
	var ris := get_tree().current_scene.get_node(^"Risalita")
	if ris.get(&"fiume") == null:
		ris.call(&"carica_subito")
	for i in 400:
		await get_tree().physics_frame
	var p := GameState.player
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args().slice(1):
		var m := a.split(">")
		var da := _v(m[0])
		var a_ := _v(m[1])
		p.teleport(da + Vector3.UP * 0.05, 0.0, 0.0)
		await get_tree().physics_frame
		var verso := (a_ - da).normalized()
		var visti := {}
		for i in 30:
			var c := p.move_and_collide(verso * 0.05)
			if c:
				for k in c.get_collision_count():
					if absf(c.get_normal(k).y) < 0.7:
						var sh := c.get_collider_shape(k) as CollisionShape3D
						visti["%s forma %s %s in %s | contatto %s normale %s" % [(c.get_collider(k) as Node).get_path(), sh.name if sh else "?", _misura(sh), sh.global_position.snapped(Vector3.ONE * 0.01) if sh else Vector3.INF, c.get_position(k).snapped(Vector3.ONE * 0.01), c.get_normal(k).snapped(Vector3.ONE * 0.1)]] = true
				break
		print("BLOCCA %s: arrivato in %s" % [a, p.global_position.snapped(Vector3.ONE * 0.01)])
		for k in visti:
			print("   ", k)
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.9
		q.shape = s
		q.transform.origin = da + verso * 0.4 + Vector3.UP
		q.exclude = [p.get_rid()]
		for h in p.get_world_3d().direct_space_state.intersect_shape(q, 12):
			print("   vicino: ", (h["collider"] as Node).get_path())
	get_tree().quit()


func _v(t: String) -> Vector3:
	var c := t.split_floats(",")
	return Vector3(c[0], c[1], c[2])


func _misura(sh: CollisionShape3D) -> String:
	if sh == null or sh.shape == null:
		return "?"
	if sh.shape is BoxShape3D:
		return "scatola %s" % (sh.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.01)
	if sh.shape is CylinderShape3D:
		return "cilindro r %.2f h %.2f" % [(sh.shape as CylinderShape3D).radius, (sh.shape as CylinderShape3D).height]
	return sh.shape.get_class()
