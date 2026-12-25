extends SceneTree
## Le collisioni leggere della sala (assets/forme_sala/<nome>.res): la stessa forma della mesh, semplificata dal motore con un errore
## sotto ERRORE metri (le statue: GRIGLIA_STATUE). Quelle intere (246 mila triangoli per la struttura dei bimbi) fermavano il gioco entrando nella sala.
## Le legge FormeTenute.leggera. Da rifare se cambia uno dei modelli (se i triangoli non tornano, FormeTenute usa la mesh intera).
## Uso: godot --headless --path godot --script res://tools/genera_forme_sala.gd

const ERRORE := 0.021
## Le statue si toccano e basta: i punti si raccolgono su una griglia larga così (m).
const GRIGLIA_STATUE := 0.03
const CARTELLA := "res://assets/forme_sala/"
const DOPPIE := ["sala_struttura_gioco"]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARTELLA))
	var sala := (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
	for n: String in AnticipoSala.FORME:
		var mi := sala.find_child(n, true, false) as MeshInstance3D
		_fai(n, mi.mesh, mi.transform.basis.get_scale().x)
	for f: String in AnticipoSala.STATUE:
		var st := (load(f) as PackedScene).instantiate()
		for mi: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh:
				_fai(String(mi.name), mi.mesh, mi.transform.basis.get_scale().x)
	quit()


func _fai(nome: String, mesh: Mesh, scala: float) -> void:
	var facce := PackedVector3Array()
	var prima := 0
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.create_from(mesh, s)
		# (solo le posizioni: i vertici divisi dalle UV e dalle normali si riuniscono, se no non si semplifica niente)
		var a := st.commit_to_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		prima += ii.size() / 3
		if nome.begins_with("statua"):
			for i in range(0, ii.size(), 3):
				var t := [v[ii[i]].snappedf(GRIGLIA_STATUE / scala), v[ii[i + 1]].snappedf(GRIGLIA_STATUE / scala), v[ii[i + 2]].snappedf(GRIGLIA_STATUE / scala)]
				if t[0] != t[1] and t[1] != t[2] and t[0] != t[2]:
					facce.append_array(PackedVector3Array(t))
			continue
		var unici := {}
		var vv := PackedVector3Array()
		var jj := PackedInt32Array()
		for i in ii:
			var k := v[i].snappedf(0.0002)
			if not unici.has(k):
				unici[k] = vv.size()
				vv.append(v[i])
			jj.append(unici[k])
		var b := SurfaceTool.new()
		b.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in vv:
			b.add_vertex(p)
		for j in jj:
			b.add_index(j)
		b.generate_normals()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b.commit_to_arrays())
		im.generate_lods(60.0, 180.0, [])
		var scelti := jj
		for l in im.get_surface_lod_count(0):
			if im.get_surface_lod_size(0, l) * scala <= ERRORE:
				scelti = im.get_surface_lod_indices(0, l)
		vv = (im.get_surface_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		for j in scelti:
			facce.append(vv[j])
	var f := FormeTenute.fai(facce, nome in DOPPIE)
	f.set_meta(&"triangoli_mesh", prima)
	print("FORMA %-22s %7d -> %6d triangoli  errore %d" % [nome, prima, facce.size() / 3, ResourceSaver.save(f, CARTELLA + nome + ".res", ResourceSaver.FLAG_COMPRESS)])
