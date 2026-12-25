class_name TagliaMuro
## Buchi rettangolari in un muro che sta in un piano xy: i triangoli con la normale lungo z fra due quote di z si tagliano coi
## quattro lati di ogni buco.


## [param buchi]: [x0, y0, x1, y1]. Torna una mesh nuova, coi materiali da rimettere.
static func taglia(src: ArrayMesh, buchi: Array, z0: float, z1: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var tiene := PackedInt32Array()
		var toccato := false
		for k in range(0, idx.size(), 3):
			var i := [idx[k], idx[k + 1], idx[k + 2]]
			var p0 := v[i[0]]
			var piatta := absf(n[i[0]].y) > 0.9    # (il sopra e il sotto di un bordo che corre lungo il muro)
			if p0.z < z0 or p0.z > z1 or (absf(n[i[0]].z) < 0.9 and not piatta) or v[i[1]].z < z0 or v[i[1]].z > z1 or v[i[2]].z < z0 or v[i[2]].z > z1:
				tiene.append_array(i)
				continue
			var tri := PackedVector2Array([_xy(p0), _xy(v[i[1]]), _xy(v[i[2]])]) if not piatta else PackedVector2Array([
					Vector2(p0.x, p0.z), Vector2(v[i[1]].x, v[i[1]].z), Vector2(v[i[2]].x, v[i[2]].z)])
			var bb := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2])
			var pezzi: Array[PackedVector2Array] = [tri]
			var tagliato := false
			for b in buchi:
				var r := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1])
				if piatta:
					if p0.y < b[1] + 0.02 or p0.y > b[3] + 0.001:
						continue
					r = Rect2(b[0], z0 - 1.0, b[2] - b[0], z1 - z0 + 2.0)
				if not bb.intersects(r):
					continue
				tagliato = true
				var nuovi: Array[PackedVector2Array] = []
				for q in pezzi:
					nuovi.append_array(_fuori(q, r))
				pezzi = nuovi
			if not tagliato:
				tiene.append_array(i)
				continue
			toccato = true
			for q in pezzi:
				for j in range(1, q.size() - 1):
					for w: Vector2 in [q[0], q[j], q[j + 1]]:
						var c := _bari(w, tri)
						tiene.append(v.size())
						v.append(p0 * c.x + v[i[1]] * c.y + v[i[2]] * c.z)
						n.append(n[i[0]])
						u.append(u[i[0]] * c.x + u[i[1]] * c.y + u[i[2]] * c.z)
						for z in 4:
							t.append(t[i[0] * 4 + z])
		if toccato:
			var m := []
			m.resize(Mesh.ARRAY_MAX)
			m[Mesh.ARRAY_VERTEX] = v
			m[Mesh.ARRAY_NORMAL] = n
			m[Mesh.ARRAY_TANGENT] = t
			m[Mesh.ARRAY_TEX_UV] = u
			m[Mesh.ARRAY_INDEX] = tiene
			a = m
		# (la pelle dei tecnici ha gli spigoli in CUSTOM0 a virgola mobile: senza dirlo la superficie viene rifiutata)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, 0 if toccato
				else src.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	return out


static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)


## Le parti di [param q] fuori dal rettangolo: a sinistra, a destra, sotto, sopra.
static func _fuori(q: PackedVector2Array, r: Rect2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var resto := q
	for l in [[0, r.position.x, 1.0], [0, r.end.x, -1.0], [1, r.position.y, 1.0], [1, r.end.y, -1.0]]:
		var f := _meta(resto, l[0], l[1], l[2])
		if f.size() > 2:
			out.append(f)
		resto = _meta(resto, l[0], l[1], -float(l[2]))
		if resto.size() < 3:
			break
	return out


## La metà di [param q] dove (quota - coordinata) * segno >= 0.
static func _meta(q: PackedVector2Array, asse: int, quota: float, segno: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var fa := (quota - a[asse]) * segno
		var fb := (quota - b[asse]) * segno
		if fa >= 0.0:
			out.append(a)
		if fa * fb < 0.0:
			out.append(a.lerp(b, fa / (fa - fb)))
	return out


static func _bari(w: Vector2, t: PackedVector2Array) -> Vector3:
	var d := (t[1] - t[0]).cross(t[2] - t[0])
	if absf(d) < 1e-12:
		return Vector3(1, 0, 0)
	var y := (w - t[0]).cross(t[2] - t[0]) / d
	var z := (t[1] - t[0]).cross(w - t[0]) / d
	return Vector3(1.0 - y - z, y, z)
