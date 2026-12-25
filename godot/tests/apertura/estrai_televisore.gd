extends Node
## Tira fuori il televisore della sala pompe (sala_pompe.gltf) in assets/apertura/televisore.res, coi suoi materiali (stesse
## texture, niente copie), e lo schermo sul vetro. Con «misura» stampa anche dove sono i muri del corridoio per il cavo.
## Uso: run.gd -- res://tests/apertura/estrai_televisore.gd [misura]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := (load("res://assets/ambienti_tecnici/sala_pompe.gltf") as PackedScene).instantiate() as Node3D
	add_child(n)
	var tv := n.find_child("MONITOR_CRT", true, false) as MeshInstance3D
	print("TV ", tv.transform, " scala ", tv.scale, " aabb ", tv.mesh.get_aabb(), " mat ", tv.mesh.surface_get_material(0), " sup ", tv.mesh.get_surface_count())
	var m := tv.mesh.duplicate() as ArrayMesh
	print("SALVA ", ResourceSaver.save(m, "res://assets/apertura/televisore.res", ResourceSaver.FLAG_COMPRESS))
	var sch := n.find_child("SCHERMO_CRT", true, false) as MeshInstance3D
	var vetro := load("res://assets/tecnici/schermo_crt_sul_vetro.res") as Mesh
	print("SCHERMO nel televisore ", tv.global_transform.affine_inverse() * sch.global_transform, " ", vetro.get_aabb())
	if OS.get_cmdline_user_args().has("misura"):
		var i := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
		add_child(i)
		for k in 20:
			await get_tree().physics_frame
		var sp := i.get_world_3d().direct_space_state
		for x in [6.3, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 15.5, 16.0, 17.0]:
			var riga := "x %.1f:" % x
			for v in [Vector3(0, 0, -1), Vector3(0, 0, 1)]:
				for y in [0.06, 0.4]:
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, -1.3), Vector3(x, y, -1.3) + v * 4.0, Layers.WORLD)
					var h := sp.intersect_ray(q)
					riga += "  %s %.2f %s" % ["sud" if v.z < 0 else "nord", h.position.z if h else NAN, h.collider.name if h else ""]
			print(riga)
	get_tree().quit()
