extends Node
## Dal molo dell'imbarco del fiume: dove c'è un posto a terra lontano, libero e in vista, per la sedia da bagnino. Stampa i candidati (coordinate del fiume).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 900:
		await get_tree().physics_frame
		if get_tree().root.find_children("*", "BagninoInFila", true, false).size():
			break
	var casa: Node3D = get_tree().current_scene.get_node(^"Fiume")
	var m := casa.get_node(^"Marker/Imbarco") as Node3D
	var occhi := m.position + Vector3.UP * 1.6
	var seduto := Vector3(m.position.x + 1.5, 0.75, m.position.z + 1.5)
	print("imbarco ", m.position)
	var sp := casa.get_world_3d().direct_space_state
	var g := casa.global_transform
	for x in range(-40, 41, 1):
		for z in range(-28, 41, 1):
			var p := Vector3(x, 0, z)
			var d := Vector2(p.x - occhi.x, p.z - occhi.z).length()
			if d < 9.0:
				continue
			var giu := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g * (p + Vector3.UP * 0.6), g * (p + Vector3.DOWN * 0.3)))
			if giu.is_empty() or absf((g.affine_inverse() * giu.position).y) > 0.05:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(1.1, 1.9, 1.2)
			q.shape = b
			q.transform = g * Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.05)
			if not sp.intersect_shape(q, 1).is_empty():
				continue
			var viste := 0
			for h: float in [0.6, 1.2, 1.8]:
				for o: Vector3 in [occhi, seduto]:
					var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g * o, g * (p + Vector3.UP * h)))
					viste += 1 if r.is_empty() else 0
			if viste >= 2:
				print("C %3d %3d  dist %.0f  viste %d" % [x, z, d, viste])
	get_tree().quit()
