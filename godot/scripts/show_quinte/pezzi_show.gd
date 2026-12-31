class_name PezziShow
extends RefCounted
## Il muratore delle quinte (camerini, tana, teatro d'ombre): raccoglie box, cilindri e strisce divisi per materiale e
## alla fine ne fa una mesh sola per materiale (pochi draw call), più le forme di collisione in un corpo solo per
## superficie. Coordinate: quelle del nodo dove si chiude ([method chiudi]).

const TI := "res://assets/ambienti_interni/texture/"
const TA := "res://assets/ambienti_tecnici/texture/"
const TQ := "res://assets/show_quinte/texture/"
const RUMORE := "res://assets/ambienti_interni/shader_tex/rumore.png"
const COLATURE := "res://assets/ambienti_interni/shader_tex/colature.png"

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


## Un pavimento bagnato a chiazze (shaders/scena/bagnato.gdshader), con le stesse texture di [method materiale]. [param acqua]: 0 asciutto,
## 0,5 una chiazza ogni tanto. Come le piastrelle degli interni: la riga della lampada sta nell'acqua, non sul pavimento.
static func bagnato(nome: String, base: String, tinta: Color, metri: float, acqua := 0.5, ruvido := 0.9, colate := 0.0) -> ShaderMaterial:
	if _materiali.has(nome):
		return _materiali[nome]
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = preload("res://shaders/scena/bagnato.gdshader")
	# (i nomi delle texture di prima: interni, tecnici, sala, vasche. La ruvidità sta sempre nel verde)
	var f := base.get_file()
	for q: Array in [[&"colore", ["_col.jpg", "_albedo.jpg", "_Color.jpg"]], [&"rilievo", ["_nrm.jpg", "_normal.jpg", "_NormalGL.jpg"]],
			[&"ruvido", ["_met-%s_rgh.jpg" % f, "_rgh.jpg", "_orm.jpg", "_orh.jpg", "_Metalness-%s_Roughness.jpg" % f]]]:
		for fine: String in q[1]:
			if ResourceLoader.exists(base + fine):
				m.set_shader_parameter(q[0], load(base + fine))
				break
	m.set_shader_parameter(&"rumore", load(RUMORE))
	m.set_shader_parameter(&"tinta", tinta)
	m.set_shader_parameter(&"metri", metri)
	m.set_shader_parameter(&"acqua", acqua)
	m.set_shader_parameter(&"ruvidezza", ruvido)
	m.set_shader_parameter(&"colate", colate)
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

## Le assi dove passano tutti: bagnate a chiazze. La strada la dice la lampada dopo, col suo riflesso, non un legno più chiaro.
static func assi_calpestate() -> ShaderMaterial:
	return bagnato("assi_calpestate", TI + "legno_panca", Color(1.0, 0.93, 0.84), 1.6, 0.52, 0.95)

static func assi_nere() -> StandardMaterial3D:
	return materiale("assi_nere", TI + "legno_panca", Color(0.30, 0.22, 0.19), 1.6, 0.65)

const FERRO := Color(0.055, 0.052, 0.049)

## Lamiera e cemento sono quelli delle stanze di prima, con l'acqua che cola. (Dalla pelle della nave, addons/superfici, i muri neri del teatro
## costavano due terzi del fotogramma: prova «costo» di tests/squadre/scena/scatti_scena.gd.)
static func lamiera() -> ShaderMaterial:
	return bagnato("lamiera_muro", TI + "lamiera_petrolio", Color(0.52, 0.46, 0.49), 2.0, 0.2, 0.85, 0.8)

static func cemento() -> ShaderMaterial:
	return bagnato("cemento_muro", TI + "cemento", Color(0.50, 0.46, 0.43), 2.0, 0.6, 0.95, 0.7)

## La moquette rossa, fradicia: quasi nera dove l'acqua ristagna.
static func moquette() -> ShaderMaterial:
	return bagnato("moquette", TQ + "moquette", Color(0.44, 0.175, 0.17), 1.2, 0.56, 1.0)

static func velluto() -> StandardMaterial3D:
	return materiale("velluto", TQ + "velluto", Color(0.215, 0.050, 0.055), 1.5, 0.9)

## Il nylon buttato sulle poltrone quando hanno chiuso: lattiginoso, sporco, e prende un filo di luce sulle grinze.
static func nylon() -> StandardMaterial3D:
	if not _materiali.has("nylon"):
		var m := StandardMaterial3D.new()
		m.resource_name = "nylon"
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.40, 0.42, 0.41, 0.42)
		m.albedo_texture = load(COLATURE)
		m.normal_enabled = true
		m.normal_texture = load("res://addons/acqua/textures/water_normal_a.png")
		m.normal_scale = 0.9
		m.uv1_scale = Vector3(1.1, 1.1, 1.0)
		m.roughness = 0.20
		m.metallic_specular = 0.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiali["nylon"] = m
	return _materiali["nylon"]

static func ottone() -> StandardMaterial3D:
	return colore("ottone", Color(0.62, 0.43, 0.18), 0.35, 0.85)

static func ferro() -> StandardMaterial3D:
	return colore("ferro_grezzo", FERRO, 0.5, 0.7)

static func nero() -> StandardMaterial3D:
	return colore("nero", Color(0.03, 0.028, 0.03), 0.9)


# --- Le lampade delle stanze di prima ---------------------------------------------------------------------------------

