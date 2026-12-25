extends Node
## Il risveglio della partita nuova senza salti, dalla foto nera ai comandi.
## Con SCATTI=<cartella> (e PRESET): uno scatto ogni PASSO secondi (0,5). Senza: le misure contro il televisore (la pelle dello squalo, la
## camera, le ossa del corpo di chi gioca, dove ci si alza) e il cavo (a terra per tutta la strada).

var s: RisveglioSqualo
var p: Player
var _array := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dove := OS.get_environment("SCATTI")
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.has_environment("PRESET") else "basso")
	RisveglioSqualo.forza_nei_test = true
	RisveglioSqualo.prologo_nei_test = true
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	var level := get_tree().current_scene
	s = level.get_node(^"Gioco/RisveglioSqualo")
	if dove != "":
		DirAccess.make_dir_recursive_absolute(dove)
		for v: VisualInstance3D in level.find_children("*", "VisualInstance3D", true, false):
			var c := v.global_transform * v.get_aabb().get_center() if not v is Light3D else v.global_position
			if v is ReflectionProbe or c.distance_to(s.global_position) > 9.0:
				v.visible = false
		for we: WorldEnvironment in level.find_children("*", "WorldEnvironment", true, false):
			we.environment = we.environment.duplicate()
			we.environment.sdfgi_enabled = false
			we.environment.ssil_enabled = false
	for i in 300:
		await get_tree().process_frame
		if i > 20 and GameState.player and is_instance_valid(GameState.player):
			break
	p = GameState.player
	level.call(&"fai_risveglio", p, true)
	while not s.in_prologo():
		await get_tree().process_frame
	print("pronto ", Time.get_ticks_msec() / 1000)
	var tv := level.find_child("CorpoTelevisore", true, false) as StaticBody3D
	var forma := tv.get_child(0) as CollisionShape3D
	var mezza := (forma.shape as BoxShape3D).size * 0.5
	var inv := forma.global_transform.affine_inverse()
	if dove == "":
		_cavo(level, tv)
	var t := 0.0
	var passo := float(OS.get_environment("PASSO")) if OS.has_environment("PASSO") else 0.5
	var prossimo := 0.0
	var fase := ""
	var minimi := {}
	var k := 0
	if OS.has_environment("DA"):
		prossimo = float(OS.get_environment("DA"))
	while t < 60.0 and not (p.input_enabled and not s.in_corso()):
		# (fra uno scatto e l'altro il 3D non si disegna: solo i tre fotogrammi prima)
		get_viewport().disable_3d = dove != "" and t < prossimo - 0.07
		await get_tree().process_frame
		t += get_process_delta_time()
		var ora := ("foto" if s._prologo is PrologoFoto else "televisore") if s._prologo else "squalo"
		if ora != fase:
			print("FASE %s a %.2f" % [ora, t])
			fase = ora
		if dove != "":
			if t >= prossimo:
				prossimo += passo
				await RenderingServer.frame_post_draw
				t += 0.0
				get_viewport().get_texture().get_image().save_jpg("%s/r%05.2f_%s.jpg" % [dove, t, fase], 0.9)
				print("salvato %.2f %s a %d s" % [t, fase, Time.get_ticks_msec() / 1000])
			continue
		k += 1
		if k % 4:
			continue
		var d := {"camera": _fuori(inv * p.camera.global_position, mezza)}
		if s.squalo and is_instance_valid(s.squalo) and s.squalo.is_visible_in_tree():
			d["squalo"] = _pelle(s.squalo, inv, mezza)
		for sk: Skeleton3D in p.find_children("*", "Skeleton3D", true, false):
			if sk.is_visible_in_tree():
				for b in sk.get_bone_count():
					var qd := _fuori(inv * (sk.global_transform * sk.get_bone_global_pose(b).origin), mezza)
					if qd < 0.12 and k % 20 == 0:
						print("  %.2f s: %s/%s a %.3f m, in %s (scatola del televisore %s)" % [t, sk.get_parent().name, sk.get_bone_name(b), qd, (inv * (sk.global_transform * sk.get_bone_global_pose(b).origin)).snapped(Vector3.ONE * 0.01), mezza])
					d["corpo"] = minf(d.get("corpo", INF), _fuori(inv * (sk.global_transform * sk.get_bone_global_pose(b).origin), mezza))
		for n: String in d:
			if d[n] < (minimi[n][0] if minimi.has(n) else INF):
				minimi[n] = [d[n], t, fase]
	print("COMANDI a %.2f, giocatore in %s" % [t, p.global_position])
	get_viewport().disable_3d = false
	if dove != "":
		for v in [["dopo_avanti", 0.0], ["dopo_tele", 1.0]]:
			if v[1] > 0.0:
				p.look_at_point(tv.global_position + Vector3.UP * 0.2)
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/z_%s.jpg" % [dove, v[0]], 0.9)
			print("salvato ", v[0])
		print("memoria massima del processo")
	else:
		for n: String in minimi:
			print("MINIMO %s: %.3f m dal televisore a %.2f s (%s)" % [n, minimi[n][0], minimi[n][1], minimi[n][2]])
		print("in piedi a %.2f m dal televisore, incastrato %s" % [_fuori(inv * (p.global_position + Vector3.UP * 0.2), mezza), p.test_move(p.global_transform, Vector3.ZERO)])
		for g in [0.0, 90.0, 180.0, 270.0]:
			var da := p.global_transform
			p.yaw = deg_to_rad(g)
			Input.action_press(&"move_forward")
			for i in 50:
				await get_tree().physics_frame
			Input.action_release(&"move_forward")
			print("  verso %d gradi: %.2f m in 50 passi" % [g, p.global_position.distance_to(da.origin)])
			p.teleport(da.origin)
			await get_tree().physics_frame
	OS.kill(OS.get_process_id())


