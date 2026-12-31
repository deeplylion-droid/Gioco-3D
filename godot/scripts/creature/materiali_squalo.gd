extends RefCounted
## I materiali del mostro-squalo nuovo (mostro_squalo_A2): le texture sono quelle del modello, la luce no. La controluce viola del risveglio non fa ombra e
## passava attraverso la testa: sbiancava la gengiva di sotto, la lingua e il bordo del labbro. Lì adesso entra solo la luce che arriva da dove la bocca si
## apre (shaders/creature/bocca_luce.gdshaderinc). E l'occhio, che con le luci della scena era un buco nero, ha il suo punto di luce.
## Uso: var m := preload("res://scripts/creature/materiali_squalo.gd").new(); m.veste(squalo); a ogni fotogramma, dopo l'animazione, m.aggiorna(luce).

const PELLE := preload("res://shaders/creature/pelle_squalo.gdshader")
const CARNE := preload("res://shaders/creature/carne_squalo.gdshader")
const DENTI := preload("res://shaders/creature/denti_squalo_a2.gdshader")
const OCCHIO := preload("res://shaders/creature/occhio_squalo.gdshader")
## Le ossa che dicono da che parte si apre la bocca: il muso e la mascella di sotto.
const APERTURA := ["testa", "mascella"]

var _scheletro: Skeleton3D
var _con_la_bocca: Array[ShaderMaterial] = []
var _occhio: ShaderMaterial
var _ossa: Array = []       # [osso, dove guarda il muso nello spazio di quell'osso, dov'è la sua sinistra]


func veste(squalo: Node3D) -> void:
	_con_la_bocca.clear()
	_ossa.clear()
	_occhio = null
	_scheletro = null
	for s in squalo.find_children("*", "Skeleton3D", true, false):
		_scheletro = s as Skeleton3D
	if _scheletro:
		for nome: String in APERTURA:
			var i := _scheletro.find_bone(nome)
			if i >= 0:
				var a_riposo := _scheletro.get_bone_global_rest(i).basis.inverse()
				_ossa.append([i, a_riposo * Vector3(0, 0, 1), a_riposo * Vector3(1, 0, 0)])
	for n in squalo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var di_serie := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if di_serie:
				mi.set_surface_override_material(i, _materiale(di_serie))


func _materiale(di_serie: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var nome := di_serie.resource_name
	if nome.begins_with("denti"):
		m.shader = DENTI
		m.set_shader_parameter(&"da_dietro", 0.12)
	elif nome == "occhio":
		m.shader = OCCHIO
		m.set_shader_parameter(&"colore", di_serie.albedo_texture)
		m.set_shader_parameter(&"rugosa", di_serie.roughness)
		_occhio = m
		return m
	else:
		m.shader = PELLE if nome.begins_with("mostro") else CARNE
		m.set_shader_parameter(&"colore", di_serie.albedo_texture)
		m.set_shader_parameter(&"normali", di_serie.normal_texture)
		m.set_shader_parameter(&"rugosita", di_serie.roughness_texture)
		m.set_shader_parameter(&"quanto_rugosa", di_serie.roughness)
	_con_la_bocca.append(m)
	return m


## luce: quanta ce n'è adesso nella scena (0-1), per il punto di luce degli occhi.
func aggiorna(luce := 1.0) -> void:
	if _scheletro == null or not is_instance_valid(_scheletro):
		return
	var verso := Vector3.ZERO
	var versi: Array[Vector3] = []
	var sinistra := Vector3.RIGHT
	for o in _ossa:
		var b := _scheletro.global_basis * _scheletro.get_bone_global_pose(o[0]).basis
		if versi.is_empty():
			sinistra = (b * (o[2] as Vector3)).normalized()
		versi.append((b * (o[1] as Vector3)).normalized())
		verso += versi[-1]
	# (quanti gradi è aperta rispetto a com'è scolpita: chiusa -24, spalancata 62)
	var gradi := rad_to_deg(versi[0].signed_angle_to(versi[1], sinistra)) if versi.size() == 2 else 0.0
	for m in _con_la_bocca:
		m.set_shader_parameter(&"avanti", verso.normalized())
		m.set_shader_parameter(&"spalancata", smoothstep(-4.0, 16.0, gradi))
	if _occhio:
		_occhio.set_shader_parameter(&"luccica", luce)
