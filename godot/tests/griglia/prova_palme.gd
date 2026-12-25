extends "res://tests/griglia/scatti_griglia.gd"
## Le palme della sala attraversano qualcosa? Ogni spigolo dei loro triangoli contro i triangoli di tutte le mesh vicine (la sala, gli
## scivoli in cielo, le mascotte, le lucine, gli innesti), anche delle MultiMesh. Senza schermo:
##   godot --headless ... -- res://tests/griglia/prova_palme.gd

func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	ps = PARTI_SALA.new()
	radice = await ps.carica(get_tree(), ["Sala", "LuciSala", "Vasca", "Piscina", "Vasche", "CieloSala", "Mascotte", "Atmosfera", "Scarabocchi", "Polaroid"])
	radice.visible = true
	(load("res://scripts/zone/innesti.gd") as GDScript).call(&"monta", radice, &"sala")
	await _fisica(60)
	var altri := []        # [TriangleMesh, Transform3D, AABB nel mondo, nome]
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		if String(n.name).begins_with("palma_") or not (n as Node3D).is_visible_in_tree() or ps.giocatore.is_ancestor_of(n):
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			_metti(altri, (n as MeshInstance3D).mesh, (n as Node3D).global_transform, String(radice.get_path_to(n)))
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var tr: Array = n.get_meta(&"trasformazioni", [])
			for t: Transform3D in tr:
				_metti(altri, (n as MultiMeshInstance3D).multimesh.mesh, (n as Node3D).global_transform * t, String(radice.get_path_to(n)))
			if tr.is_empty():
				print("  (senza trasformazioni leggibili: %s)" % radice.get_path_to(n))
	print("mesh da guardare: ", altri.size())
	# LIBERO=palma_3: quanto spazio c'è attorno al vaso, e il posto più vicino con almeno 6 cm liberi (raggio 0,70 dal pavimento all'orlo)
	var chi := OS.get_environment("LIBERO")
	if chi != "":
		_libero(radice.find_child(chi, true, false) as Node3D, altri)
		get_tree().quit()
		return
	# SPOSTA=palma_0,-7.0,-17.2: provare un posto nuovo senza toccare il gioco
	var sp := OS.get_environment("SPOSTA").split(",", false)
	for p in radice.find_children("palma_*", "MeshInstance3D", true, false):
		var mi := p as MeshInstance3D
		if sp.size() == 3 and mi.name == sp[0]:
			mi.global_position = Vector3(float(sp[1]), 0.0, float(sp[2]))
		var vaso := 0.0
		for q in mi.mesh.get_faces():
			if q.y < 0.7:
				vaso = maxf(vaso, Vector2(q.x, q.z).length() * mi.global_basis.get_scale().x)
		print("vaso di %s: raggio %.2f m" % [mi.name, vaso])
		var g := mi.global_transform
		var box := g * mi.get_aabb()
		var f := mi.mesh.get_faces()
		var tocca := {}
		for a in altri:
			if not box.intersects(a[2]):
				continue
			var inv: Transform3D = (a[1] as Transform3D).affine_inverse() * g
			var tm := a[0] as TriangleMesh
			for i in range(0, f.size(), 3):
				for k in 3:
					var r := tm.intersect_segment(inv * f[i + k], inv * f[i + (k + 1) % 3])
					if not r.is_empty():
						var q: Vector3 = (a[1] as Transform3D) * (r["position"] as Vector3)
						if not tocca.has(a[3]):
							tocca[a[3]] = [0, q.y, q.y, q]
						tocca[a[3]][0] += 1
						tocca[a[3]][1] = minf(tocca[a[3]][1], q.y)
						tocca[a[3]][2] = maxf(tocca[a[3]][2], q.y)
		print("PALMA %s in %s, alta %.2f, larga %.2f x %.2f, base a %.3f" % [mi.name, g.origin, box.size.y, box.size.x, box.size.z, box.position.y])
		for k in tocca:
			print("   attraversa %s: %d spigoli, da %.2f a %.2f m, per esempio in %s" % [k, tocca[k][0], tocca[k][1], tocca[k][2], tocca[k][3]])
	print("RISULTATO: finito")
	get_tree().quit()


func _metti(altri: Array, mesh: Mesh, t: Transform3D, nome: String) -> void:
	var box := t * mesh.get_aabb()
	var vicina := false
	for p: Array in CieloSala.PALME + [[OrdineSala.PALMA_DRITTA.x, OrdineSala.PALMA_DRITTA.z, 0.0]]:
		vicina = vicina or box.intersects(AABB(Vector3(float(p[0]) - 3.0, -0.5, float(p[1]) - 3.0), Vector3(6, 7, 6)))
	if vicina:
		var tm := mesh.generate_triangle_mesh()
		if tm:
			altri.append([tm, t, box, nome])


func _libero(palma: Node3D, altri: Array) -> void:
	var c := palma.global_position
	var punti := []         # [x, z, nome, y]
	for a in altri:
		var box: AABB = a[2]
		if box.size.y < 0.02 or not box.intersects(AABB(Vector3(c.x - 2.0, 0.02, c.z - 2.0), Vector3(4.0, 0.75, 4.0))):
			continue
		var f: PackedVector3Array = (a[0] as TriangleMesh).get_faces()
		for i in range(0, f.size(), 3):
			var p0: Vector3 = (a[1] as Transform3D) * f[i]
			var p1: Vector3 = (a[1] as Transform3D) * f[i + 1]
			var p2: Vector3 = (a[1] as Transform3D) * f[i + 2]
			var n := clampi(ceili(maxf(p0.distance_to(p1), maxf(p1.distance_to(p2), p2.distance_to(p0))) / 0.02), 1, 80)
			if not AABB(p0, Vector3.ZERO).expand(p1).expand(p2).grow(0.01).intersects(AABB(Vector3(c.x - 1.6, 0.02, c.z - 1.6), Vector3(3.2, 0.75, 3.2))):
				continue
			for u in n + 1:
				for w in n + 1 - u:
					var q := p0 + (p1 - p0) * (float(u) / n) + (p2 - p0) * (float(w) / n)
					if q.y > 0.03 and q.y < 0.75:
						punti.append([q.x, q.z, a[3], q.y])
	var vicini := {}
	for q in punti:
		var d := Vector2(q[0] - c.x, q[1] - c.z).length() - 0.70
		if not vicini.has(q[2]) or d < vicini[q[2]][0]:
			vicini[q[2]] = [d, Vector3(q[0], q[3], q[1])]
	print("ATTORNO a %s in %s (raggio 0,70):" % [palma.name, c])
	for k in vicini:
		if vicini[k][0] < 0.6:
			print("   %.3f m  %s  nel punto %s" % [vicini[k][0], k, vicini[k][1]])
	var meglio := []
	for ix in range(-12, 13):
		for iz in range(-12, 13):
			var s := Vector2(ix, iz) * 0.05
			var m := INF
			for q in punti:
				m = minf(m, Vector2(q[0] - c.x - s.x, q[1] - c.z - s.y).length())
			if m - 0.70 >= 0.06:
				meglio.append([s.length(), c.x + s.x, c.z + s.y, m - 0.70])
	meglio.sort_custom(func(i, j): return i[0] < j[0])
	for q in meglio.slice(0, 6):
		print("   POSTO x %.2f z %.2f: spostata di %.2f m, liberi %.3f m" % [q[1], q[2], q[0], q[3]])
	print("RISULTATO: finito")
