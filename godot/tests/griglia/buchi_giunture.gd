extends "res://tests/griglia/giunture.gd"
## I buchi delle giunture senza schermo, nella partita vera (la sala intera): in ogni punto della strada fra una zona e l'altra, raggi in
## tutte le direzioni dagli occhi del giocatore, contro i triangoli delle mesh che si vedono e contro le collisioni. Si segna: raggi che
## non trovano niente (si vede il vuoto), muri invisibili (collisione e nessuna mesh) e l'ambiente di luce che salta fra due punti vicini.
## Uso: PRESET=basso godot --headless ... -- res://tests/griglia/buchi_giunture.gd <salvataggio> <file.json>
##   il file: {"nome": [rif, [x,y,z], rif, [x,y,z], ...]} una spezzata di punti; si cammina ogni 80 cm

const RAGGI := 220
var _mesh := {}


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var tratti: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	var via := "res://tests/strada_080/%s.json" % a[1]
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(via)) if FileAccess.file_exists(via) else MenuProva.istantanea(a[1])
	GameState.prepara_ripresa(d)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 60 * 120:
		await get_tree().process_frame
		level = get_tree().current_scene
		p = GameState.player
		if level and level.scene_file_path.ends_with("sala_principale.tscn") and p and p.is_inside_tree() and not GameState.is_restoring() and i > 60:
			break
	print("pronto in %s, %d s" % [p.global_position, Time.get_ticks_msec() / 1000])
	for nome: String in tratti:
		await _tratto(nome, tratti[nome])
	print("BUCHI: finito")
	OS.kill(OS.get_process_id())


func _tratto(nome: String, v: Array) -> void:
	var punti := []
	for i in range(0, v.size(), 2):
		var q := _dove(v[i], v[i + 1])
		if q == Vector3.INF:
			p.teleport(punti[-1] if punti else p.global_position, 0.0, 0.0)
			for k in 400:
				await get_tree().physics_frame
			q = _dove(v[i], v[i + 1])
		if q == Vector3.INF:
			print("TRATTO %s: NON C'È %s" % [nome, v[i]])
			return
		punti.append(q)
	print("TRATTO %s: %d punti" % [nome, punti.size()])
	var luce_prima := {}
	for i in punti.size():
		var da: Vector3 = punti[i]
		var a: Vector3 = punti[mini(i + 1, punti.size() - 1)]
		var passi := maxi(ceili(da.distance_to(a) / 0.8), 1)
		for k in passi:
			var qui := da.lerp(a, float(k) / passi)
			p.teleport(qui + Vector3.UP * 0.05, atan2(-(a - da).x, -(a - da).z), 0.0)
			for f in (150 if k == 0 and i == 0 else 12):
				await get_tree().physics_frame
			_misura("%s.%d.%d" % [nome, i, k], qui)
			var env := p.camera.environment if p.camera.environment else p.get_world_3d().environment
			var luce := {"esposizione": env.tonemap_exposure, "ambiente": env.ambient_light_energy, "nebbia": env.volumetric_fog_density if env.volumetric_fog_enabled else env.fog_density, "zona": RegiaLuce.zona}
			if luce_prima and (absf(luce.esposizione - luce_prima.esposizione) > 0.25 or luce.zona != luce_prima.zona):
				print("   luce in %s: zona «%s» → «%s», esposizione %.2f → %.2f, ambiente %.2f → %.2f, nebbia %.3f → %.3f" % [qui.snapped(Vector3.ONE * 0.1), luce_prima.zona, luce.zona,
						luce_prima.esposizione, luce.esposizione, luce_prima.ambiente, luce.ambiente, luce_prima.nebbia, luce.nebbia])
			luce_prima = luce


