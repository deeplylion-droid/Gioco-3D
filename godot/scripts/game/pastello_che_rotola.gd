class_name PastelloCheRotola
extends Node3D
## Dopo dieci minuti di pausa riprendi, e un pastello che prima non c'era ti rotola fra i piedi (interfaccia, sezione 4). È per
## chi gioca tutto in una sera e le lune non le vedrà. Una volta per partita. Resta lì per terra.

const DOPO := 600.0
const LUNGO := 0.085
const RAGGIO := 0.0055
const STRADA := 1.15
const TEMPO := 2.4

var _da: Vector3
var _verso: Vector3
var _t := 0.0


## Lo fa rotolare da davanti verso i piedi di [param g]. Null se per terra non c'è posto (scale, acqua, oggetti).
static func rotola(g: Player) -> PastelloCheRotola:
	if g == null or not g.is_inside_tree() or not g.is_on_floor():
		return null
	var spazio := g.get_world_3d().direct_space_state
	var avanti := -Basis(Vector3.UP, g.yaw).z
	for a: float in [0.45, -0.45, 1.1, -1.1]:
		var fuori := avanti.rotated(Vector3.UP, a)
		var fine := g.global_position + fuori * 0.42
		var piano := true
		for k in 5:
			var q := fine + fuori * STRADA * k / 4.0
			var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.4, q + Vector3.DOWN * 0.2,
					Layers.WORLD | Layers.PROPS | Layers.WATER_VOLUMES, [g.get_rid()]))
			if h.is_empty() or h.normal.y < 0.995 or absf(h.position.y - g.global_position.y) > 0.03:
				piano = false
				break
		if not piano:
			continue
		var p := PastelloCheRotola.new()
		p.name = "PastelloCheRotola"
		p._da = fine + fuori * STRADA
		p._verso = -fuori
		g.get_tree().current_scene.add_child(p)
		var terra := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(fine + Vector3.UP * 0.4, fine + Vector3.DOWN * 0.2, Layers.WORLD | Layers.PROPS, [g.get_rid()]))
		p._da.y = (terra.position.y if terra else g.global_position.y) + RAGGIO
		p.global_transform = Transform3D(Basis(Vector3.UP.cross(p._verso), Vector3.UP, -p._verso), p._da)
		Audio.suona(&"pastello_rotola", p)
		return p
	return null


func _ready() -> void:
	var cera := StandardMaterial3D.new()
	cera.albedo_color = TreMani.TURCHESE
	cera.roughness = 0.55
	var carta := StandardMaterial3D.new()
	carta.albedo_color = Color(0.72, 0.68, 0.58)
	carta.roughness = 0.9
	# (sei facce: così si vede che gira)
	for d in [[RAGGIO, RAGGIO, LUNGO * 0.62, -LUNGO * 0.08, carta, 6], [RAGGIO * 0.96, RAGGIO * 0.96, LUNGO * 0.86, 0.0, cera, 6],
			[RAGGIO * 0.96, RAGGIO * 0.35, LUNGO * 0.13, LUNGO * 0.495, cera, 8]]:
		var c := CylinderMesh.new()
		c.bottom_radius = d[0]
		c.top_radius = d[1]
		c.height = d[2]
		c.radial_segments = d[5]
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = d[4]
		m.rotation_degrees.z = -90.0
		m.position.x = d[3]
		m.visibility_range_end = 9.0
		add_child(m)


func _process(delta: float) -> void:
	_t = minf(_t + delta / TEMPO, 1.0)
	# (rotola forte, rallenta, e all'ultimo torna indietro di un dito)
	var k := 1.0 - pow(1.0 - _t, 2.4) + 0.012 * sin(clampf((_t - 0.9) / 0.1, 0.0, 1.0) * PI)
	global_position = _da + _verso * STRADA * k
	basis = Basis(Vector3.UP.cross(_verso), Vector3.UP, -_verso) * Basis(Vector3.RIGHT, -STRADA * k / RAGGIO)
	if _t >= 1.0:
		set_process(false)
