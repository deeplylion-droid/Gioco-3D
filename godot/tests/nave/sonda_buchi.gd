extends "res://tests/nave/parti_sala.gd"
## Dove arriva la pioggia dei buchi della cupola (e come sono fatti gli oblò della sala).
const BUCHI := [Vector3(6.89, 15.65, -10.66), Vector3(1.04, 14.53, -15.60), Vector3(-3.24, 17.26, -8.95), Vector3(-3.95, 17.26, -8.24),
	Vector3(-12.20, 13.22, -3.80), Vector3(-6.76, 14.53, 3.24), Vector3(1.04, 14.53, 5.60), Vector3(1.96, 17.73, -2.61)]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	monta(false)
	for i in 10:
		await get_tree().physics_frame
	var spazio := radice.get_world_3d().direct_space_state
	for b in BUCHI:
		for dx in [-0.9, 0.0, 0.9]:
			var da: Vector3 = b + Vector3(0, -0.6, 0)
			var q := PhysicsRayQueryParameters3D.create(da, b + Vector3(dx, -b.y - 4.0, 0))
			q.collision_mask = 1
			var r := spazio.intersect_ray(q)
			print("BUCO ", b, " dx ", dx, " -> ", (r.position.snappedf(0.01) if r else null), " ", (r.collider.get_path().get_concatenated_names().right(60) if r else ""))
	for n in radice.find_children("*obloi*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D)
		print("OBLO ", m.get_path(), " ", m.global_transform.origin, " ombra ", m.cast_shadow, " aabb ", m.get_aabb())
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s)
			print("  sup ", s, " ", mat.resource_name if mat else "", " ", mat)
			if mat and mat.resource_name.contains("vetro"):
				var arr := m.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var centri := {}
				for p in v:
					var w := m.global_transform * p
					var k := "%s %.0f" % ["O" if w.x < 0 else "E", w.z / 1.0]
					centri[k] = [w.x, w.y, w.z]
				print("  vertici ", v.size(), " ", centri)
	for w in radice.find_children("*", "WaterBody", true, false):
		print("ACQUA ", w.name, " liv ", w.level, " max ", w.max_level, " fondo ", w.bottom, " mis ", w.size, " c ", w.global_position)
	get_tree().quit()
