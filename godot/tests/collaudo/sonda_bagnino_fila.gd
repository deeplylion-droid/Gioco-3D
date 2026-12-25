extends Node
## Il bagnino in fila contro le transenne vere: per ogni posizione di lato e ogni giro, quanti vertici della pelle finiscono dentro una forma di
## collisione (oltre 1 cm), nel momento peggiore del respiro, e quanto passaggio resta a destra. Uso: godot --headless ... -- <questo>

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
	if GameState.player:
		q.exclude = [GameState.player.get_rid()]
	var base := BagninoInFila.posto()
	for lungo: float in [-0.6, -0.3, 0.0, 0.3]:
		for giro: float in [-20.0, -10.0, 0.0, 10.0, 20.0]:
			var r := "lungo %5.1f giro %5.0f:" % [BagninoInFila.LUNGO + lungo, giro]
			for lato: float in [-0.2, -0.1, 0.0, 0.1, 0.2, 0.3]:
				var destra := -base.basis.x
				var t := casa.global_transform * Transform3D(base.basis.rotated(Vector3.UP, deg_to_rad(giro)), base.origin + destra * (lato - BagninoInFila.DI_LATO) + base.basis.z * lungo)
				var n := 0
				for p in punti:
					if p.y < 0.03:
						continue
					q.position = t * p
					if not spazio.intersect_point(q, 1).is_empty():
						n += 1
				r += "  %5.1f=%-4d" % [lato, n]
			print(r)
	get_tree().quit()
