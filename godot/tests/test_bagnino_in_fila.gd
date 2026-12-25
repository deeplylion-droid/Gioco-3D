extends Node
## Test del bagnino in coda nella fila del fiume vero (BagninoInFila): 1. l'innesto si monta e lui è lì; 2. in nessun momento del respiro la pelle entra in una
## transenna; 3. il giocatore gli passa accanto (una capsula larga 90 cm trova la strada da 0,9 m prima a 1 m dopo, contando la pelle
## vera con le braccia; più in là le transenne della fila lasciano 1,5 m scarsi con o senza di lui); 4. passato una volta non torna;
## partita nuova sì; 5. salito sulla ciambella e non visto, non c'è più.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_bagnino_in_fila.gd

var _ok := 0
var _ko := 0


func check(c: bool, che: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", che)
	else:
		_ko += 1
		printerr("  FALLITO ", che)


func _ready() -> void:
	_run.call_deferred()


func _trova() -> BagninoInFila:
	for i in 900:
		for n in get_tree().root.find_children("*", "BagninoInFila", true, false):
			return n as BagninoInFila
		await get_tree().physics_frame
	return null


## Vero se il cerchio in pianta tocca la pelle sotto 1,85 m.
func _tocca(punti: Array[Vector3], dove: Vector2, r: float) -> bool:
	for p in punti:
		if p.y > 0.1 and p.y < 1.85 and Vector2(p.x, p.z).distance_squared_to(dove) < r * r:
			return true
	return false


func _apri() -> BagninoInFila:
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 10:
		await get_tree().physics_frame
	return await _trova()


func _run() -> void:
	GameState.save_to_disk = false
	RegiaBambini.azzera()
	var bag := await _apri()
	check(bag != null and is_instance_valid(bag.squalo), "è in fila")
	if bag == null or bag.squalo == null:
		get_tree().quit(1)
		return
	var casa := bag.get_parent() as Node3D
	var sq := bag.squalo
	var sf := sq.squalo
	var punti: Array[Vector3] = []
	for t: float in [0.0, 1.75, 3.5, 5.25]:
		sf._anim.seek(t, true)
		await get_tree().process_frame
		for mi: MeshInstance3D in sf.squalo.find_children("*", "MeshInstance3D", true, false):
			# (la pelle calcolata a mano: senza scheda video il motore non la dà)
			var sk := mi.get_node(mi.skeleton) as Skeleton3D
			var ossa: Array[Transform3D] = []
			for k in mi.skin.get_bind_count():
				var o := mi.skin.get_bind_bone(k)
				if mi.skin.get_bind_name(k) != &"":
					o = sk.find_bone(mi.skin.get_bind_name(k))
				ossa.append(sk.global_transform * sk.get_bone_global_pose(o) * mi.skin.get_bind_pose(k))
			for u in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(u)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var per := (arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / v.size()
				for i in range(0, v.size(), 60):
					var p := Vector3.ZERO
					for j in per:
						p += (ossa[arr[Mesh.ARRAY_BONES][i * per + j]] * v[i]) * float(arr[Mesh.ARRAY_WEIGHTS][i * per + j])
					punti.append(sf.squalo.global_transform.affine_inverse() * p)
	var spazio := casa.get_world_3d().direct_space_state
	var io := GameState.player as Player
	var fuori: Array[RID] = [(sq.get_node(^"Corpo") as StaticBody3D).get_rid(), io.get_rid()]
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 0xffffffff
	q.exclude = fuori
	var dentro := 0
	for p in punti:
		q.position = sf.squalo.global_transform * p
		if p.y > 0.03 and not spazio.intersect_point(q, 1).is_empty():
			dentro += 1
	check(punti.size() > 2000 and dentro == 0, "non tocca le transenne (%d punti della pelle, %d dentro)" % [punti.size(), dentro])

	var cap := CapsuleShape3D.new()
	cap.radius = 0.0
	for v in (io.collision_shape.shape as ConvexPolygonShape3D).points:
		cap.radius = maxf(cap.radius, absf(v.x))
		cap.height = maxf(cap.height, v.y * 2.0)
	var raggio := cap.radius
	cap.radius = 0.45
	raggio = 0.45
	var c := PhysicsShapeQueryParameters3D.new()
	c.shape = cap
	c.collision_mask = io.collision_mask
	c.exclude = [io.get_rid()]
	# (la strada: una griglia di 5 cm, x di lato e z lungo la fila, nello spazio di lui; la capsula sta 12 cm sopra il pavimento)
	var t := sq.global_transform
	var visti := {}
	var coda: Array[Vector2i] = []
	for x in range(-10, 30):
		coda.append(Vector2i(x, -18))
	var arriva := false
	while not coda.is_empty() and not arriva:
		var g: Vector2i = coda.pop_back()
		if visti.has(g) or absi(g.x) > 32 or g.y < -18:
			continue
		visti[g] = true
		c.transform = Transform3D(Basis.IDENTITY, t * Vector3(-g.x * 0.05, cap.height * 0.5 + 0.12, g.y * 0.05))
		if not spazio.intersect_shape(c, 1).is_empty() or _tocca(punti, Vector2(-g.x * 0.05, g.y * 0.05), raggio):
			continue
		arriva = g.y >= 20
		for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			coda.append(g + d)
	check(arriva, "accanto a lui restano 90 cm veri (raggio %.2f m)" % raggio)
	if not arriva:
		for gz in range(60, -61, -5):
			var r := ""
			for gx in range(-30, 33, 2):
				c.transform = Transform3D(Basis.IDENTITY, t * Vector3(-gx * 0.05, cap.height * 0.5 + 0.12, gz * 0.05))
				var h := spazio.intersect_shape(c, 1)
				r += "." if h.is_empty() else ("S" if h[0].collider == sq.get_node(^"Corpo") else "#")
			print("%5.2f %s" % [gz * 0.05, r])

	print("Una volta sola")
	sq.passato.emit()
	bag = await _apri()
	check(bag != null and bag.squalo == null, "passato una volta, dopo un'altra morte non c'è")
	RegiaBambini.azzera()
	bag = await _apri()
	check(bag != null and is_instance_valid(bag.squalo), "in una partita nuova sì")
	var fl := bag.get_parent().get_node(^"FiumeLento") as FiumeLento
	var p := GameState.player
	fl.sali(p)
	for i in 240:
		await get_tree().process_frame
	check(not is_instance_valid(bag.squalo), "salito sulla ciambella, non c'è più")
	check(is_instance_valid(bag.sedia), "al suo posto c'è la sedia vuota")
	var cam := Camera3D.new()
	get_tree().root.add_child(cam)
	cam.global_position = bag.sedia.global_position + Vector3(0, 1.6, 20)
	cam.make_current()
	var piu := 0.0
	var giu := 0.0
	for i in 240:
		await get_tree().process_frame
		piu = maxf(piu, absf(bag.sedia.angolo))
		for z: float in [-SediaBagnino.GAMBE, SediaBagnino.GAMBE]:
			giu = minf(giu, (bag.sedia._sedia.transform * Vector3(0, 0, z)).y)
	check(piu > deg_to_rad(2.0) and giu > -0.001, "da lontano dondola, e le gambe non entrano nel pavimento")
	cam.global_position = bag.sedia.global_position + Vector3(0, 1.6, 5)
	for i in 60:
		await get_tree().process_frame
	check(absf(bag.sedia.angolo) < 0.0001, "da vicino è ferma")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
