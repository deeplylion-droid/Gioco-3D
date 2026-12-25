class_name QuadroAppelloRacconto
extends Node3D
## L'appello, nella stazione (racconto.md, 11): una lamiera smaltata 1,6 x 0,9 m, una scialuppa dipinta e otto tondini coi
## contrassegni, nell'ordine di Contrassegni.ID. Quando torna la corrente, per tre secondi: sette rosse, una verde. Poi basta.
## Si legge anche senza i colori: la verde è piena, le rosse sono un anello. Origine al centro, sul muro, faccia verso +Z.

signal spento

const MISURA := Vector2(1.6, 0.9)
const ROSSO := Color(1.0, 0.10, 0.05)
const VERDE := Color(0.20, 1.0, 0.42)
const PARTITA := &"balena"

var _luci: Array[StandardMaterial3D] = []
var _fatto := false


static func nuovo() -> QuadroAppelloRacconto:
	var q := QuadroAppelloRacconto.new()
	q.name = "QuadroAppello"
	return q


func _ready() -> void:
	add_to_group(&"persist")
	var smalto: Material = Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.50, 0.50, 0.44), "lucido": -0.16, "usura": 0.03, "proiezione": 1})
	var ferro: Material = Superfici.materiale("zinco", "tunnel", {"tinta": Color(0.30, 0.30, 0.29), "proiezione": 1})
	var arancio: Material = Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.62, 0.24, 0.04), "lucido": -0.12, "usura": 0.03, "proiezione": 1})
	_scatola(Vector3(MISURA.x, MISURA.y, 0.05), Vector3(0, 0, 0.025), smalto)
	for s: float in [-1.0, 1.0]:
		_scatola(Vector3(MISURA.x + 0.05, 0.035, 0.07), Vector3(0, s * (MISURA.y * 0.5 + 0.005), 0.035), ferro)
		_scatola(Vector3(0.035, MISURA.y + 0.045, 0.07), Vector3(s * (MISURA.x * 0.5 + 0.005), 0, 0.035), ferro)
		for t: float in [-1.0, 1.0]:
			_disco(0.018, 0.02, Vector3(s * (MISURA.x * 0.5 - 0.05), t * (MISURA.y * 0.5 - 0.05), 0.058), ferro)
	# il condotto dei fili, dal quadro in su dentro il muro
	_scatola(Vector3(0.06, 0.30, 0.05), Vector3(0.55, MISURA.y * 0.5 + 0.16, 0.025), ferro)
	# la scialuppa, vista di fianco: scafo, panche, e otto posti a sedere, quattro davanti e quattro dietro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n:
		var a := _scafo(float(i) / n)
		var b := _scafo(float(i + 1) / n)
		for v: Vector3 in [a[0], b[0], b[1], a[0], b[1], a[1]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
	var scafo := MeshInstance3D.new()
	scafo.name = "Scafo"
	scafo.mesh = st.commit()
	scafo.position.z = 0.0515
	scafo.material_override = arancio
	add_child(scafo)
	for i in 8:
		var id := Contrassegni.ID[i]
		var x := -0.60 + 0.1714 * i
		var y := 0.10 + 0.035 * absf(i - 3.5) * absf(i - 3.5) / 3.5
		var sg := Contrassegni.segno(id, 0.125)
		sg.position = Vector3(x, y + 0.155, 0.053)
		add_child(sg)
		# la ghiera, la gemma: piena la verde, ad anello le rosse
		_disco(0.050, 0.016, Vector3(x, y, 0.058), ferro)
		var m := StandardMaterial3D.new()
		var colore := VERDE if id == PARTITA else ROSSO
		m.albedo_color = colore * 0.10
		m.roughness = 0.18
		m.emission_enabled = true
		m.emission = colore
		m.emission_energy_multiplier = 0.0
		_luci.append(m)
		if id == PARTITA:
			_disco(0.036, 0.020, Vector3(x, y, 0.062), m)
		else:
			var t := TorusMesh.new()
			t.inner_radius = 0.020
			t.outer_radius = 0.036
			t.rings = 28
			t.ring_segments = 8
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.material_override = m
			mi.rotation.x = PI / 2.0
			mi.position = Vector3(x, y, 0.068)
			add_child(mi)


func _scafo(t: float) -> Array:
	var x := lerpf(-0.74, 0.74, t)
	var u := absf(t * 2.0 - 1.0)
	var su := 0.02 + 0.10 * u * u * u
	return [Vector3(x, su, 0), Vector3(x * 0.92, su - 0.34 * pow(1.0 - pow(u, 2.6), 0.6) - 0.01, 0)]


func _scatola(misura: Vector3, dove: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(misura)
	mi.position = dove
	mi.material_override = m
	add_child(mi)


func _disco(r: float, spesso: float, dove: Vector3, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = spesso
	c.radial_segments = 24
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.rotation.x = PI / 2.0
	mi.position = dove
	mi.material_override = m
	add_child(mi)


## Torna la corrente per [param secondi]: si accendono una per volta, in fila, la verde per ultima. Una volta sola in tutta la partita.
func accendi(secondi := 3.0) -> void:
	if _fatto:
		return
	_fatto = true
	var ordine: Array[int] = []
	for i in 8:
		if Contrassegni.ID[i] != PARTITA:
			ordine.append(i)
	ordine.append(Contrassegni.ID.find(PARTITA))
	for k in 8:
		_luci[ordine[k]].emission_energy_multiplier = 0.85 if k < 7 else 0.95     # (di più e il colore brucia in bianco)
		Audio.suona(&"neon_clic", global_position, -14.0 if k < 7 else -8.0, 1.25 if k < 7 else 0.8)
		await get_tree().create_timer(0.07 if k < 6 else 0.45, false).timeout
		if not is_inside_tree():
			return
	await get_tree().create_timer(maxf(0.3, secondi - 1.32), false).timeout
	if not is_inside_tree():
		return
	for m in _luci:
		m.emission_energy_multiplier = 0.0
	spento.emit()


func save_state() -> Dictionary:
	return {"fatto": _fatto}


func load_state(d: Dictionary) -> void:
	_fatto = d.get("fatto", false)
