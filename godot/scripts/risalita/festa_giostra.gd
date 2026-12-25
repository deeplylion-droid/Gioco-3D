class_name FestaGiostra
extends ScenaGiostra
## La Festa: una pedana che gira davanti a un telo di lenzuoli acceso da dietro. Sette sagome nere col cappellino, una troppo in
## alto. Il carillon si ferma, si fermano. Clac, buio. Clac: sei. Il settimo cappellino galleggia verso di te.
## È l'unica volta in cui il giallo caldo, che vuol dire riparo, tradisce.

const RAGGIO := 1.45
const PEDANA_Z := -3.1
var _pedana: Node3D
var _telo: ShaderMaterial
var _lui: Node3D
var _cappello_lui: Node3D
var _cappello_acqua: Node3D
var _grande: Node3D
var _cappelli: Array[Node3D] = []
var _gira := 0.0
var _forza := 0.0
var _carillon: Node
var _galla := 0.0


func _init() -> void:
	name = "Festa"


func _metti() -> void:
	quinte(8.6, 4.2, 6.0)
	_telo = telo(7.4, 3.9, -6.0)
	ribalta([-2.6, -0.9, 0.9, 2.6])
	_pedana = Node3D.new()
	_pedana.name = "Pedana"
	_pedana.position = Vector3(0, 0, PEDANA_Z)
	add_child(_pedana)
	var disco := MeshInstance3D.new()
	disco.name = "Disco"
	var c := CylinderMesh.new()
	c.top_radius = 1.95
	c.bottom_radius = 2.0
	c.height = 0.22
	c.radial_segments = 40
	disco.mesh = c
	disco.position.y = 0.11
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.32, 0.10, 0.07)
	legno.roughness = 0.75
	disco.material_override = legno
	_pedana.add_child(disco)
	var h := [0.98, 0.84, 0.92, 1.05, 0.78, 0.90]
	for i in 6:
		var a := TAU * i / 7.0
		var p := pupazzo(i, h[i])
		p.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * RAGGIO, 0.22, cos(a) * RAGGIO))
		_pedana.add_child(p)
		var ca := _cappello(0.105, 0.24, i)
		ca.position.y = 0.262
		ca.rotation.z = 0.12 * sin(i * 2.7)
		p.get_node(^"Testa").add_child(ca)
		_cappelli.append(ca)
	# il settimo posto: lui. Il modello dello squalo in piedi, tutto nero: si vede solo contro il telo
	var a7 := TAU * 6.0 / 7.0
	_lui = Node3D.new()
	_lui.name = "Settimo"
	_lui.transform = Transform3D(Basis(Vector3.UP, a7).scaled(Vector3.ONE * 1.12), Vector3(sin(a7) * RAGGIO, 0.22, cos(a7) * RAGGIO))
	_pedana.add_child(_lui)
	_sagoma_di_lui()
	_grande = (load(DIR + "pupazzo_grande.glb") as PackedScene).instantiate() as Node3D
	_grande.name = "Grande"
	_grande.transform = _lui.transform
	_grande.visible = false
	_pedana.add_child(_grande)
	_cappello_acqua = _cappello(0.11, 0.25, 6)
	_cappello_acqua.name = "CappelloNellAcqua"
	_cappello_acqua.visible = false
	add_child(_cappello_acqua)
	# un filo di luce calda da dietro, radente, che disegna i bordi; niente da davanti
	faretto(Vector3(0, 3.4, -5.6), Vector3(0, 0.0, -1.6), Color(1.0, 0.55, 0.22), 2.2, 8.5, 52.0, true)


## La sagoma dello squalo in piedi: il modello col rig fermato in una posa (SAGOMA_T della scena del risveglio), nero.
const SAGOMA_T := 8.8
const SOPRA_LA_TESTA := 0.36


func _sagoma_di_lui() -> void:
	var m := (load(SqualoFiume.MODELLO_RIG) as PackedScene).instantiate() as Node3D
	m.name = "Sagoma"
	m.position = Vector3(-0.25, 0.0, 0.05)
	_lui.add_child(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.play(&"risveglio")
		ap.seek(SAGOMA_T, true)
		ap.pause()
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.012, 0.01, 0.012)
	nero.roughness = 1.0
	nero.metallic_specular = 0.0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = nero
	_cappello_lui = _cappello(0.13, 0.30, 6)
	_cappello_lui.name = "CappelloDiLui"
	_pedana.add_child(_cappello_lui)
	# (il cappellino sta sulla sua testa, dovunque la posa la metta)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var testa_osso := sk.get_bone_global_pose(sk.find_bone("testa")).origin
	var xf := Transform3D()
	var q: Node = sk
	while q != _lui:
		xf = (q as Node3D).transform * xf
		q = q.get_parent()
	_cappello_lui.position = _lui.transform * (xf * testa_osso) + Vector3.UP * SOPRA_LA_TESTA
	_cappello_lui.rotation = Vector3(0.0, 0.0, 0.2)