## Una lampadina morta: il filo, il portalampada e il vetro grigio, appesa a [param filo] metri. Sta nel mucchio del muratore, quindi non
## costa niente: un impianto quasi tutto spento fa più paura di uno che non c'è.
func lampadina_morta(dove: Vector3, filo := 0.36) -> void:
	tubo(dove + Vector3(0, filo - 0.001, 0), dove + Vector3(0, filo - 0.016, 0), 0.035, nero(), 12)
	tubo(dove + Vector3(0, filo - 0.012, 0), dove + Vector3(0, 0.05, 0), 0.004, nero(), 5)
	tubo(dove + Vector3(0, 0.075, 0), dove + Vector3(0, 0.03, 0), 0.016, ottone(), 8)
	sfera(dove, 0.034, colore("vetro_morto", Color(0.13, 0.115, 0.095), 0.14), Vector3(1.0, 1.2, 1.0), 14)


## Un neon che il blackout della sala non spegne: ripartendo da un checkpoint LuciRisveglio passa da tutti i Neon della scena, e le luci
## colla meta «risveglio_ignora» le salta ma le lampade no. Qui chi vuole il buio cambia [member modalita].
class NeonDiZona extends Neon:
	func spegni(_con_scintilla := true) -> void:
		pass


## Il neon degli interni: plafoniera di lamiera, testate, tubo, e sotto la sua luce fredda con l'ombra morbida. Lo fa vivere [Neon] (e
## l'audio ci mette il ronzio e i clic da solo). [param dove] è il soffitto; il tubo corre lungo la x del nodo.
static func neon(padre: Node3D, nome: String, dove: Vector3, giro := 0.0, modo := Neon.Modalita.SFARFALLA, energia := 6.0, portata := 7.5,
		tinta := Color(0.76, 0.98, 0.90), ombra := true, lungo := 1.2) -> Neon:
	var n := NeonDiZona.new()
	n.name = nome
	n.modalita = modo
	n.position = dove
	n.rotation.y = giro
	var p := PezziShow.new()
	var latta := colore("latta_neon", Color(0.20, 0.21, 0.20), 0.5, 0.5)
	p.box(Vector3(lungo + 0.12, 0.055, 0.15), Vector3(0, -0.0285, 0), latta, &"")
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.035, 0.05, 0.05), Vector3(s * (lungo * 0.5 + 0.012), -0.078, 0), latta, &"")
	p.chiudi(n, "Plafoniera", false)
	var t := MeshInstance3D.new()
	t.name = "TuboNeon"
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = lungo
	c.radial_segments = 10
	c.rings = 1
	t.mesh = c
	t.rotation.z = PI * 0.5
	t.position.y = -0.080
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.resource_name = "neon_tubo"
	m.albedo_color = Color(0.80, 0.83, 0.82)
	m.emission_enabled = true
	m.emission = tinta
	m.emission_energy_multiplier = 6.0
	c.material = m
	n.add_child(t)
	var l := OmniLight3D.new()
	l.name = "Luce"
	l.light_color = tinta
	l.light_energy = energia
	l.omni_range = portata
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 0.25
	l.shadow_enabled = ombra
	l.shadow_blur = 1.5
	l.position.y = -0.16
	l.set_meta(&"risveglio_ignora", true)
	n.add_child(l)
	padre.add_child(n)
	return n


## Una rossa d'emergenza a muro, quella dei corridoi di servizio (stesso modello, stessa staffa). [param muro]: il punto della faccia del
## muro; [param verso]: dove guarda. I numeri sono quelli delle stanze basse; per la sala vedi la scheda dello stile.
static func rossa(padre: Node3D, nome: String, muro: Vector3, verso: Vector3, energia := 2.8, portata := 4.2, nebbia := 0.7, ombra := false) -> OmniLight3D:
	# (un millimetro fuori dal muro: a filo, la piastra ci finiva dentro)
	var lamp := LampadaMuro.monta(padre, muro + verso.normalized() * 0.001, verso + Vector3(0, -0.5, 0))
	lamp.name = nome
	var l := OmniLight3D.new()
	l.name = "Luce" + nome
	l.light_color = Color(1.0, 0.05, 0.03)
	l.light_energy = energia
	l.omni_range = portata
	l.omni_attenuation = 1.8
	l.light_specular = 0.5
	l.light_volumetric_fog_energy = nebbia
	l.shadow_enabled = ombra
	l.shadow_bias = 0.05
	l.position = lamp.position + verso.normalized() * 0.28 + Vector3(0, -0.12, 0)
	l.set_meta(&"risveglio_ignora", true)
	padre.add_child(l)
	return l


## Una stella d'ottone a cinque punte, col centro in rilievo; [param verso]: da che parte guarda (1 o -1 lungo z).
func stella(c: Vector3, r: float, verso: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cima := Vector3(0, 0, 0.022 * verso)
	for k in 10:
		var a0 := PI * 0.5 + TAU * k / 10.0
		var a1 := PI * 0.5 + TAU * (k + 1) / 10.0
		var q0 := Vector3(cos(a0), sin(a0), 0) * (r if k % 2 == 0 else r * 0.42)
		var q1 := Vector3(cos(a1), sin(a1), 0) * (r if k % 2 == 1 else r * 0.42)
		var tri := [cima, q1, q0] if verso > 0.0 else [cima, q0, q1]
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		for t: Vector3 in tri:
			st.set_normal(n)
			st.add_vertex(t)
	# (con gli indici, come il resto dell'ottone: senza, nella mesh unita le stelle sparivano)
	st.index()
	mesh(st.commit(), Transform3D(Basis.IDENTITY, c), ottone())
