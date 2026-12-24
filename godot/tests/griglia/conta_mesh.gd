extends Node
## Le mesh più pesanti di una scena, coi materiali: triangoli, vertici, shader di ogni superficie. Senza schermo.
## Uso: ... -- res://tests/griglia/conta_mesh.gd <file.glb o .tscn> [...]

func _ready() -> void:
	for via in OS.get_cmdline_user_args().slice(1):
		var s := (load(via) as PackedScene).instantiate()
		var r := []
		var tot := 0
		for n in s.find_children("*", "MeshInstance3D", true, false):
			var m := (n as MeshInstance3D).mesh
			if m == null:
				continue
			for i in m.get_surface_count():
				var a := m.surface_get_arrays(i)
				var idx: Variant = a[Mesh.ARRAY_INDEX]
				var tri: int = (idx.size() if idx else a[Mesh.ARRAY_VERTEX].size()) / 3
				tot += tri
				var mat := (n as MeshInstance3D).get_active_material(i)
				r.append([tri, a[Mesh.ARRAY_VERTEX].size(), n.name, (mat as ShaderMaterial).shader.resource_path.get_file() if mat is ShaderMaterial and (mat as ShaderMaterial).shader else (mat.get_class() if mat else "-"),
						(mat as ShaderMaterial).next_pass != null if mat is ShaderMaterial else false])
		r.sort_custom(func(x, y): return x[0] > y[0])
		print("CONTA %s: %d triangoli, %d superfici" % [via.get_file(), tot, r.size()])
		for q in r.slice(0, 12):
			print("   ", q)
		s.free()
	get_tree().quit()