## Un cappellino da festa: un cono di cartoncino con l'elastico e il pompon.
func _cappello(r: float, alto: float, i: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Cappellino"
	var co := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = r
	c.height = alto
	c.radial_segments = 16
	c.rings = 0
	co.mesh = c
	co.position.y = alto * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = [Color(0.75, 0.62, 0.12), Color(0.70, 0.15, 0.2), Color(0.15, 0.45, 0.55), Color(0.7, 0.35, 0.1), Color(0.4, 0.2, 0.5),
			Color(0.2, 0.5, 0.25), Color(0.72, 0.66, 0.55)][i % 7]
	m.roughness = 0.7
	co.material_override = m
	n.add_child(co)
	var po := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = 0.028
	sf.height = 0.056
	sf.radial_segments = 10
	sf.rings = 5
	po.mesh = sf
	po.material_override = m
	po.position.y = alto
	n.add_child(po)
	return n


func _vesti(g: int) -> void:
	_grande.visible = g >= 1
	_lui.visible = g == 0
	_cappello_acqua.visible = false
	_cappello_lui.visible = g == 0
	_pedana.rotation.y = 0.0
	for i in _pupazzi.size():
		var p := _pupazzi[i]
		var a := TAU * i / 7.0
		if g < 2:
			p.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * RAGGIO, 0.22, cos(a) * RAGGIO))
		else:
			# scesi dalla pedana, in fila sull'orlo dell'acqua, girati verso di te
			var x := (i - 2.5) * 0.85
			p.transform = _pedana.transform.affine_inverse() * Transform3D(Basis(Vector3.UP, -0.05 * x), Vector3(x, 0.0, -0.95 - 0.12 * absf(x)))


func _parte() -> void:
	_gira = 0.9 if vestita < 2 else 0.0
	_una_volta("clac", &"rele_clac")
	if vestita == 0:
		_lui.visible = true
		_carillon = Audio.suona(&"carillon_festa", to_global(Vector3(0, 1.0, PEDANA_Z)), 2.0)
	_accendi(1.0, 0.12)


func _accendi(quanto: float, secondi: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_forza = k
		_telo.set_shader_parameter(&"forza", k)
		luci_a(k), _forza, quanto, secondi)


func _fermata(inizio: bool) -> void:
	if not inizio:
		_accendi(0.0, 0.05)


## Il carillon dura 7,7 s: quando si ferma lui, si ferma tutto. Poi clac, buio, clac.
const T_FERMO := 7.7


func _vive(delta: float) -> void:
	if vestita == 0:
		if t > T_FERMO:
			_gira = 0.0
		if t > T_FERMO + 1.5:
			if _una_volta("buio", &"rele_clac", Vector3(0, 1, -4)) or not _suonati.has("spento"):
				if not _suonati.has("spento"):
					_suonati["spento"] = true
					_accendi(0.0, 0.03)
		if t > T_FERMO + 2.7 and not _suonati.has("sei"):
			_suonati["sei"] = true
			_lui.visible = false
			_cappello_acqua.visible = true
			_galla = 0.0
			Audio.suona(&"rele_clac", to_global(Vector3(0, 1, -4)), 0.0, 0.94)
			Audio.suona(&"goccia_acqua", to_global(Vector3(0, 0, 0.6)), 4.0, 0.7)
			_accendi(1.0, 0.05)
	_pedana.rotation.y += _gira * delta
	_cappello_lui.visible = _lui.visible
	if _cappello_acqua.visible:
		# galleggia rovesciato su un fianco, e viene verso di te
		_galla = minf(_galla + delta * 0.20, 1.0)
		var c := to_local(fiume.ciambella())
		var da := Vector3(1.0, F.ACQUA + 0.05, 0.45)
		var a := Vector3(c.x + 0.25, F.ACQUA + 0.05, c.z - 0.95)
		_cappello_acqua.position = da.lerp(a, smoothstep(0.0, 1.0, _galla)) + Vector3.UP * 0.012 * sin(t * 1.7)
		_cappello_acqua.rotation = Vector3(1.25, 0.8 + t * 0.12, 0.1 * sin(t * 1.3))
		casa.acqua.corpo(FiumeAcqua.Massa.QUARTO, _cappello_acqua.global_position, 0.22, 0.012, -global_basis.z * -1.0, 0.15)


func _spegni() -> void:
	_accendi(0.0, 0.05)
	_cappello_acqua.visible = false
	casa.acqua.corpo(FiumeAcqua.Massa.QUARTO, Vector3.ZERO, 0.0, 0.0)
	if _carillon and is_instance_valid(_carillon):
		Audio.dissolvi(_carillon, 0.3)
