class_name PezziVasca
extends RefCounted
## I pezzi semplici della vasca dello show, come Graybox ma con nomi leggibili (Tirante, Tirante2, ...): così il controllo
## di posizionamento dice quale pezzo è, non «@MeshInstance3D@441».


static func box(parent: Node, size: Vector3, pos := Vector3.ZERO, material: Material = null, nome := "Pezzo") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _metti(parent, mesh, pos, material, nome)


static func cylinder(parent: Node, radius: float, height: float, pos := Vector3.ZERO, material: Material = null, nome := "Pezzo") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 1
	return _metti(parent, mesh, pos, material, nome)


## Un tondino da [param a] a [param b]: i capi stanno dove si dice, non a occhio.
static func tra(parent: Node, a: Vector3, b: Vector3, r: float, material: Material, nome: String) -> MeshInstance3D:
	var m := cylinder(parent, r, a.distance_to(b), (a + b) * 0.5, material, nome)
	var su := (b - a).normalized()
	var lato := su.cross(Vector3.FORWARD if absf(su.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(lato, su, lato.cross(su))
	return m


static func sfera(parent: Node, r: float, pos: Vector3, material: Material, nome: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return _metti(parent, mesh, pos, material, nome)


## La stessa mesh con al massimo [param tetto] triangoli per superficie (il LOD più fine che ci sta), per chi ne mette tante
## copie: un MultiMesh sceglie un dettaglio solo per tutte.
static func leggera(src: Mesh, tetto: int) -> ArrayMesh:
	var im := ImporterMesh.new()
	for s in src.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(s), [], {}, src.surface_get_material(s))
	im.generate_lods(60.0, 25.0, [])
	var out := ArrayMesh.new()
	for s in im.get_surface_count():
		var arr := im.get_surface_arrays(s)
		for k in im.get_surface_lod_count(s):
			if (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 <= tetto:
				break
			arr[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(s, k)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	return out


## I pezzi fermi figli di [param casa] che si chiamano come in [param nomi] (con o senza il numero in fondo) diventano una mesh sola per
## materiale e per riquadro di [param lato] metri: ogni scatola sciolta è una chiamata di disegno, e un'altra per ogni ombra. Chi si muove
## da solo o si cambia dopo non va nell'elenco. [param nomi] vuoto: tutti quelli senza figli né script. [param nome]: come si chiama la mesh
## (niente «asta» o «cavo»: il controllo di posizionamento cercherebbe i due capi di un filo solo).
static func unisci(casa: Node3D, nomi: Array = [], lato := 10.0, nome := "PezziUniti") -> void:
	var mucchi := {}
	for c in casa.get_children():
		var m := c as MeshInstance3D
		if m == null or m.mesh == null or m.get_child_count() > 0 or m.get_script() != null or not m.visible:
			continue
		if not nomi.is_empty() and not String(m.name).rstrip("0123456789") in nomi:
			continue
		var q := (m.position / lato).round()
		var mat := m.material_override if m.material_override else m.get_active_material(0)
		var chi := "%d %d %d %d,%d" % [mat.get_instance_id() if mat else 0, m.cast_shadow, m.layers, int(q.x), int(q.z)]
		if not mucchi.has(chi):
			mucchi[chi] = []
		(mucchi[chi] as Array).append(m)
	for chi: String in mucchi:
		var suoi: Array = mucchi[chi]
		if suoi.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for m: MeshInstance3D in suoi:
			for i in m.mesh.get_surface_count():
				st.append_from(m.mesh, i, m.transform)
		var primo: MeshInstance3D = suoi[0]
		var u := MeshInstance3D.new()
		u.name = nome
		u.mesh = st.commit()
		u.material_override = primo.material_override if primo.material_override else primo.get_active_material(0)
		u.cast_shadow = primo.cast_shadow
		u.layers = primo.layers   # strati: fuori scena (il nodo è appena nato)
		u.set_meta(&"pezzi", suoi.map(func(m: MeshInstance3D) -> String: return String(m.name)))
		casa.add_child(u, true)
		for m: MeshInstance3D in suoi:
			casa.remove_child(m)
			m.free()


static func _metti(parent: Node, mesh: Mesh, pos: Vector3, material: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.name = nome
	parent.add_child(mi, true)
	return mi
