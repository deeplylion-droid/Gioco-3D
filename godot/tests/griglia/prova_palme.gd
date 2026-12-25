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
