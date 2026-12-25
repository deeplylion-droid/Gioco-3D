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


static func _metti(parent: Node, mesh: Mesh, pos: Vector3, material: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.name = nome
	parent.add_child(mi, true)
	return mi
