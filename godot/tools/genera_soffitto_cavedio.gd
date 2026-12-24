extends SceneTree
## Il soffitto della sala pompe col buco del cavedio: SALA_struttura di sala_pompe.gltf con le facce del soffitto tagliate
## attorno a [constant BUCO] (x, z nel glTF). Senza materiali: li prende dal modello CuorePompe.
## Uso: godot --headless --path godot --script res://tools/genera_soffitto_cavedio.gd

const BUCO := Rect2(-2.7, 1.9, 2.4, 2.4)
const ESCE := "res://assets/tecnici/cuore/sala_struttura_cavedio.res"


func _initialize() -> void:
	var r := (load("res://assets/ambienti_tecnici/sala_pompe.gltf") as PackedScene).instantiate()
	var src := (r.get_node(^"SALA_struttura") as MeshInstance3D).mesh as ArrayMesh
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var tiene := PackedInt32Array()
		var tagliati := 0
		for k in range(0, idx.size(), 3):
			var i := [idx[k], idx[k + 1], idx[k + 2]]
			var alto: bool = v[i[0]].y > 5.49 and v[i[1]].y > 5.49 and v[i[2]].y > 5.49 and absf(n[i[0]].y) > 0.9
			var bb := Rect2(v[i[0]].x, v[i[0]].z, 0, 0).expand(Vector2(v[i[1]].x, v[i[1]].z)).expand(Vector2(v[i[2]].x, v[i[2]].z))
			if not alto or not bb.intersects(BUCO):
				tiene.append_array(i)
				continue
			tagliati += 1
			# il triangolo fuori dal rettangolo: si taglia coi quattro lati, uno alla volta
			var p := PackedVector2Array([Vector2(v[i[0]].x, v[i[0]].z), Vector2(v[i[1]].x, v[i[1]].z), Vector2(v[i[2]].x, v[i[2]].z)])
			var b := PackedVector2Array([BUCO.position, Vector2(BUCO.end.x, BUCO.position.y), BUCO.end, Vector2(BUCO.position.x, BUCO.end.y)])
			var resto := p
			for e in 4:
				var fuori := _lato(resto, b[e], b[(e + 1) % 4], false)
				resto = _lato(resto, b[e], b[(e + 1) % 4], true)
				for q in range(1, fuori.size() - 1):
					for w in [fuori[0], fuori[q], fuori[q + 1]]:
						var c := _bari(w, p)
						tiene.append(v.size())
						v.append(v[i[0]] * c.x + v[i[1]] * c.y + v[i[2]] * c.z)
						n.append(n[i[0]])
						u.append(u[i[0]] * c.x + u[i[1]] * c.y + u[i[2]] * c.z)
						for z in 4:
							t.append(t[i[0] * 4 + z])
		var m := []
		m.resize(Mesh.ARRAY_MAX)
		m[Mesh.ARRAY_VERTEX] = v
		m[Mesh.ARRAY_NORMAL] = n
		m[Mesh.ARRAY_TANGENT] = t
		m[Mesh.ARRAY_TEX_UV] = u
		m[Mesh.ARRAY_INDEX] = tiene
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
		out.surface_set_name(s, src.surface_get_material(s).resource_name)
		print(out.surface_get_name(s), " tagliati ", tagliati)
	print("salvata ", ResourceSaver.save(out, ESCE, ResourceSaver.FLAG_COMPRESS))
	r.free()
	quit()


## La parte di [param p] dentro (o fuori) dal lato a-b del rettangolo (percorso con l'interno a destra di +x, +z).
func _lato(p: PackedVector2Array, a: Vector2, b: Vector2, dentro: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var seg := 1.0 if dentro else -1.0
	for i in p.size():
		var c := p[i]
		var d := p[(i + 1) % p.size()]
		var fc := (b - a).cross(c - a) * seg
		var fd := (b - a).cross(d - a) * seg
		if fc >= 0.0:
			out.append(c)
		if (fc > 0.0 and fd < 0.0) or (fc < 0.0 and fd > 0.0):
			out.append(c.lerp(d, fc / (fc - fd)))
	return out


func _bari(w: Vector2, p: PackedVector2Array) -> Vector3:
	var a := p[1] - p[0]
	var b := p[2] - p[0]
	var c := w - p[0]
	var d := a.cross(b)
	var y := c.cross(b) / d
	var z := a.cross(c) / d
	return Vector3(1.0 - y - z, y, z)
