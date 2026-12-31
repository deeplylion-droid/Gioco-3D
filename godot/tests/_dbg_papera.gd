extends Node
## (prova usa e getta: dove sono le paperelle della torre e com'è il bordo del pianerottolo d'ingresso)
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	GameState.save_to_disk = false
	var t := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as Node3D
	t.set(&"inseguimento_scena", null)
	add_child(t)
	var da := Time.get_ticks_msec()
	while not t.get(&"costruita") and Time.get_ticks_msec() - da < 200000:
		await get_tree().process_frame
	for i in 240:
		await get_tree().process_frame
	print("torre dopo ", Time.get_ticks_msec() - da, " ms, nodi ", t.get_child_count())
	for n in t.find_children("*paperella*", "Node3D", true, false):
		var g := (n as Node3D).global_transform
		print("PAPERA ", t.get_path_to(n), " pos ", g.origin.snappedf(0.01), " scala ", g.basis.get_scale().snappedf(0.01), " tipo ", n.get_class())
	await get_tree().physics_frame
	var sp := t.get_world_3d().direct_space_state
	for z in [-20.5, -19.7, -18.9, -18.1, -17.3, -16.5]:
		var r := "z %.1f: " % z
		for k in 30:
			var x := 20.5 + k * 0.25
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 1.5, z), Vector3(x, -3.0, z))
			var h := sp.intersect_ray(q)
			r += "%.2f=%s " % [x, ("%.2f" % h["position"].y) if h else "--"]
		print(r)
	for y in [0.15, 0.5, 0.95, 1.3]:
		for z in [-19.7, -18.9, -18.1]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(21.5, y, z), Vector3(30.0, y, z))
			var h := sp.intersect_ray(q)
			print("verso il pozzo a y %.2f z %.1f: %s" % [y, z, (str(h["position"].snappedf(0.01)) + " " + str(h["collider"].name)) if h else "libero"])
	get_tree().quit()
