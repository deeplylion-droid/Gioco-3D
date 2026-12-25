extends Node
## Le targhette degli armadietti stanno sulla faccia dello sportello: appoggiate (entro 2 mm), con niente dello sportello che le copre o le buca.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_targhette.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SemiRacconto.unisce = false     # (nel gioco quelle degli sportelli chiusi sono una mesh sola, negli stessi posti)
	var interni := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate()
	add_child(interni)
	for i in 5:
		await get_tree().process_frame
	var quante := 0
	var male := 0
	for t: MeshInstance3D in interni.find_children("Targhetta*", "MeshInstance3D", true, false):
		var porta := t.get_parent() as MeshInstance3D
		if porta == null:
			continue
		quante += 1
		var tri := porta.mesh.generate_triangle_mesh()
		var inv := porta.global_transform.affine_inverse()
		var tocca := INF
		var buca := -INF
		for i in 9:
			for j in 9:
				var q := t.global_transform * Vector3((i - 4) * 0.0095, (j - 4) * 0.0095, 0.0)
				var fuori := t.global_basis.z.normalized()
				var h := tri.intersect_ray(inv * (q + fuori * 0.20), (inv.basis * -fuori).normalized())
				if h.is_empty():
					continue
				var d := (porta.global_transform * (h["position"] as Vector3) - q).dot(fuori)      # (> 0: la lamiera sta davanti)
				buca = maxf(buca, d)
				tocca = minf(tocca, absf(d))
		if tocca > 0.002 or buca > 0.0002:
			male += 1
			print("  NO    %s su %s: a %.1f mm dalla lamiera, che sporge di %.1f mm" % [t.name, porta.name, tocca * 1000.0, buca * 1000.0])
	print("targhette: %d" % quante)
	print("test_targhette: ", "OK" if male == 0 and quante > 20 else "%d NO" % maxi(male, 1))
	get_tree().quit(0 if male == 0 and quante > 20 else 1)
