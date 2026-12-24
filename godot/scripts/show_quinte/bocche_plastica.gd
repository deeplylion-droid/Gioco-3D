class_name BocchePlastica
## Le bocche di plastica che le facevano indossare per lo spettacolo: lei non ne ha una. «sorriso», «o», «bacio»,
## «linguaccia». Guardano +Z; larghe 46 cm; dietro hanno la ventosa.

static func _plastica(nome: String, c: Color, ruvido := 0.18) -> StandardMaterial3D:
	var m := PezziShow.colore(nome, c, ruvido)
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.12
	return m


## Una striscia piena fra due curve, spessa [param dietro] m, bombata.
static func _fascia(st: SurfaceTool, sopra: Callable, sotto: Callable, z: float, bomba: float, n := 28, m := 6) -> void:
	for i in n:
		for j in m:
			var q: Array[Vector3] = []
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + d.x) / n
				var v := float(j + d.y) / m
				var a: Vector2 = sopra.call(u)
				var b: Vector2 = sotto.call(u)
				var p := a.lerp(b, v)
				q.append(Vector3(p.x, p.y, z + bomba * sqrt(maxf(0.0, 1.0 - pow(v * 2.0 - 1.0, 2.0)))))
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])


static func _mesh(n: Node3D, nome: String, m: Material, fasce: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for f in fasce:
		_fascia(st, f[0], f[1], f[2], f[3])
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = m
	n.add_child(mi)


static func fai(tipo: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Bocca_" + tipo
	var rossa := _plastica("bocca_rossa", Color(0.66, 0.03, 0.10))
	var bianca := _plastica("denti_plastica", Color(0.86, 0.80, 0.68), 0.25)
	var scura := PezziShow.colore("gola_plastica", Color(0.10, 0.005, 0.015), 0.5)
	for m: StandardMaterial3D in [rossa, bianca, scura]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arco := func(u: float, su: float, giu: float, l: float) -> Vector2:
		var x := (u - 0.5) * 2.0
		return Vector2(x * l, su * (1.0 - x * x) - giu * (1.0 - x * x) + 0.075 * x * x)
	match tipo:
		"sorriso":
			var a := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.015, 0.21)
			var b := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.145, 0.21)
			var a1 := func(u: float) -> Vector2: return arco.call(u, 0.030, 0.0, 0.24) + Vector2(0, 0.010)
			var b1 := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.190, 0.235) - Vector2(0, 0.006)
			var m1 := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.085, 0.205)
			_mesh(n, "Gola", scura, [[a, b, -0.004, 0.0]])
			_mesh(n, "Denti", bianca, [[a, m1, 0.002, 0.016]])
			_mesh(n, "Labbra", rossa, [[a1, a, -0.006, 0.030], [b, b1, -0.006, 0.034]])
			# le righe fra i denti
			for i in 9:
				var u := (i + 1.0) / 10.0
				var p0: Vector2 = a.call(u)
				var p1: Vector2 = m1.call(u)
				var r := MeshInstance3D.new()
				var bx := BoxMesh.new()
				bx.size = Vector3(0.0022, absf(p0.y - p1.y) * 0.96, 0.004)
				r.mesh = bx
				r.material_override = scura
				r.position = Vector3(p0.x, (p0.y + p1.y) * 0.5, 0.0165)
				n.add_child(r)
		"o", "bacio":
			var ro := 0.10 if tipo == "o" else 0.055
			var t := TorusMesh.new()
			t.inner_radius = ro * 0.55
			t.outer_radius = ro * 1.25
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.material_override = rossa
			mi.rotation.x = PI * 0.5
			mi.scale = Vector3(1.0, 1.0, 1.15) if tipo == "o" else Vector3(1.5, 1.4, 1.0)
			n.add_child(mi)
			var g := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = ro * 0.75
			c.bottom_radius = ro * 0.75
			c.height = 0.01
			g.mesh = c
			g.material_override = scura
			g.rotation.x = PI * 0.5
			n.add_child(g)
		"linguaccia":
			var a := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.0, 0.17)
			var b := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.07, 0.17)
			var a1 := func(u: float) -> Vector2: return arco.call(u, 0.03, 0.0, 0.20)
			var b1 := func(u: float) -> Vector2: return arco.call(u, 0.0, 0.11, 0.195)
			_mesh(n, "Gola", scura, [[a, b, -0.004, 0.0]])
			_mesh(n, "Labbra", rossa, [[a1, a, -0.006, 0.028], [b, b1, -0.006, 0.03]])
			var l := MeshInstance3D.new()
			var s := CapsuleMesh.new()
			s.radius = 0.062
			s.height = 0.24
			l.mesh = s
			l.material_override = _plastica("lingua_plastica", Color(0.80, 0.28, 0.36))
			l.position = Vector3(0.02, -0.11, 0.035)
			l.scale = Vector3(1, 1, 0.45)
			l.rotation.z = 0.12
			n.add_child(l)
	# la ventosa
	var v := MeshInstance3D.new()
	var cv := CylinderMesh.new()
	cv.top_radius = 0.022
	cv.bottom_radius = 0.048
	cv.height = 0.035
	v.mesh = cv
	v.material_override = PezziShow.colore("gomma_ventosa", Color(0.20, 0.14, 0.12), 0.6)
	v.rotation.x = -PI * 0.5
	v.position.z = -0.026
	n.add_child(v)
	return n
