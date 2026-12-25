extends Node
## Il bagnino in fila contro le transenne vere: per ogni posizione di lato e ogni giro, quanti vertici della pelle finiscono dentro una forma di
## collisione (x: quanti) o, se nessuno, quanti centimetri restano a destra fra la pelle e le transenne nel punto più stretto. Uso: godot --headless ... -- <questo>

const F := preload("res://scripts/risalita/fiume_gioco.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 60:
		await get_tree().physics_frame
	var casa: Node3D = get_tree().current_scene.get_node(^"Fiume")
	var bag := casa.find_child("BagninoInFila", true, false) as BagninoInFila
	for i in 600:
		if bag:
			break
		await get_tree().physics_frame
		for n in get_tree().root.find_children("*", "BagninoInFila", true, false):
			bag = n
	print("innesto montato: ", bag != null and is_instance_valid(bag.squalo))
	var sq := bag.squalo
	(sq.get_node(^"Corpo") as StaticBody3D).free()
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
	var a := AABB(punti[0], Vector3.ZERO)
	for p in punti:
		a = a.expand(p)
	print("punti ", punti.size(), " ingombro ", a)
	var spazio := casa.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 0xffffffff
	var c := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.75
	c.shape = cap
	c.collision_mask = 0xffffffff
	if GameState.player:
		q.exclude = [GameState.player.get_rid()]
		c.exclude = q.exclude
	# (i punti della pelle in pianta, sotto 1,85 m, per la larghezza vera del passaggio)
	var piante := {}
	for p in punti:
		if p.y > 0.1 and p.y < 1.85:
			piante[Vector2i(roundi(p.x * 50.0), roundi(p.z * 50.0))] = true
	var base := BagninoInFila.posto()
	for lungo: float in [-0.8, -0.6, -0.4, -0.2, 0.0, 0.2, 0.4]:
		for giro: float in [-8.0, 0.0, 8.0]:
			var r := "lungo %5.1f giro %5.0f:" % [BagninoInFila.LUNGO + lungo, giro]
			for lato: float in [-0.25, -0.2, -0.15, -0.1, -0.05, 0.0, 0.05, 0.1]:
				var destra := -base.basis.x
				var t := casa.global_transform * Transform3D(base.basis.rotated(Vector3.UP, deg_to_rad(giro)), base.origin + destra * (lato - BagninoInFila.DI_LATO) + base.basis.z * lungo)
				var n := 0
				for p in punti:
					if p.y < 0.03:
						continue
					q.position = t * p
					if not spazio.intersect_point(q, 1).is_empty():
						n += 1
				if n > 0:
					r += "  %5.2f=x%-4d" % [lato, n]
					continue
				# quanto è largo il passaggio più stretto fra la pelle e le transenne, da 1 m dietro a 1 m davanti
				var stretto := INF
				var fatto := true
				for z10 in range(-10, 11):
					var z := z10 * 0.1
					var fianco := -INF
					for g: Vector2i in piante:
						if absf(g.y * 0.02 - z) < 0.06:
							fianco = maxf(fianco, -g.x * 0.02)
					if fianco == -INF:
						continue
					var largo := 0.0
					cap.radius = 0.02
					while largo < 2.0:
						c.transform = Transform3D(Basis.IDENTITY, t * Vector3(-(fianco + 0.04 + largo), 1.0, z))
						if not spazio.intersect_shape(c, 1).is_empty():
							break
						largo += 0.02
					stretto = minf(stretto, largo)
				r += "  %5.2f=%4.0fcm" % [lato, stretto * 100.0]
			print(r)
	get_tree().quit()
