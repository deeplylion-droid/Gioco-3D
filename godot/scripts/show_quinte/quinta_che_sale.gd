class_name QuintaCheSale
extends Node3D
## La porta fra il teatro d'ombre e la vasca dello show, in cima alla scala: una quinta di legno nero, con dipinta un'onda
## chiara, che sale tirata da due corde quando arrivi. Finché la vasca non è pronta (AttesaZone &"vasca_show") resta giù:
## di là non c'è ancora il pavimento.
## Il nodo sta in terra, in mezzo al vano; il muro è verso -Z.

const ZONA := &"vasca_show"
const LARGA := 1.44
const ALTA := 2.27
const SALE := 2.22
const VELOCITA := 1.5

var _anta: AnimatableBody3D
var _corde: Array[MeshInstance3D] = []
var _su := 0.0
var _alto := 0.0


## [param soffitto]: quanto è alto il soffitto sopra il pavimento del vano (le corde salgono fin lì).
func costruisci(soffitto: float) -> void:
	_alto = soffitto
	var g := PezziShow.new()
	for s: float in [-1.0, 1.0]:
		g.box(Vector3(0.05, ALTA + SALE + 0.05, 0.075), Vector3(s * (LARGA * 0.5 + 0.03), (ALTA + SALE + 0.05) * 0.5, 0.0375), PezziShow.ferro(), &"")
	g.box(Vector3(LARGA + 0.11, 0.06, 0.075), Vector3(0, ALTA + SALE + 0.08, 0.0375), PezziShow.ferro(), &"")
	g.chiudi(self, "Guide", false)
	_anta = AnimatableBody3D.new()
	_anta.name = "Anta"
	_anta.collision_layer = Layers.WORLD
	_anta.collision_mask = 0
	_anta.set_meta(&"surface", &"legno")
	add_child(_anta)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(LARGA, ALTA, 0.06)
	f.shape = b
	f.position = Vector3(0, ALTA * 0.5, 0.035)
	_anta.add_child(f)
	var p := PezziShow.new()
	p.box(Vector3(LARGA, ALTA - 0.002, 0.03), Vector3(0, ALTA * 0.5 + 0.001, 0.025), PezziShow.assi_nere(), &"")
	for y: float in [0.06, ALTA * 0.5, ALTA - 0.06]:
		p.box(Vector3(LARGA, 0.10, 0.02), Vector3(0, y, 0.05), PezziShow.assi(), &"")
	# l'onda: tre creste di assicelle chiare
	for i in 13:
		var x := lerpf(-0.62, 0.62, i / 12.0)
		var h := 0.16 + 0.11 * sin(i * TAU / 4.0)
		p.box(Vector3(0.098, h, 0.012), Vector3(x, 0.115 + h * 0.5, 0.046), PezziShow.assi_calpestate(), &"")
	for s: float in [-1.0, 1.0]:
		p.tubo(Vector3(s * 0.45, ALTA - 0.03, 0.035), Vector3(s * 0.45, ALTA + 0.03, 0.035), 0.018, PezziShow.ferro(), 8)
	p.chiudi(_anta, "Quinta")
	var corda := PezziShow.colore("cima", Color(0.52, 0.42, 0.27), 0.95)
	for s: float in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		m.name = "Corda"
		var c := CylinderMesh.new()
		c.top_radius = 0.009
		c.bottom_radius = 0.009
		c.radial_segments = 6
		c.rings = 1
		c.height = 1.0
		m.mesh = c
		m.material_override = corda
		m.position = Vector3(s * 0.45, 0, 0.035)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_corde.append(m)
	_lampada()
	_tira()


## La lampadina di servizio accanto al vano, nella sua gabbietta: dal buio dietro il telo si vede dove si va.
func _lampada() -> void:
	var n := Node3D.new()
	n.name = "LampadaServizio"
	n.position = Vector3(-1.06, 2.02, 0.0)
	add_child(n)
	var p := PezziShow.new()
	p.box(Vector3(0.11, 0.15, 0.03), Vector3(0, 0, 0.015), PezziShow.ferro(), &"")
	p.tubo(Vector3(0, 0, 0.03), Vector3(0, 0, 0.055), 0.024, PezziShow.ottone(), 10)
	p.sfera(Vector3(0, 0, 0.088), 0.034, PezziShow.colore("bulbo_servizio", Color(1.0, 0.66, 0.34), 0.2, 0.0, 3.0))
	for k in 6:
		var a := TAU * k / 6.0
		var q := Vector3(cos(a) * 0.05, sin(a) * 0.05, 0.03)
		p.tubo(q, Vector3(q.x, q.y, 0.115), 0.0022, PezziShow.ferro(), 4)
		p.tubo(Vector3(q.x, q.y, 0.115), Vector3(0, 0, 0.142), 0.0022, PezziShow.ferro(), 4)
	p.tubo(Vector3(0, 0.075, 0.012), Vector3(0, _alto, 0.012), 0.008, PezziShow.nero(), 6)
	p.chiudi(n, "Lampada", false)
	var l := OmniLight3D.new()
	l.name = "Luce"
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 3.2
	l.omni_range = 5.5
	l.omni_attenuation = 1.2
	# (un metro davanti al muro: a filo la luce strisciava e la quinta restava nera)
	l.position = Vector3(0.25, 0.1, 0.95)
	# (sta dietro il telo: non deve trasparire dalla stoffa)
	l.light_cull_mask = 0xFFFFF & ~TeloOmbre.STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	l.set_meta(&"risveglio_ignora", true)
	n.add_child(l)


func _tira() -> void:
	_anta.position.y = _su
	var da := ALTA + 0.02 + _su
	for m in _corde:
		m.scale.y = maxf(_alto - da, 0.01)
		m.position.y = (_alto + da) * 0.5


func _physics_process(delta: float) -> void:
	if _anta == null:
		return
	var p := GameState.player
	var aperta := false
	if p and is_instance_valid(p):
		var d := p.global_position - global_position
		if Vector2(d.x, d.z).length() < 3.6 and absf(d.y) < 1.9:
			aperta = AttesaZone.passaggio_aperto(ZONA)
			if not aperta and Vector2(d.x, d.z).length() < 1.8:
				AttesaZone.attendi(ZONA)
		elif _su > 0.0 and Vector2(d.x, d.z).length() < 5.0:
			aperta = AttesaZone.e_pronta(ZONA)
	var voluto := SALE if aperta else 0.0
	if is_equal_approx(_su, voluto):
		return
	if _su == 0.0:
		SuoniShow.suona(self, "nodo_cede", global_position + Vector3.UP * 2.0, -4.0, 0.8)
	_su = move_toward(_su, voluto, delta * VELOCITA)
	_tira()
