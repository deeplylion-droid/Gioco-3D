extends SceneTree
## Scrive assets/rapide/collisioni_rapide.scn: le forme d'urto della roccia delle rapide, pronte (GuscioRapide._corpo).
## Da rifare ogni volta che si rifà la roccia (lo fa tools/rapide_roccia.sh). --controlla: esce con 1 se non è quella della roccia di adesso.
const DOVE := "res://assets/rapide/collisioni_rapide.scn"


func _initialize() -> void:
	(func() -> void:
		var b := StaticBody3D.new()
		b.name = "Corpo"
		var s := (load("res://assets/rapide/roccia_rapide.glb") as PackedScene).instantiate()
		var facce := 0
		for m in s.find_children("*", "MeshInstance3D", true, false):
			var f := CollisionShape3D.new()
			f.name = m.name
			f.shape = (m as MeshInstance3D).mesh.create_trimesh_shape()
			facce += (f.shape as ConcavePolygonShape3D).get_faces().size() / 3
			b.add_child(f)
			f.owner = b
		if "controlla" in OS.get_cmdline_user_args():
			var v := (load(DOVE) as PackedScene).instantiate()
			var uguali := v.get_child_count() == b.get_child_count()
			for i in v.get_child_count():
				uguali = uguali and (v.get_child(i) as CollisionShape3D).shape.get_faces() == (b.get_child(i) as CollisionShape3D).shape.get_faces()
			print("collisioni rapide: ", "uguali alla roccia" if uguali else "VECCHIE, rifare con tools/rapide_roccia.sh")
			quit(0 if uguali else 1)
			return
		var p := PackedScene.new()
		p.pack(b)
		print("collisioni rapide: ", error_string(ResourceSaver.save(p, DOVE, ResourceSaver.FLAG_COMPRESS)), ", ", b.get_child_count(), " forme, ", facce, " triangoli")
		quit()).call_deferred()
