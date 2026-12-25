class_name BagnettoGiostra
extends ScenaGiostra
## Il Bagnetto: Jilly fatta dai bambini, cupola d'ombrello trasparente, tentacoli di tubi di gomma, un occhio di pallone. Versa
## acqua in testa a uno di loro, tre colpetti, poi gli tira su l'asciugamano: è il gesto che lei farà a te, nella Galleria. E
## intanto, dalla parte dove non guardi, qualcosa si appoggia alla ciambella.

var _telo: ShaderMaterial
var _jilly: Node3D
var _bimbo: Node3D
var _acqua: ShaderMaterial
var _spugna: MeshInstance3D
var _grande: Node3D
var _forza := 0.0


func _init() -> void:
	name = "Bagnetto"
	tratto = &"Giusto1"
	angolo = 133.0
	s_da = 11.0
	s_ferma = 18.0
	durata = 5.0
	s_fino = 25.0


const POSTI := [[-2.15, -2.5, 1.0], [-1.55, -3.4, 0.7], [0, 0, 0], [1.50, -3.6, -0.5], [2.05, -2.9, -0.9], [2.30, -2.0, -1.2]]


func _metti() -> void:
	quinte(8.6, 4.2, 6.0)
	_telo = telo(7.4, 3.9, -6.0)
	_telo.set_shader_parameter(&"calda", Color(0.55, 0.78, 0.85))
	_telo.set_shader_parameter(&"bordo", Color(0.10, 0.18, 0.30))
	_telo.set_shader_parameter(&"energia", 0.9)
	ribalta([-2.2, 0.0, 2.2])
	var va := (load(DIR + "piscinetta.glb") as PackedScene).instantiate() as Node3D
	va.name = "Piscinetta"
	va.position = Vector3(0, 0, -2.1)
	add_child(va)
	var h := [0.88, 0.80, 0.84, 0.95, 0.76, 0.86]
	for i in 6:
		var p := pupazzo(i, h[i], -1.0 if i == 2 else 1.0)
		add_child(p)
		if i == 2:
			_bimbo = p
	_jilly = Node3D.new()
	_jilly.name = "JillyDiOmbrelli"
	_jilly.position = Vector3(0.42, 0, -3.15)
	add_child(_jilly)
	var j := (load(DIR + "jilly_ombrelli.glb") as PackedScene).instantiate() as Node3D
	j.name = "Corpo"
	j.scale = Vector3.ONE * 1.12
	_jilly.add_child(j)
	_occhio(Vector3(0, 1.62, 0.44))
	_acqua = ShaderMaterial.new()
	_acqua.shader = load("res://shaders/fiume/filo_di_fumo.gdshader")
	_acqua.set_shader_parameter(&"rumore", _rumore())
	_acqua.set_shader_parameter(&"verso", 2.6)
	_acqua.set_shader_parameter(&"colore", Color(0.42, 0.55, 0.62))
	var f := MeshInstance3D.new()
	f.name = "FiloDAcqua"
	var q := QuadMesh.new()
	q.size = Vector2(0.10, 0.42)
	f.mesh = q
	f.material_override = _acqua
	f.position = Vector3(0.05, 1.42, -2.12)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	var s := (load(DIR + "asciugamano.glb") as PackedScene).instantiate() as Node3D
	s.name = "Spugna"
	s.transform = Transform3D(Basis(Vector3.RIGHT, -1.25).scaled(Vector3(0.75, 0.75, 0.75)), Vector3(0, 0.60, -1.66))
	add_child(s)
	_spugna = s.find_children("*", "MeshInstance3D", true, false)[0]
	_grande = (load(DIR + "pupazzo_grande.glb") as PackedScene).instantiate() as Node3D
	_grande.name = "Grande"
	_grande.transform = Transform3D(Basis(Vector3.UP, 1.2), Vector3(-2.85, 0, -2.0))
	_grande.visible = false
	add_child(_grande)
	faretto(Vector3(-0.4, 0.25, -0.35), Vector3(0.1, 1.2, -2.8), Color(1.0, 0.74, 0.46), 2.6, 5.5, 44.0, true)
	faretto(Vector3(0.2, 3.7, -4.6), Vector3(0.1, 1.0, -2.6), Color(0.55, 0.85, 1.0), 3.2, 5.0, 50.0)


