class_name ColazioneGiostra
extends ScenaGiostra
## La Colazione: un sole di cartone sale tirato da un filo, sei pupazzi intorno a una tavola da surf coi tazzini, la scimmia di
## vetroresina che annuisce. Poi i sei girano la testa, insieme, verso di te. La settima tazza, davanti alla sedia grande
## vuota, fuma: è ancora caldo.

var _telo: ShaderMaterial
var _sole: Node3D
var _scimmia: Node3D
var _fumo: ShaderMaterial
var _grande: Node3D
var _forza := 0.0
var _testa_giro := 0.0


func _init() -> void:
	name = "Colazione"
	tratto = &"Imbarco"
	angolo = 42.0
	s_da = 23.5
	s_ferma = 31.0
	durata = 8.0
	s_fino = 38.5


const POSTI := [[-1.15, -3.15, 0.10], [-0.38, -3.28, 0.0], [0.38, -3.28, 0.0], [1.15, -3.15, -0.10], [-1.85, -2.75, 0.9], [-1.95, -1.95, 1.5]]


func _metti() -> void:
	quinte(8.6, 4.2, 6.0)
	_telo = telo(7.4, 3.9, -6.0)
	_telo.set_shader_parameter(&"calda", Color(1.0, 0.70, 0.34))
	_telo.set_shader_parameter(&"bordo", Color(0.45, 0.16, 0.10))
	_telo.set_shader_parameter(&"energia", 0.75)
	ribalta([-2.4, -0.8, 0.8, 2.4])
	var tav := (load(DIR + "tavola_colazione.glb") as PackedScene).instantiate() as Node3D
	tav.name = "Tavola"
	tav.position = Vector3(0, 0, -2.35)
	add_child(tav)
	var h := [0.95, 0.82, 0.90, 1.0, 0.78, 0.88]
	for i in 6:
		var p := pupazzo(i, h[i])
		p.transform = Transform3D(Basis(Vector3.UP, POSTI[i][2]), Vector3(POSTI[i][0], 0, POSTI[i][1]))
		add_child(p)
	_sedia(Transform3D(Basis(Vector3.UP, -1.25), Vector3(2.05, 0, -2.2)))
	_grande = (load(DIR + "pupazzo_grande.glb") as PackedScene).instantiate() as Node3D
	_grande.name = "Grande"
	_grande.transform = Transform3D(Basis(Vector3.UP, -1.25), Vector3(2.05, 0, -2.2))
	_grande.visible = false
	add_child(_grande)
	_scimmia = (load("res://assets/fiume_lento/scimmia.glb") as PackedScene).instantiate() as Node3D
	_scimmia.name = "ScimmiaCuoca"
	_scimmia.transform = Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * 1.35), Vector3(-2.75, 0, -4.4))
	add_child(_scimmia)
	_sole = (load(DIR + "sole_cartone.glb") as PackedScene).instantiate() as Node3D
	_sole.name = "Sole"
	add_child(_sole)
	_sole.position = Vector3(0.5, -1.2, -4.9)
	_fumo = ShaderMaterial.new()
	_fumo.shader = load("res://shaders/fiume/filo_di_fumo.gdshader")
	_fumo.set_shader_parameter(&"rumore", _rumore())
	var f := MeshInstance3D.new()
	f.name = "Fumo"
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.55)
	f.mesh = q
	f.material_override = _fumo
	f.position = Vector3(1.02, 1.0, -2.28)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	faretto(Vector3(-1.8, 0.25, -0.35), Vector3(-0.4, 1.0, -2.8), Color(1.0, 0.62, 0.30), 2.6, 5.5, 42.0, true)
	faretto(Vector3(2.0, 0.25, -0.35), Vector3(1.2, 0.8, -2.6), Color(1.0, 0.58, 0.26), 1.7, 5.0, 38.0)
	faretto(Vector3(0.5, 3.6, -3.4), Vector3(0.5, 1.6, -4.9), Color(1.0, 0.75, 0.4), 2.4, 4.5, 50.0)


## La sedia da grande: quattro assi inchiodate, con una spalliera alta. Vuota.
func _sedia(xf: Transform3D) -> void:
	var n := Node3D.new()
	n.name = "SediaGrande"
	n.transform = xf
	add_child(n)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.20, 0.13)
	m.roughness = 0.85
	for d: Array in [[Vector3(0.52, 0.045, 0.50), Vector3(0, 0.50, 0)], [Vector3(0.05, 0.5, 0.05), Vector3(-0.22, 0.25, 0.21)],
			[Vector3(0.05, 0.5, 0.05), Vector3(0.22, 0.25, 0.21)], [Vector3(0.05, 1.25, 0.05), Vector3(-0.22, 0.625, -0.22)],
			[Vector3(0.05, 1.25, 0.05), Vector3(0.22, 0.625, -0.22)], [Vector3(0.50, 0.12, 0.028), Vector3(0, 1.14, -0.22)],
			[Vector3(0.50, 0.10, 0.028), Vector3(0, 0.86, -0.22)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = d[0]
		mi.mesh = b
		mi.position = d[1]
		mi.material_override = m
		n.add_child(mi)


func _vesti(g: int) -> void:
	_grande.visible = g >= 1
	_testa_giro = 1.0 if g >= 3 else 0.0
	for i in 6:
		_pupazzi[i].transform = Transform3D(Basis(Vector3.UP, POSTI[i][2]), Vector3(POSTI[i][0], 0, POSTI[i][1])) if g < 2 \
				else Transform3D(Basis(), Vector3((i - 2.5) * 0.85, 0, -0.95))
	_sole.position.y = -1.2


func _parte() -> void:
	_una_volta("clac", &"rele_clac")
	var tw := create_tween()
	tw.tween_method(_luce, 0.0, 1.0, 0.15)
	tw.tween_property(_sole, ^"position:y", 1.75, 3.4 if vestita == 0 else 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.suona(&"catena_tirata", to_global(Vector3(0.5, 3.0, -4.5)), -10.0, 1.5)


func _luce(k: float) -> void:
	_forza = k
	_telo.set_shader_parameter(&"forza", k)
	_fumo.set_shader_parameter(&"forza", k * 0.9)
	luci_a(k)


func _vive(delta: float) -> void:
	_scimmia.rotation.x = 0.07 * sin(t * 2.3)
	_sole.rotation.z = 0.05 * sin(t * 0.9)
	var gira := (ferma and t_ferma > 2.6) or vestita >= 2
	if gira and _testa_giro == 0.0:
		_una_volta("teste", &"nave_scricchiolio", Vector3(0, 1.0, -2.8), 2.0, 1.4)
	_testa_giro = move_toward(_testa_giro, 1.0 if gira else 0.0, delta / 0.55)
	var k := smoothstep(0.0, 1.0, _testa_giro)
	var c := fiume.ciambella() + Vector3.UP * 0.6
	for i in 6:
		var p := _pupazzi[i]
		var te := p.get_node(^"Testa") as Node3D
		var q := p.to_local(c) - te.position
		# (prima guardano la tavola, ognuno la sua tazza)
		var a_tavola := 0.25 * sin(i * 2.1)
		te.rotation.y = lerp_angle(a_tavola, atan2(q.x, q.z), k)
		te.rotation.x = lerpf(0.22, 0.0, k)


func _spegni() -> void:
	var tw := create_tween()
	tw.tween_method(_luce, _forza, 0.0, 0.06)
	_testa_giro = 0.0
