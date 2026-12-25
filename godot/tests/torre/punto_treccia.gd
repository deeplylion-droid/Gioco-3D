extends Node
## Dove può pendere una treccia di 4 m nella torre: colonne libere (raggio 0,35, da y 8 a 12,6), non sopra il pozzo né le vasche,
## lontane dalla discesa, e viste da più di 12 m dalle pedane. Uso: ... -- res://tests/torre/punto_treccia.gd

func _ready() -> void:
	var t: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	t.oblo_lei = false
	t.set(&"inseguimento_scena", null)
	add_child(t)
	for i in 4:
		await get_tree().physics_frame
	var sp := t.get_world_3d().direct_space_state
	var f := CapsuleShape3D.new()
	f.radius = 0.35
	f.height = 5.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = Layers.WORLD
	var occhi: Array = []
	for c in t.dati["checkpoint"]:
		occhi.append([c["nome"], SalaTorre.b(c.get("spawn", c["pos"])) + Vector3.UP * 1.6])
	var trovati: Array = []
	for ix in 19:
		for iz in 21:
			var x := 21.5 + ix
			var z := -5.0 - iz
			q.transform.origin = Vector3(x, 10.2, z)
			if not sp.intersect_shape(q, 1).is_empty():
				continue
			var bagnato := Vector2(x - 31.0, z + 15.0).length() < 2.6
			for v in t.dati["raccolta"]:
				var r: Array = v["rett"]
				bagnato = bagnato or (x > r[0] and x < r[2] and -z > r[1] and -z < r[3])
			if bagnato:
				continue
			var chi := []
			for o in occhi:
				var p := Vector3(x, 8.8, z)
				if (o[1] as Vector3).distance_to(p) > 12.0 and sp.intersect_ray(PhysicsRayQueryParameters3D.create(o[1], p, Layers.WORLD)).is_empty():
					chi.append("%s %.0fm" % [o[0], (o[1] as Vector3).distance_to(p)])
			var su := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 11, z), Vector3(x, 22, z), Layers.WORLD))
			trovati.append([chi.size(), x, z, chi, "soffitto %.1f" % (su.position.y if not su.is_empty() else 99.0)])
	trovati.sort_custom(func(a, b): return a[0] > b[0])
	for r in trovati.slice(0, 12):
		print("TRECCIA ", r)
	get_tree().quit()