## Distanza dalla scatola: 0 o meno = dentro.
func _fuori(q: Vector3, m: Vector3) -> float:
	var d := q.abs() - m
	return Vector3(maxf(d.x, 0), maxf(d.y, 0), maxf(d.z, 0)).length() + minf(maxf(d.x, maxf(d.y, d.z)), 0.0)


func _pelle(squalo: Node3D, inv: Transform3D, mezza: Vector3) -> float:
	var minimo := INF
	for mi: MeshInstance3D in squalo.find_children("*", "MeshInstance3D", true, false):
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.mesh == null or mi.skin == null or sk == null or not mi.is_visible_in_tree():
			continue
		var ossa: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var o := mi.skin.get_bind_bone(b)
			if o < 0:
				o = sk.find_bone(mi.skin.get_bind_name(b))
			ossa.append(inv * sk.global_transform * (sk.get_bone_global_pose(o) if o >= 0 else Transform3D()) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			if not _array.has([mi.mesh, si]):
				_array[[mi.mesh, si]] = mi.mesh.surface_get_arrays(si)
			var a: Array = _array[[mi.mesh, si]]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
			# (un vertice ogni tre: la pelle è fitta)
			for k in range(0, v.size(), 3):
				var q := Vector3.ZERO
				for j in per:
					var w: float = a[Mesh.ARRAY_WEIGHTS][k * per + j]
					if w > 0.0:
						q += (ossa[a[Mesh.ARRAY_BONES][k * per + j]] * v[k]) * w
				minimo = minf(minimo, _fuori(q, mezza))
	return minimo


func _cavo(level: Node, tv: Node3D) -> void:
	var casa := tv.get_parent() as Node3D
	var spazio := p.get_world_3d().direct_space_state
	var peggio := [0.0, Vector3.ZERO]
	var dentro := []
	var pt := TelevisoreTrascinato.CAVO
	for i in range(1, pt.size() - 1):
		for k in 10:
			var q := casa.global_transform * pt[i].lerp(pt[i + 1], k / 10.0)
			var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.15, q + Vector3.DOWN * 0.5, Layers.WORLD)
			r.exclude = [tv.get_rid()] if tv is CollisionObject3D else []
			r.hit_from_inside = true
			var h := spazio.intersect_ray(r)
			if h.is_empty():
				dentro.append("niente sotto %s" % q.snapped(Vector3.ONE * 0.01))
			elif (h["normal"] as Vector3) == Vector3.ZERO or h["position"].y > q.y + 0.03:
				dentro.append("%s dentro %s" % [q.snapped(Vector3.ONE * 0.01), String(level.get_path_to(h["collider"])).right(45)])
			elif absf(q.y - h["position"].y) > absf(peggio[0]):
				peggio = [q.y - h["position"].y, q]
	print("CAVO: distacco massimo da terra %.3f m in %s; dentro qualcosa %d: %s" % [peggio[0], peggio[1], dentro.size(), dentro.slice(0, 12)])
