class_name PezziShow
extends RefCounted
## Il muratore delle quinte (camerini, tana, teatro d'ombre): raccoglie box, cilindri e strisce divisi per materiale e
## alla fine ne fa una mesh sola per materiale (pochi draw call), più le forme di collisione in un corpo solo per
## superficie. Coordinate: quelle del nodo dove si chiude ([method chiudi]).

const TI := "res://assets/ambienti_interni/texture/"
const TA := "res://assets/ambienti_tecnici/texture/"
const TQ := "res://assets/show_quinte/texture/"

static var _materiali := {}

var _st := {}            # materiale -> SurfaceTool
var _forme: Array = []   # [Shape3D, Transform3D, superficie]


func _di(m: Material) -> SurfaceTool:
	if not _st.has(m):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[m] = s
	return _st[m]


## Una mesh qualunque aggiunta al mucchio del suo materiale.
func mesh(me: Mesh, t: Transform3D, m: Material) -> void:
	for i in me.get_surface_count():
		_di(m).append_from(me, i, t)


## Un box; [param superficie] vuota: niente collisione.
func box(size: Vector3, t: Variant, m: Material, superficie: StringName = &"legno") -> void:
	var tr: Transform3D = t if t is Transform3D else Transform3D(Basis.IDENTITY, t)
	var b := BoxMesh.new()
	b.size = size
	mesh(b, tr, m)
	if superficie != &"":
		forma_box(size, tr, superficie)


func forma_box(size: Vector3, t: Variant, superficie: StringName = &"legno") -> void:
	var s := BoxShape3D.new()
	s.size = size
	_forme.append([s, t if t is Transform3D else Transform3D(Basis.IDENTITY, t), superficie])


## Un cilindro fra due punti (tubi, aste, montanti), senza collisione.
func tubo(a: Vector3, b: Vector3, r: float, m: Material, lati := 10, r2 := -1.0) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r2 if r2 >= 0.0 else r
	c.height = a.distance_to(b)
	c.radial_segments = lati
	c.rings = 0
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mesh(c, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), m)


func sfera(p: Vector3, r: float, m: Material, scala := Vector3.ONE, lati := 14) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = lati
	s.rings = lati / 2
	mesh(s, Transform3D(Basis.IDENTITY.scaled(scala), p), m)


## Una forma fatta di triangoli (la passerella curva).
func forma_triangoli(f: PackedVector3Array, superficie: StringName) -> void:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	_forme.append([s, Transform3D.IDENTITY, superficie])


## Fa le mesh e i corpi sotto [param padre], coi nomi che cominciano con [param nome]. Ritorna le mesh.
func chiudi(padre: Node3D, nome: String, ombre := true) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var i := 0
	for m in _st:
		var mi := MeshInstance3D.new()
		mi.name = "%s_%s" % [nome, (m as Material).resource_name if (m as Material).resource_name != "" else str(i)]
		mi.mesh = (_st[m] as SurfaceTool).commit()
		mi.material_override = m
		if not ombre:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(mi)
		out.append(mi)
		i += 1
	var corpi := {}
	for f in _forme:
		if not corpi.has(f[2]):
			var c := StaticBody3D.new()
			c.name = "%s_corpo_%s" % [nome, f[2]]
			c.collision_layer = Layers.BARRIERS if f[2] == &"barriera" else Layers.WORLD
			c.collision_mask = 0
			c.set_meta(&"superficie", f[2])
			padre.add_child(c)
			corpi[f[2]] = c
		var cs := CollisionShape3D.new()
		cs.shape = f[0]
		cs.transform = f[1]
		(corpi[f[2]] as Node).add_child(cs)
	_st.clear()
	_forme.clear()
	return out


# --- I materiali ------------------------------------------------------------------------------------------------------

## Materiale in proiezione dal mondo dalle texture <base>_col/_nrm/_met-_rgh. Uno solo per nome.
static func materiale(nome: String, base: String, tinta: Color, metri: float, ruvido := 1.0, metallo := 0.0) -> StandardMaterial3D:
	if _materiali.has(nome):
		return _materiali[nome]
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	var col := base + "_col.jpg"
	var nrm := base + "_nrm.jpg"
	var f := base.get_file()
	var rgh := "%s_met-%s_rgh.jpg" % [base, f]
	if not ResourceLoader.exists(rgh):
		rgh = base + "_rgh.jpg"
	if ResourceLoader.exists(col):
		m.albedo_texture = load(col)
	m.albedo_color = tinta
	if ResourceLoader.exists(nrm):
		m.normal_enabled = true
		m.normal_texture = load(nrm)
	if ResourceLoader.exists(rgh):
		m.roughness_texture = load(rgh)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = ruvido
	m.metallic = metallo
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metri
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materiali[nome] = m
	return m


## Materiale di un colore solo; con [param luce] > 0 fa luce.
static func colore(nome: String, c: Color, ruvido := 0.8, metallo := 0.0, luce := 0.0) -> StandardMaterial3D:
	if _materiali.has(nome):
		return _materiali[nome]
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	m.albedo_color = c
	m.roughness = ruvido
	m.metallic = metallo
	if luce > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = luce
	_materiali[nome] = m
	return m


static func assi() -> StandardMaterial3D:
	return materiale("assi", TI + "legno_panca", Color(0.72, 0.52, 0.38), 1.6, 0.5)

## Le assi dove passano tutti: consumate, più chiare (la strada si deve leggere anche con poca luce).
static func assi_calpestate() -> StandardMaterial3D:
	return materiale("assi_calpestate", TI + "legno_panca", Color(2.3, 1.75, 1.3), 1.6, 0.6)

static func assi_nere() -> StandardMaterial3D:
	return materiale("assi_nere", TI + "legno_panca", Color(0.30, 0.22, 0.19), 1.6, 0.65)

const LAMIERA := Color(0.040, 0.047, 0.036)
const CEMENTO := Color(0.124, 0.109, 0.098)
const FERRO := Color(0.055, 0.052, 0.049)      # (piu' scuro della media di prima: col rilievo nuovo prende piu' luce)

## Lamiera, cemento e ferro vengono dalla pelle della nave (addons/superfici): niente texture proprie nel pacchetto. Le tinte sono
## il colore medio che si vedeva prima. Senza pelle resta la tinta unita.
static func _pelle(ricetta: String, tinta: Color, ruvido: float, metallo := 0.0) -> Material:
	var m := Superfici.materiale(ricetta, "quinte", {"tinta": tinta})
	return m if m else colore("nudo_" + ricetta, tinta, ruvido, metallo)

static func lamiera() -> Material:
	return _pelle("lamiera_petrolio", LAMIERA, 0.8)

static func cemento() -> Material:
	return _pelle("cemento", CEMENTO, 0.9)

static func moquette() -> StandardMaterial3D:
	return materiale("moquette", TQ + "moquette", Color(0.42, 0.09, 0.10), 1.2, 1.0)

static func velluto() -> StandardMaterial3D:
	return materiale("velluto", TQ + "velluto", Color(0.40, 0.06, 0.09), 1.5, 1.0)

static func ottone() -> StandardMaterial3D:
	return colore("ottone", Color(0.62, 0.43, 0.18), 0.35, 0.85)

static func ferro() -> Material:
	return _pelle("metallo_grezzo", FERRO, 0.5, 0.7)

static func nero() -> StandardMaterial3D:
	return colore("nero", Color(0.03, 0.028, 0.03), 0.9)