## L'occhio di Jilly: un pallone da spiaggia bianco con l'iride dipinta.
func _occhio(dove: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.name = "OcchioDiPallone"
	var s := SphereMesh.new()
	s.radius = 0.19
	s.height = 0.38
	s.radial_segments = 32
	s.rings = 16
	m.mesh = s
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/fiume/pallone_occhio.gdshader")
	m.material_override = mt
	m.position = dove
	m.rotation.x = 0.22        # guarda in giù, chi sta nella vasca
	_jilly.add_child(m)


func _vesti(g: int) -> void:
	_grande.visible = g >= 1
	for i in 6:
		if i == 2:
			_pupazzi[i].transform = Transform3D(Basis(), Vector3(0, -0.12, -2.15))
		elif g < 2:
			_pupazzi[i].transform = Transform3D(Basis(Vector3.UP, POSTI[i][2]), Vector3(POSTI[i][0], 0, POSTI[i][1]))
		else:
			_pupazzi[i].transform = Transform3D(Basis(), Vector3((i - 2.5) * 1.0, 0, -0.95))
	_telo_su(0.0)


func _parte() -> void:
	_una_volta("clac", &"rele_clac")
	var tw := create_tween()
	tw.tween_method(_luce, 0.0, 1.0, 0.15)


func _luce(k: float) -> void:
	_forza = k
	_telo.set_shader_parameter(&"forza", k)
	luci_a(k)


func _telo_su(k: float) -> void:
	var i := _spugna.find_blend_shape_by_name("su")
	if i >= 0:
		_spugna.set_blend_shape_value(i, k)
	_spugna.visible = k > 0.001


## Versa, tre colpetti sulla testa, poi l'asciugamano: tutto in sei secondi, metà arrivando e metà nella sosta breve.
func _vive(_delta: float) -> void:
	var q := t if vestita == 0 else fmod(t, 10.0)
	var versa := smoothstep(0.2, 0.9, q) * (1.0 - smoothstep(2.0, 2.4, q))
	_acqua.set_shader_parameter(&"forza", versa * _forza)
	if versa > 0.5:
		_una_volta("versa", &"zaino_gocce", Vector3(0, 1.2, -2.1), 4.0, 0.9)
	var colpi := 0.0
	if q > 2.6 and q < 4.25:
		var k := fmod(q - 2.6, 0.55) / 0.55
		colpi = sin(minf(k * 2.0, 1.0) * PI)
		_una_volta("tre", &"tre_colpetti", Vector3(0, 1.2, -2.1), 4.0, 1.1)
	_jilly.rotation = Vector3(0.10 * versa + 0.13 * colpi, 0.05 * sin(t * 0.8), 0.03 * sin(t * 1.1))
	_jilly.position.y = -0.05 * colpi
	(_bimbo.get_node(^"Testa") as Node3D).rotation.x = 0.10 * versa + 0.14 * colpi
	var su := smoothstep(4.5, 6.0, q)
	_telo_su(su)
	if su > 0.02:
		_una_volta("spugna", &"asciugamano", Vector3(0, 0.8, -2.0), 6.0)
	var c := fiume.ciambella() + Vector3.UP * 0.6
	for i in 6:
		if i == 2:
			continue
		var p := _pupazzi[i]
		var te := p.get_node(^"Testa") as Node3D
		var d := p.to_local(c if vestita >= 2 else to_global(Vector3(0, 1.2, -2.2))) - te.position
		te.rotation.y = atan2(d.x, d.z)


func _spegni() -> void:
	var tw := create_tween()
	tw.tween_method(_luce, _forza, 0.0, 0.06)
	_acqua.set_shader_parameter(&"forza", 0.0)
