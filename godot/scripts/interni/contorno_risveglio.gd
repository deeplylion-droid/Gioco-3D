class_name ContornoRisveglio
extends RefCounted
## Dov'eri steso, nel corridoio dello scafo: un contorno a pastello arancione sul ferro, e da lì delle orme bagnate più piccole delle tue,
## nella direzione in cui andrai (racconto, 2.4). Si vedono quando ti alzi, e restano. Lo crea e lo mostra [RisveglioSqualo].

## [param posto] è il segnaposto del risveglio: dove stanno gli occhi, girati verso la porta.
static func crea(padre: Node3D, posto: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "DovEriSteso"
	padre.add_child(n)
	var piedi := -posto.global_basis.z
	piedi = Vector3(piedi.x, 0.0, piedi.z).normalized()
	n.global_transform = Transform3D(Basis(piedi, Vector3.UP, piedi.cross(Vector3.UP)), posto.global_position + piedi * 0.75 + Vector3.UP * 0.003)
	var segno := Contrassegni.contorno()
	n.add_child(segno)
	# il corridoio è quasi buio proprio quando ci si alza: il pastello tiene un filo di luce sua
	var cera := segno.get_active_material(0) as BaseMaterial3D
	if cera:
		cera = cera.duplicate() as BaseMaterial3D
		cera.emission_enabled = true
		cera.emission = Color(1.0, 0.42, 0.10)
		cera.emission_texture = cera.albedo_texture
		cera.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		cera.emission_energy_multiplier = 0.55
		segno.material_override = cera
	OrmeBagnate.fila(n, Vector3(-1.45, -0.002, 0.36), Vector3(-5.3, -0.002, 0.36))
	return n
