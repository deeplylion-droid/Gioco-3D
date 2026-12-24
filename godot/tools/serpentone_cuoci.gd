extends SceneTree
## Rifà le mesh dei tubi del Serpentone dalla partitura e controlla che i tubi non si tocchino.
## Uso: flock /home/user/tools/render.lock godot --headless --path godot --script res://tools/serpentone_cuoci.gd

const DIR := "res://assets/ambiente/serpentone/"


func _init() -> void:
	var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "partitura.json"))
	var r := PezziSerpentone.new()
	r.firma = PezziSerpentone.firma_di(part)
	var tri := 0
	for g in part["tubi"]:
		var l := BinarioTubo.linea_da_tratti(g["tratti"], Transform3D.IDENTITY)
		var pz := PezziSerpentone.pezzi_di(g["tratti"], l)
		r.mesh[g["nome"]] = pz
		for q in pz:
			tri += (q[2] as ArrayMesh).surface_get_array_index_len(0) / 3
		var minimo := INF
		var dove := Vector2.ZERO
		for i in l.size():
			for j in range(i + 12, l.size(), 2):
				var d := l[i].distance_to(l[j])
				if d < minimo:
					minimo = d
					dove = Vector2(i, j) * 0.5
		print("%s: %.0f m, dislivello %.1f m, %d pezzi, distanza minima fra due giri %.2f m a %s" % [g["nome"], (l.size() - 1) * 0.5, l[0].y - l[l.size() - 1].y, pz.size(), minimo, dove])
	var err := ResourceSaver.save(r, DIR + "serpentone_tubi.res", ResourceSaver.FLAG_COMPRESS)
	print("triangoli %d, salvato: %s, %.1f MB" % [tri, error_string(err), FileAccess.get_file_as_bytes(DIR + "serpentone_tubi.res").size() / 1048576.0])
	quit()