func _misura(nome: String, qui: Vector3) -> void:
	var occhio := p.camera.global_position
	if p.global_position.distance_to(qui) > 1.5:
		print("   %s: il giocatore non sta lì (chiesto %s, sta in %s)" % [nome, qui.snapped(Vector3.ONE * 0.01), p.global_position.snapped(Vector3.ONE * 0.01)])
	var vicine := []
	for g: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null or p.is_ancestor_of(g) or not g.is_visible_in_tree() or g.visibility_range_begin > 0.5:
			continue
		var box := g.global_transform * g.get_aabb()
		if not box.grow(60.0).has_point(occhio):
			continue
		if not _mesh.has(g.mesh):
			_mesh[g.mesh] = g.mesh.generate_triangle_mesh()
		if _mesh[g.mesh]:
			vicine.append([g, _mesh[g.mesh], box, g.global_transform.affine_inverse()])
	# anche i pezzi ripetuti (MultiMesh): senza, i muri a pannelli sembrano senza mesh
	for mm: MultiMeshInstance3D in level.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh == null or mm.multimesh.mesh == null or not mm.is_visible_in_tree() or mm.visibility_range_begin > 0.5:
			continue
		var m := mm.multimesh.mesh
		if not _mesh.has(m):
			_mesh[m] = m.generate_triangle_mesh()
		var quante := mm.multimesh.visible_instance_count if mm.multimesh.visible_instance_count >= 0 else mm.multimesh.instance_count
		for k in quante if _mesh[m] else 0:
			var t := mm.global_transform * mm.multimesh.get_instance_transform(k)
			var box := t * m.get_aabb()
			if box.grow(25.0).has_point(occhio):
				vicine.append([mm, _mesh[m], box, t.affine_inverse(), t])
	var spazio := p.get_world_3d().direct_space_state
	var vuoti := []
	var finti := []
	for i in RAGGI:
		var y := 1.0 - 2.0 * (i + 0.5) / RAGGI
		var r := sqrt(1.0 - y * y)
		var dir := Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r)
		var primo := INF
		for m in vicine:
			var box: AABB = m[2]
			if not box.has_point(occhio) and box.intersects_ray(occhio, dir) == null:
				continue
			var inv: Transform3D = m[3]
			var t: Dictionary = (m[1] as TriangleMesh).intersect_ray(inv * occhio, (inv.basis * dir).normalized())
			if not t.is_empty():
				primo = minf(primo, occhio.distance_to((m[4] if m.size() > 4 else (m[0] as Node3D).global_transform) * (t["position"] as Vector3)))
		var q := PhysicsRayQueryParameters3D.create(occhio, occhio + dir * 60.0, Layers.WORLD)
		q.exclude = [p.get_rid()]
		var c := spazio.intersect_ray(q)
		var dc := occhio.distance_to(c["position"]) if not c.is_empty() else INF
		if primo > 60.0:
			vuoti.append(["%.2f %.2f %.2f" % [dir.x, dir.y, dir.z], "collisione a %.1f" % dc if dc < INF else "niente"])
		elif dc < primo - 0.6 and dc < 20.0:
			finti.append("%s a %.1f m (mesh a %.1f, %s)" % ["%.2f %.2f %.2f" % [dir.x, dir.y, dir.z], dc, primo, String(level.get_path_to(c["collider"])).right(50)])
	# un vuoto piccolo: quanto è largo, e che cosa ha intorno
	if vuoti.size() in [1, 2, 3]:
		var c0: PackedStringArray = (vuoti[0][0] as String).split(" ")
		var asse := Vector3(float(c0[0]), float(c0[1]), float(c0[2])).normalized()
		var lato := asse.cross(Vector3.UP).normalized()
		var su := lato.cross(asse)
		var attorno := {}
		for r in range(-12, 13):
			var riga := ""
			for q0 in range(-12, 13):
				var dd := (asse + lato * tan(deg_to_rad(q0 * 0.75)) - su * tan(deg_to_rad(r * 0.75))).normalized()
				var pr := INF
				var chi := ""
				for m in vicine:
					var inv: Transform3D = m[3]
					var t: Dictionary = (m[1] as TriangleMesh).intersect_ray(inv * occhio, (inv.basis * dd).normalized()) if (m[2] as AABB).has_point(occhio) or (m[2] as AABB).intersects_ray(occhio, dd) != null else {}
					if not t.is_empty():
						var di := occhio.distance_to((m[4] if m.size() > 4 else (m[0] as Node3D).global_transform) * (t["position"] as Vector3))
						if di < pr:
							pr = di
							chi = String(level.get_path_to(m[0]))
				riga += "#" if pr > 60.0 else "."
				if pr <= 60.0:
					attorno[chi] = "%.1f m" % pr
			print("      ", riga)
		print("      intorno: ", attorno)
	if vuoti or finti.size() > 3:
		print("   %s in %s: vuoto %d/%d %s · muri senza mesh %d %s" % [nome, qui.snapped(Vector3.ONE * 0.1), vuoti.size(), RAGGI, vuoti.slice(0, 4), finti.size(), finti.slice(0, 2)])
