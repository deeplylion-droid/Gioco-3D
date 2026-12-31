class_name MastelloTorre
extends WaterTank
## L'ultimo respiro prima della corsa (25 dicembre): sulla pedana a -12 qualcuno ha messo il secchio gigante dell'acquapark sotto un filo
## d'acqua. È la pioggia della lanterna che filtra dal grigliato in cima, dodici metri più su. I due salti col getto non stanno in una
## tanica (circa 18 l l'uno, misura di meccaniche): qui si riempie, col gesto di sempre, e non finisce. La conta parte dopo, sullo scivolo.
## Il secchio è l'arredo che c'è già in fondo alla torre (TorreProp), a metà grandezza. Lo crea SalaTorre ([member SalaTorre.mastello]).

## Il centro del fondo (spazio della torre): l'angolo della pedana, di fianco alla strada fra dove si atterra e l'imbocco dopo.
const POSTO := Vector3(27.70, -12.0, -18.45)
const SCALA := 0.5
const PELO := 0.67
## Da dove cade il filo: sotto il grigliato della pedana a 0.
const DA := -0.04
const FREDDO := Color(0.42, 0.62, 0.78)
var _suono: AudioLoop


static func crea(torre: SalaTorre) -> MastelloTorre:
	var modello := torre.get_node_or_null(^"TorreProp/prop_secchio_gigante_1") as Node3D
	var m := modello as MeshInstance3D
	if m == null and modello:
		var figli := modello.find_children("*", "MeshInstance3D", true, false)
		m = figli[0] as MeshInstance3D if not figli.is_empty() else null
	if m == null:
		push_warning("MastelloTorre: il secchio gigante non c'è")
		return null
	var t := MastelloTorre.new()
	t.name = "Mastello"
	t.build_walls = false
	t.wave_amplitude = 0.0
	t.inner_size = Vector3(0.40, 0.72, 0.40)
	t.capacity_liters = 60.0
	t.fill = PELO / 0.72
	t.max_fill = PELO / 0.72
	t.min_fill = PELO / 0.72 - 0.02
	# (il pelo che si vede è il disco qui sotto: quello della vasca è quadrato)
	var niente := SalaTorre._materiale_gocce()
	niente.albedo_color.a = 0.0
	t.water_material = niente
	torre.add_child(t)
	t.position = POSTO
	t._veste(m)
	return t


func _veste(m: MeshInstance3D) -> void:
	var secchio := MeshInstance3D.new()
	secchio.name = "Secchio"
	secchio.mesh = m.mesh
	for s in m.get_surface_override_material_count():
		secchio.set_surface_override_material(s, m.get_surface_override_material(s))
	# (il grigliato che si vede sta un centimetro sotto quello che regge)
	secchio.transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * SCALA), Vector3.DOWN * 0.01)
	add_child(secchio)
	var pelo := MeshInstance3D.new()
	pelo.name = "Pelo"
	var d := CylinderMesh.new()
	d.top_radius = 0.315
	d.bottom_radius = 0.315
	d.height = 0.004
	d.radial_segments = 28
	d.rings = 0
	pelo.mesh = d
	# (scuro ma lucido, con un filo di freddo suo: lì la lanterna non arriva, e l'acqua nera non si leggeva come acqua)
	var acqua := SalaTorre._emissivo(Color(0.09, 0.16, 0.21), 0.55)
	acqua.roughness = 0.04
	pelo.material_override = acqua
	pelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pelo.position.y = PELO
	add_child(pelo)
	# (il corpo è figlio della vasca: aspira anche chi punta il fianco del secchio)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.36
	cil.height = 0.78
	cs.shape = cil
	cs.position.y = 0.39
	corpo.add_child(cs)
	add_child(corpo)
	var freddo := SalaTorre._emissivo(FREDDO, 0.55)
	# il filo: gocce allungate, tante che da vicino è un filo e da lontano una riga che trema
	var alto := DA - (POSTO.y + PELO)
	add_child(_gocce("Filo", freddo, 110, sqrt(2.0 * alto / 9.8), Vector3(0.0, POSTO.y * -1.0 + DA, 0.0), Vector3(0.012, 0.0, 0.012), Vector2(0.007, 0.34), 0.0, 0.0))
	add_child(_gocce("Schizzi", freddo, 26, 0.32, Vector3(0.0, PELO + 0.01, 0.0), Vector3(0.03, 0.0, 0.03), Vector2(0.006, 0.02), 1.0, 1.7))


func _gocce(nome: String, mat: Material, quante: int, vita: float, dove: Vector3, largo: Vector3, misura: Vector2, da: float, a: float) -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.name = nome
	var sf := SphereMesh.new()
	sf.radius = misura.x
	sf.height = misura.y
	sf.radial_segments = 6
	sf.rings = 3
	g.mesh = sf
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.amount = quante
	g.lifetime = vita
	g.preprocess = vita
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = largo
	g.direction = Vector3.UP if da > 0.0 else Vector3.DOWN
	g.spread = 38.0 if da > 0.0 else 0.0
	g.initial_velocity_min = da
	g.initial_velocity_max = a
	g.gravity = Vector3(0, -9.8, 0)
	g.position = dove
	return g


func _process(_delta: float) -> void:
	if _suono == null and Engine.get_process_frames() % 20 == 0:
		_suono = Audio.crea_loop(&"acqua_griglia_loop", self)
	if _suono:
		_suono.volume = 0.45 if is_visible_in_tree() else 0.0
