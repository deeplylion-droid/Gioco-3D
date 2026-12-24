extends SceneTree
## Primo passo della memoria: scrive i triangoli e le sorgenti d'acqua di una zona (spazio della zona) per cuoci_memoria.py.
##   godot --headless --path godot --script res://tests/superfici/triangoli_zona.gd -- <zona> <uscita.bin>
## La zona e' descritta in assets_src/superfici/memoria/<zona>.json: scene con la loro posizione, nomi delle sorgenti.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../assets_src/superfici/memoria/%s.json" % a[0])))
	var tri := PackedFloat32Array()
	var acqua := PackedFloat32Array()
	var sorg := []
	for sc in j["scene"]:
		var s: Node3D = (load(sc["file"]) as PackedScene).instantiate()
		root.add_child(s)
		s.position = Vector3(sc["dove"][0], sc["dove"][1], sc["dove"][2])
		for x in s.find_children("*", "Node3D", true, false):
			var nome := String(x.name)
			for k in j["sorgenti"]:
				if nome.match(k) and not nome.ends_with("_vetro") and not nome.ends_with("_luce"):
					var p := (x as Node3D).global_position
					sorg.append({"nome": nome, "p": [p.x, p.y, p.z], "tipo": k})
			var mi := x as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var pozza := false
			for k in j["pozze"]:
				pozza = pozza or nome.match(k)
			var architettura := false
			for k in j["architettura"]:
				architettura = architettura or nome.match(k)
			if not pozza and not architettura:
				continue
			for v in mi.mesh.get_faces():
				var w := mi.global_transform * v
				if pozza:
					acqua.append_array([w.x, w.y, w.z])
				else:
					tri.append_array([w.x, w.y, w.z])
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_32(tri.size() / 9)
	f.store_32(acqua.size() / 9)
	f.store_buffer(tri.to_byte_array())
	f.store_buffer(acqua.to_byte_array())
	f.close()
	f = FileAccess.open(a[1] + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sorg))
	for s2 in root.find_children("*", "MeshInstance3D", true, false):
		if "elenco" in a:
			print("MESH ", s2.get_parent().name, "/", s2.name, " ", (s2.global_transform * s2.get_aabb()).position.snapped(Vector3.ONE * 0.1), " ", s2.get_aabb().size.snapped(Vector3.ONE * 0.1))
	print("triangoli ", tri.size() / 9, " pozze ", acqua.size() / 9, " sorgenti ", sorg.size())
	quit()
