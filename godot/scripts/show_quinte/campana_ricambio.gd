class_name CampanaRicambio
extends Node3D
## La sua campana di ricambio, appesa a una catena e accesa da dentro: il lampadario del camerino. Pende con la nave, e le
## nervature girano sui muri. L'origine è l'attacco al soffitto.

const CATENA := 0.62
var _luce: OmniLight3D
var _perno: Node3D
var _t := 0.0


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
	p.tubo(Vector3(0, -0.002, 0), Vector3(0, -0.03, 0), 0.05, PezziShow.ottone(), 14)
	# il pomello che regge la campana
	p.tubo(Vector3(0, -CATENA + 0.035, 0), Vector3(0, -CATENA - 0.055, 0), 0.022, PezziShow.ottone(), 12)
	p.chiudi(_perno, "Catena")
	var c := MeshInstance3D.new()
	c.name = "Campana"
	c.mesh = PezziDiLei.campana()
	c.material_override = LeiOblo.CAMPANA
	c.position.y = -CATENA
	# (la campana trasparente fa ombra lo stesso: sono le sue nervature sui muri)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_perno.add_child(c)
	var alta := c.mesh.get_aabb().size.y
	# una gabbia di stecche dentro la stoffa: fa le nervature d'ombra
	var g := PezziShow.new()
	var r := maxf(c.mesh.get_aabb().size.x, c.mesh.get_aabb().size.z) * 0.44
	for i in 14:
		var a := TAU * i / 14.0
		var prima := Vector3(0, -CATENA - 0.04, 0)
		for k in 6:
			var u := (k + 1.0) / 6.0
			var q := Vector3(cos(a) * r * sin(u * PI * 0.5), -CATENA - 0.04 - alta * 0.86 * (1.0 - cos(u * PI * 0.5)), sin(a) * r * sin(u * PI * 0.5))
			g.tubo(prima, q, 0.0075, PezziShow.colore("stecca", Color(0.45, 0.10, 0.24), 0.5), 5)
			prima = q
	g.chiudi(_perno, "Stecche")
	_luce = OmniLight3D.new()
	_luce.name = "Luce"
	_luce.light_color = Color(1.0, 0.50, 0.68)
	_luce.light_energy = 2.3
	_luce.omni_range = 7.0
	_luce.omni_attenuation = 1.15
	_luce.light_size = 0.02
	_luce.shadow_enabled = true
	_luce.shadow_bias = 0.03
	_luce.position.y = -CATENA - alta * 0.62
	_luce.set_meta(&"risveglio_ignora", true)
	_perno.add_child(_luce)
	Nave.appendi(_perno, global_position, CATENA + alta)


func _process(delta: float) -> void:
	_t += delta
	_luce.light_energy = 2.3 * (0.93 + 0.07 * sin(_t * 1.7))
