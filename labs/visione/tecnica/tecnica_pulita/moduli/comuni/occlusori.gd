class_name Occlusori
## Gli occlusori nascono dalle collisioni dei muri: le porte e i buchi restano aperti da soli. Niente vetri, grate, ringhiere.

const TRASPARENTI := ["vetro", "cupola", "oblo", "grata", "griglia", "ringhiera", "rete", "acqua", "cordone"]

static func da_collisioni(radice: Node3D, area_minima := 0.4) -> OccluderInstance3D:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for c in radice.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if not cs.shape is ConcavePolygonShape3D or not cs.get_parent() is StaticBody3D or _trasparente(cs):
			continue
		var x := radice.global_transform.affine_inverse() * cs.global_transform
		var f := (cs.shape as ConcavePolygonShape3D).get_faces()
		for i in range(0, f.size(), 3):
			var a := x * f[i]
			var b := x * f[i + 1]
			var d := x * f[i + 2]
			if (b - a).cross(d - a).length() * 0.5 < area_minima:
				continue
			for p in [a, b, d]:
				idx.append(v.size())
				v.append(p)
	if v.is_empty():
		return null
	var o := ArrayOccluder3D.new()
	o.set_arrays(v, idx)
	var oi := OccluderInstance3D.new()
	oi.name = "Occlusori"
	oi.occluder = o
	radice.add_child(oi)
	return oi

static func _trasparente(n: Node) -> bool:
	while n:
		var nome := String(n.name).to_lower()
		for t in TRASPARENTI:
			if nome.contains(t):
				return true
		n = n.get_parent()
	return false
