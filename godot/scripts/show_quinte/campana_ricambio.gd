class_name CampanaRicambio
extends Node3D
## La sua campana di ricambio, appesa a una catena sopra il camerino come un lampadario: spenta. È gelatina morta: non batte, non fa luce,
## prende solo il filo delle lampade degli altri. Il rosa è di lei, e qui lei non c'è. Pende con la nave. L'origine è l'attacco al soffitto.

const CATENA := 0.62
var _perno: Node3D
static var _morta: ShaderMaterial


func _ready() -> void:
	_perno = Node3D.new()
	add_child(_perno)
	var p := PezziShow.new()
	var n := 14
	for i in n:
		var y := -CATENA * (i + 0.5) / n
		var g := Basis(Vector3.UP, PI * 0.5 * (i % 2))
		for s: float in [-1.0, 1.0]:
			p.tubo(g * Vector3(s * 0.011, 0, 0) + Vector3(0, y - 0.026, 0), g * Vector3(s * 0.011, 0, 0) + Vector3(0, y + 0.026, 0), 0.0045, PezziShow.ferro(), 6)
			# (l'anello si chiude sopra e sotto, e passa dentro quello dopo)
			p.tubo(g * Vector3(-0.015, 0, 0) + Vector3(0, y + s * 0.026, 0), g * Vector3(0.015, 0, 0) + Vector3(0, y + s * 0.026, 0), 0.0045, PezziShow.ferro(), 6)
	p.tubo(Vector3(0, -0.002, 0), Vector3(0, -0.03, 0), 0.05, PezziShow.ottone(), 14)
	# il pomello che regge la campana
	p.tubo(Vector3(0, -CATENA + 0.035, 0), Vector3(0, -CATENA - 0.055, 0), 0.022, PezziShow.ottone(), 12)
	p.chiudi(_perno, "Catena")
	if _morta == null:
		_morta = LeiOblo.CAMPANA.duplicate() as ShaderMaterial
		_morta.resource_name = "campana_morta"
		_morta.set_shader_parameter(&"luce_canali", 0.0)
	var c := MeshInstance3D.new()
	c.name = "Campana"
	c.mesh = PezziDiLei.campana()
	c.material_override = _morta
	for k: StringName in [&"luce", &"cuore"]:
		c.set_instance_shader_parameter(k, 0.0)
	c.position.y = -CATENA
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_perno.add_child(c)
	var alta := c.mesh.get_aabb().size.y
	# le stecche che la tengono aperta: si vedono attraverso, come costole
	var g := PezziShow.new()
	var r := maxf(c.mesh.get_aabb().size.x, c.mesh.get_aabb().size.z) * 0.44
	for i in 14:
		var a := TAU * i / 14.0
		var prima := Vector3(0, -CATENA - 0.04, 0)
		for k in 6:
			var u := (k + 1.0) / 6.0
			var q := Vector3(cos(a) * r * sin(u * PI * 0.5), -CATENA - 0.04 - alta * 0.86 * (1.0 - cos(u * PI * 0.5)), sin(a) * r * sin(u * PI * 0.5))
			g.tubo(prima, q, 0.0075, PezziShow.colore("stecca", Color(0.17, 0.12, 0.12), 0.5), 5)
			prima = q
	g.chiudi(_perno, "Stecche")
	Nave.appendi(_perno, global_position, CATENA + alta)
