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
			var tutte: PackedVector3Array = (m as MeshInstance3D).mesh.create_trimesh_shape().get_faces()
			facce += tutte.size() / 3
			# a quadri: ogni forma si aggiunge al mondo in un fotogramma, e una da 26 mila triangoli ne costava 80 ms
			for pezzo: PackedVector3Array in _spezza(tutte):
				var f := CollisionShape3D.new()
				f.name = "%s_%d" % [m.name, b.get_child_count()]
				var c := ConcavePolygonShape3D.new()
				c.set_faces(pezzo)
				f.shape = c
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


## A metà lungo il lato più lungo, finché ogni pezzo sta sotto [constant TANTI] triangoli.
const TANTI := 5000


func _spezza(f: PackedVector3Array) -> Array:
	var n := f.size() / 3
	if n <= TANTI:
		return [f]
	var bb := AABB(f[0], Vector3.ZERO)
	for i in n:
		bb = bb.expand(f[i * 3])
	var asse := bb.get_longest_axis_index()
	var v := PackedFloat32Array()
	for i in n:
		v.append(f[i * 3][asse])
	var o := v.duplicate()
	o.sort()
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in n:
		if v[i] < o[n / 2]:
			a.append_array(f.slice(i * 3, i * 3 + 3))
		else:
			b.append_array(f.slice(i * 3, i * 3 + 3))
	return [f] if a.is_empty() else _spezza(a) + _spezza(b)
