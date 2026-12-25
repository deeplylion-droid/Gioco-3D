extends "res://tests/griglia/buchi_giunture.gd"
## Un disegno a raggi senza schermo (sulle mesh che si vedono nella partita vera, senza luci): rosso = il vuoto. Per i posti dove il
## renderer non sta in memoria. E la pianta di dove si può camminare: # pavimento, buco = niente sotto i piedi.
## Uso: OCCHI="x,y,z,gradi,beccheggio;..." PIANTA="x0,x1,z0,z1,y" CARTELLA=/dove ... -- res://tests/griglia/occhio_senza_schermo.gd <salvataggio> <file.json {}>

const L := 192
const A := 108


func _tratto(_nome: String, _v: Array) -> void:
	var fuori := OS.get_environment("CARTELLA")
	var i := 0
	for o: String in OS.get_environment("OCCHI").split(";", false):
		var n := o.split_floats(",")
		p.teleport(Vector3(n[0], n[1] + 0.05, n[2]), deg_to_rad(n[3]), deg_to_rad(n[4]))
		for f in 90:
			await get_tree().physics_frame
		_disegna(Basis.from_euler(Vector3(deg_to_rad(n[4]), deg_to_rad(n[3]), 0)), "%s/occhio_%d.png" % [fuori, i])
		i += 1
	var pi := OS.get_environment("PIANTA").split_floats(",", false)
	if pi.size() == 5:
		var sp := p.get_world_3d().direct_space_state
		var z := pi[2]
		while z <= pi[3]:
			var riga := ""
			var x := pi[0]
			while x <= pi[1]:
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, pi[4] + 1.0, z), Vector3(x, pi[4] - 30.0, z), Layers.WORLD)
				q.exclude = [p.get_rid()]
				q.hit_from_inside = true
				var c := sp.intersect_ray(q)
				if c.is_empty():
					riga += " "
				elif c["normal"] == Vector3.ZERO:
					riga += "M"
				else:
					var g: float = pi[4] - (c["position"] as Vector3).y
					riga += "#" if absf(g) < 0.3 else ("+" if g < 0 else str(mini(int(g), 9)))
				x += 0.2
			print("PIANTA z %6.2f |%s|" % [z, riga])
			z += 0.2


func _disegna(b: Basis, dove: String) -> void:
	var occhio := p.camera.global_position
	var cose := []
	for g: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null or p.is_ancestor_of(g) or not g.is_visible_in_tree() or g.visibility_range_begin > 0.5:
			continue
		var box := g.global_transform * g.get_aabb()
		if not box.grow(60.0).has_point(occhio):
			continue
		if not _mesh.has(g.mesh):
			_mesh[g.mesh] = g.mesh.generate_triangle_mesh()
		if _mesh[g.mesh]:
			cose.append([g, _mesh[g.mesh], box, g.global_transform.affine_inverse(), g.global_transform, hash(String(g.name))])
	var im := Image.create(L, A, false, Image.FORMAT_RGB8)
	var t2 := tan(deg_to_rad(37.5))
	var chi := {}
	for py in range(A):
		for px in range(L):
			var d := (b * Vector3((2.0 * (px + 0.5) / L - 1.0) * t2 * L / A, (1.0 - 2.0 * (py + 0.5) / A) * t2, -1.0)).normalized()
			var pr := INF
			var col := Color(1, 0, 0)
			var nome := ""
			for m in cose:
				var bx: AABB = m[2]
				if not bx.has_point(occhio) and bx.intersects_ray(occhio, d) == null:
					continue
				var inv: Transform3D = m[3]
				var t: Dictionary = (m[1] as TriangleMesh).intersect_ray(inv * occhio, (inv.basis * d).normalized())
				if t.is_empty():
					continue
				var di := occhio.distance_to((m[4] as Transform3D) * (t["position"] as Vector3))
				if di < pr:
					pr = di
					var nn := ((m[4] as Transform3D).basis * (t["normal"] as Vector3)).normalized()
					var h: int = m[5]
					col = Color.from_hsv((h % 97) / 97.0, 0.25, 1.0) * (0.25 + 0.45 * absf(nn.dot(d)) + 0.2 * absf(nn.y))
					nome = String(level.get_path_to(m[0]))
			im.set_pixel(px, py, col)
			if pr < INF:
				chi[nome] = chi.get(nome, 0) + 1
	im.resize(L * 5, A * 5, Image.INTERPOLATE_NEAREST)
	im.save_png(dove)
	var k := chi.keys()
	k.sort_custom(func(u, v): return chi[u] > chi[v])
	print("OCCHIO %s da %s: %s" % [dove.get_file(), occhio.snapped(Vector3.ONE * 0.01), k.slice(0, 14)])
