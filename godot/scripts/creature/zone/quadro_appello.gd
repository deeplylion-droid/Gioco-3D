class_name QuadroAppello
extends Node3D
## L'appello della stazione (racconto, 11): sul muro un quadro di lamiera smaltata con una scialuppa e otto tondini, coi contrassegni. Quando torna la
## corrente ([method corrente], 3 s) si accendono otto lucine: sette rosse, una verde. La balena. Uno, una volta, è partito.
## Rosse e verde si distinguono anche senza colori: la verde è piena e più grande, le rosse sono un anello. Origine al centro, faccia verso +Z,
## il dorso sul muro. Nessuna luce vera: solo emissione. L'interruttore lo fa la zona.

signal acceso
signal spento

const CARTELLA := "res://assets/racconto/"
const LARGO := 1.6
const ALTO := 0.9
const SPESSO := 0.018

@export var secondi := 3.0

var e_acceso := false
var _luci: Array[StandardMaterial3D] = []
var _t := 0.0


func _ready() -> void:
	var fronte := StandardMaterial3D.new()
	fronte.albedo_texture = load(CARTELLA + "quadro_appello.jpg")
	fronte.roughness_texture = load(CARTELLA + "quadro_appello_ruvido.png")
	fronte.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	fronte.metallic_specular = 0.55
	var q := QuadMesh.new()
	q.size = Vector2(LARGO, ALTO)
	_mesh(q, fronte, Vector3(0, 0, SPESSO + 0.001), "Smalto")
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.07, 0.10, 0.12)
	ferro.roughness = 0.5
	var b := BoxMesh.new()
	b.size = Vector3(LARGO, ALTO, SPESSO)
	_mesh(b, ferro, Vector3(0, 0, SPESSO * 0.5), "Lamiera")
	var ottone := StandardMaterial3D.new()
	ottone.albedo_color = Color(0.42, 0.32, 0.16)
	ottone.metallic = 0.9
	ottone.roughness = 0.45
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var vite := CylinderMesh.new()
			vite.top_radius = 0.009
			vite.bottom_radius = 0.011
			vite.height = 0.007
			vite.radial_segments = 12
			_mesh(vite, ottone, Vector3(x * (LARGO * 0.5 - 0.055), y * (ALTO * 0.5 - 0.055), SPESSO + 0.0035), "Vite").rotation.x = PI * 0.5
	for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "quadro_appello.json")):
		var partito := Contrassegni.ID[int(d["chi"])] == &"balena"
		var dove := Vector3(d["x"], d["y"], SPESSO + 0.003)
		var ghiera := TorusMesh.new()
		ghiera.inner_radius = 0.0255
		ghiera.outer_radius = 0.0325
		ghiera.rings = 24
		ghiera.ring_segments = 8
		_mesh(ghiera, ottone, dove, "Ghiera").rotation.x = PI * 0.5
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.09, 0.05) if partito else Color(0.10, 0.018, 0.014)
		m.roughness = 0.2
		m.emission = Color(0.04, 1.0, 0.22) if partito else Color(1.0, 0.03, 0.012)
		m.emission_enabled = true
		m.emission_energy_multiplier = 0.0
		_luci.append(m)
		if partito:
			var s := SphereMesh.new()
			s.radius = 0.0255
			s.height = 0.024
			s.radial_segments = 20
			s.rings = 8
			_mesh(s, m, dove, "LucinaVerde").rotation.x = PI * 0.5
		else:
			var a := TorusMesh.new()
			a.inner_radius = 0.0115
			a.outer_radius = 0.0235
			a.rings = 20
			a.ring_segments = 8
			_mesh(a, m, dove, "LucinaRossa").rotation.x = PI * 0.5


func _mesh(m: Mesh, mat: Material, dove: Vector3, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	mi.material_override = mat
	mi.position = dove
	add_child(mi, true)
	return mi


## Torna la corrente per [member secondi]. Si accendono tutte insieme, dopo due tentennamenti; si spengono tutte insieme.
func corrente() -> void:
	if e_acceso:
		return
	e_acceso = true
	_t = 0.0
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", &"rele_clac", global_position, 0.0)
	acceso.emit()


func _process(delta: float) -> void:
	if not e_acceso:
		return
	_t += delta
	var k := 1.0 if (_t < 0.05 or _t > 0.32 or (_t > 0.14 and _t < 0.19)) else 0.06
	if _t > secondi:
		k = 0.0
		e_acceso = false
		spento.emit()
	for m in _luci:
		m.emission_energy_multiplier = 1.3 * k
