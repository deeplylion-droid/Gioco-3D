class_name CassaShow
extends Node3D
## Una cassa della vasca dello show: l'altoparlante a tromba preso alla nave, col pulsante rosso dei bambini (lo stesso
## della vasca in sala, grande il triplo) e otto lampadine attorno al cono. Colpita dal getto suona la sigla per 17,5 s:
## una lampadina si spegne ogni tre battiti. Guarda verso +Z.

signal premuta(nome: String)

const LAMPADINE := 8

var nome := "A"
## La quota (locale alla zona) del soffitto a cui pende, o del fondo su cui sta.
var appesa_a := 4.5
var pulsante: WaterButton
## Quanto resta della sigla (0-1), per le lampadine.
var resta := 0.0
var viva := true
var _lamp: Array[StandardMaterial3D] = []
var _luce: OmniLight3D
var _tappo: MeshInstance3D
var _suono: AudioStreamPlayer3D


func _ready() -> void:
	var tromba := (load("res://assets/fiume_lento/altoparlante.glb") as PackedScene).instantiate() as Node3D
	tromba.name = "Tromba"
	add_child(tromba)
	var box := _ingombro(tromba)
	var k := 0.95 / maxf(box.size.x, maxf(box.size.y, 0.01))
	tromba.scale = Vector3.ONE * k
	# (il dietro della tromba a filo del palo)
	tromba.position = Vector3(-box.get_center().x * k, 0.56 - box.get_center().y * k, -box.position.z * k)
	var staffa := StandardMaterial3D.new()
	staffa.albedo_color = Color(0.2, 0.2, 0.22)
	staffa.metallic = 0.6
	# la staffa va dal palo al punto più arretrato della tromba, e lo tocca
	var dietro := Vector3(0, 0, INF)
	for m in tromba.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != self:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		for w in (m as MeshInstance3D).mesh.get_faces():
			var q := t * w
			if q.z < dietro.z:
				dietro = q
	var su := -0.42 + 0.47
	PezziVasca.tra(self, Vector3(dietro.x, su - 0.002, 0.04), dietro + Vector3(0, 0, 0.004), 0.018, staffa, "StaffaTromba")
	# i due tondi che reggono il pannello: dal soffitto, o dal fondo del bacino
	for x: float in [-0.43, 0.43]:
		var y := su - 0.002 if appesa_a > position.y else -0.42 - 0.47 + 0.002
		var fine := appesa_a - position.y + 0.01 * signf(appesa_a)
		# (l'attacco corto, poi il tondo lungo)
		var mezzo := y + 0.3 * signf(fine - y)
		PezziVasca.tra(self, Vector3(x, y, 0.035), Vector3(x, mezzo, 0.035), 0.022, staffa, "AttaccoCassa")
		PezziVasca.tra(self, Vector3(x, mezzo, 0.035), Vector3(x, fine, 0.035), 0.022, staffa, "TondoCassa")
	pulsante = WaterButton.new()
	pulsante.name = "Pulsante"
	pulsante.mode = WaterButton.Mode.MOMENTARY
	pulsante.hold_time = 0.2
	pulsante.radius = 0.3
	pulsante.show_model = false
	pulsante.position = Vector3(0, -0.42, 0)
	add_child(pulsante)
	pulsante.pressed.connect(func(): premuta.emit(nome))
	_pannello()
	for i in LAMPADINE:
		var a := TAU * i / LAMPADINE - PI * 0.5
		var m := Graybox.lamp_material(Color(1.0, 0.72, 0.35), 0.0)
		_lamp.append(m)
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		sm.radial_segments = 10
		sm.rings = 5
		s.mesh = sm
		s.material_override = m
		s.name = "Lampadina%d" % i
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# sulla cornice gialla del pulsante, in tondo
		s.position = pulsante.position + Vector3(cos(a) * 0.385, sin(a) * 0.385, 0.08 + 0.034)
		add_child(s)
	_luce = OmniLight3D.new()
	_luce.name = "LuceCassa"
	_luce.light_color = Color(1.0, 0.62, 0.3)
	_luce.omni_range = 4.5
	_luce.light_energy = 0.0
	_luce.position = Vector3(0, -0.2, 0.7)
	_luce.shadow_enabled = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	_suono = AudioStreamPlayer3D.new()
	_suono.name = "Sigla"
	_suono.unit_size = 9.0
	_suono.max_distance = 60.0
	_suono.bus = &"Musica" if AudioServer.get_bus_index(&"Musica") >= 0 else &"Master"
	_suono.volume_db = Audio.ALZA_COSE
	add_child(_suono)


## La cornice gialla e il tappo rosso, come il pulsante dei bambini in sala.
func _pannello() -> void:
	var giallo := StandardMaterial3D.new()
	giallo.albedo_color = Color(0.86, 0.62, 0.10)
	giallo.roughness = 0.5
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color(0.78, 0.07, 0.05)
	rosso.roughness = 0.28
	rosso.clearcoat_enabled = true
	var corpo := StaticBody3D.new()
	corpo.name = "Pannello"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.position = pulsante.position
	add_child(corpo)
	PezziVasca.box(corpo, Vector3(0.94, 0.94, 0.08), Vector3(0, 0, 0.04), giallo, "Cornice")
	Graybox.box_shape(corpo, Vector3(0.94, 0.94, 0.08), Vector3(0, 0, 0.04))
	_tappo = PezziVasca.cylinder(corpo, 0.29, 0.09, Vector3(0, 0, 0.125), rosso, "Tappo")
	_tappo.rotation_degrees.x = 90


static func _ingombro(n: Node3D) -> AABB:
	var out := AABB()
	var primo := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var t := Transform3D.IDENTITY
		var q: Node = mi
		while q != n and q is Node3D:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var b := t * mi.mesh.get_aabb()
		out = b if primo else out.merge(b)
		primo = false
	return out


func suona(on: bool) -> void:
	var f := "res://audio/show/sigla_voce_%s.ogg" % {"A": "banda", "B": "organetto", "C": "carillon"}[nome]
	if on and ResourceLoader.exists(f):
		_suono.stream = load(f)
		_suono.play()
	elif not on and _suono.playing:
		_suono.stop()


func _process(delta: float) -> void:
	_tappo.position.z = move_toward(_tappo.position.z, 0.085 if pulsante.is_pressed or resta > 0.0 else 0.125, delta * 0.5)
	var accese := ceili(resta * LAMPADINE - 0.001)
	for i in LAMPADINE:
		_lamp[i].emission_energy_multiplier = 3.5 if i < accese else 0.0
	_luce.light_energy = 1.6 * clampf(resta * 6.0, 0.0, 1.0)
	_luce.visible = _luce.light_energy > 0.01
