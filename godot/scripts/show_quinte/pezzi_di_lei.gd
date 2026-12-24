class_name PezziDiLei
## Pezzi di ricambio presi dal suo modello (medusa.glb): la campana e una mano, come mesh ferme, senza ossa. Una volta sola.

static var _campana: ArrayMesh
static var _mano: ArrayMesh


static func _ferma(mi: MeshInstance3D, superficie: int, tieni: Callable) -> ArrayMesh:
	var arr := mi.mesh.surface_get_arrays(superficie)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var nuovi := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		if tieni.call(v[idx[i]]):
			nuovi.append_array([idx[i], idx[i + 1], idx[i + 2]])
	var fuori := []
	fuori.resize(Mesh.ARRAY_MAX)
	# solo i vertici usati, centrati: l'origine in cima, in mezzo
	var mappa := {}
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var tt := PackedFloat32Array()
	var uu := PackedVector2Array()
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var u: Variant = arr[Mesh.ARRAY_TEX_UV]
	var colori: Variant = arr[Mesh.ARRAY_COLOR]
	var cc := PackedColorArray()
	var ta: Variant = arr[Mesh.ARRAY_TANGENT]
	for k in nuovi.size():
		var o := nuovi[k]
		if not mappa.has(o):
			mappa[o] = vv.size()
			vv.append(v[o])
			nn.append(n[o])
			if u:
				uu.append(u[o])
			if colori:
				cc.append(colori[o])
			if ta:
				tt.append_array([ta[o * 4], ta[o * 4 + 1], ta[o * 4 + 2], ta[o * 4 + 3]])
		nuovi[k] = mappa[o]
	var box := AABB(vv[0], Vector3.ZERO)
	for q in vv:
		box = box.expand(q)
	var c := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	# (i suoi materiali leggono la posizione di riposo nel corpo da CUSTOM0)
	var riposo := PackedFloat32Array()
	for q in vv:
		riposo.append_array([q.x, q.y, q.z])
	for i in vv.size():
		vv[i] -= c
	fuori[Mesh.ARRAY_VERTEX] = vv
	fuori[Mesh.ARRAY_NORMAL] = nn
	if u:
		fuori[Mesh.ARRAY_TEX_UV] = uu
	if colori:
		fuori[Mesh.ARRAY_COLOR] = cc
	if ta:
		fuori[Mesh.ARRAY_TANGENT] = tt
	fuori[Mesh.ARRAY_INDEX] = nuovi
	fuori[Mesh.ARRAY_CUSTOM0] = riposo
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fuori, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func _prendi() -> void:
	if _campana:
		return
	var s := LeiOblo.MODELLO.instantiate()
	for n in s.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nome := m.resource_name if m else ""
			if nome == "M_campana" and _campana == null:
				_campana = _ferma(mi, i, func(_v: Vector3) -> bool: return true)
			elif nome == "M_mani" and _mano == null:
				_mano = _ferma(mi, i, func(v: Vector3) -> bool: return v.x > 0.0)
	s.free()


static func campana() -> ArrayMesh:
	_prendi()
	return _campana


static func mano() -> ArrayMesh:
	_prendi()
	return _mano
