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


static func _metti(parent: Node, mesh: Mesh, pos: Vector3, material: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.name = nome
	parent.add_child(mi, true)
	return mi
