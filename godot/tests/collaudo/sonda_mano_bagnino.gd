extends Node
## Dove stanno davvero gli artigli della sinistra e la testa nelle pose che toccano qualcosa (fiume_mano, fiume_unghie), sulla pelle deformata, nello
## spazio dello squalo (+Z avanti, y sopra il pelo). Uso: godot --headless --path godot --script res://tests/run.gd -- <questo>


static func pelle(squalo: Node3D, osso: String, salto := 7) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for mi: MeshInstance3D in squalo.find_children("*", "MeshInstance3D", true, false):
		var sk := mi.get_node(mi.skeleton) as Skeleton3D
		var ossa: Array[Transform3D] = []
		var nomi: Array[String] = []
		for k in mi.skin.get_bind_count():
			var o := mi.skin.get_bind_bone(k)
			if mi.skin.get_bind_name(k) != &"":
				o = sk.find_bone(mi.skin.get_bind_name(k))
			nomi.append(sk.get_bone_name(o))
			ossa.append(sk.global_transform * sk.get_bone_global_pose(o) * mi.skin.get_bind_pose(k))
		for u in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(u)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var per := (arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / v.size()
			for i in range(0, v.size(), salto):
				var p := Vector3.ZERO
				var suo := 0.0
				for j in per:
					var b: int = arr[Mesh.ARRAY_BONES][i * per + j]
					var w: float = arr[Mesh.ARRAY_WEIGHTS][i * per + j]
					p += (ossa[b] * v[i]) * w
					suo += w if nomi[b].begins_with(osso) else 0.0
				if suo > 0.6:
					out.append(squalo.global_transform.affine_inverse() * p)
	return out


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SqualoFiume.unghie_alla_chiusa = true
	var q := SqualoFiume.new()
	add_child(q)
	await get_tree().process_frame
	q.set_process(false)
	print("ossa ", range(q._scheletro.get_bone_count()).map(func(i: int) -> String: return q._scheletro.get_bone_name(i)))
	for nome: StringName in [&"mano", &"unghie_chiusa"]:
		q.posa(nome, Transform3D.IDENTITY)
		for t: float in [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5]:
			q._anim.seek(t, true)
			await get_tree().process_frame
			var r := "%s t %.1f" % [nome, t]
			for osso: String in ["mano_L", "testa"]:
				var p := pelle(q.squalo, osso)
				if p.is_empty():
					p = pelle(q.squalo, osso.replace("_", "."))
				if p.is_empty():
					continue
				var avanti: Vector3 = p.reduce(func(a: Vector3, b: Vector3) -> Vector3: return a if a.z > b.z else b)
				var a := AABB(p[0], Vector3.ZERO)
				for x in p:
					a = a.expand(x)
				r += "  %s: punta %s da %s a %s" % [osso, avanti.snappedf(0.01), a.position.snappedf(0.01), a.end.snappedf(0.01)]
			print(r)
	get_tree().quit()
