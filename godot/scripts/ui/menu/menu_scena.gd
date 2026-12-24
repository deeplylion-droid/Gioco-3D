class_name MenuScena
extends Node3D
## «Il vetro»: la messa in scena del titolo (docs/visione/reparti/menu.md). Fra il giocatore e lei c'è un vetro, mezzo
## sopra e mezzo sotto il pelo dell'acqua: sopra una bambola di vinile sotto la cupola, sotto gli stessi tentacoli in
## una luce rosa. Tutto dipende da pochi numeri che muove chi dirige (MenuRegia): [member livello], [member tuffo],
## [member vita], [member sale], [member luce_a]. La camera è una funzione sola del livello: sta sempre 2 cm sopra il
## pelo, quindi quando l'acqua sale è il viso di lei che scende verso il giocatore.
## Il titolo di prima resta con MenuPrincipale.messa_in_scena = false.

## Metri dall'obiettivo al vetro contro cui batte l'acqua.
const VETRO := 0.65
const FOV := 42.0
const SOPRA_IL_PELO := 0.02
## La camera per livello dell'acqua: [livello, raggio, angolo, quota di mira, spostamento di lei a destra].
static var passi := [
	[2.05, 7.35, -0.10, 3.22, -1.80],
	[2.95, 6.0, -0.06, 4.35, -1.45],
	[3.70, 5.2, 0.0, 4.75, -1.25],
]
const ROSA := Color(1.0, 0.16, 0.46)
## La luce che cerca illumina poco le cose (sopra il pelo lei resta spenta) e molto l'acqua.
const ENERGIA_MARE := 1.0
const TEX_VENE := "res://assets/models/medusa/tentacoli_emissione.jpg"
const PIASTRELLE := "res://addons/acqua/materials/piastrelle_vasca.tres"
const STILE_ACQUA := "res://addons/acqua/presets/stile_3_scura.tres"
const RUMORE := "res://addons/acqua/textures/noise_rgba.png"

var camera: Camera3D
var statua: MedusaStatue
var tempesta: Tempesta
var sfondo: MenuSfondo
## Il logo (TextureRect) da far oscillare e bagnare.
var logo: TextureRect

## Quota del pelo dell'acqua (m, mondo).
var livello := 2.05
## Di quanto la camera è scesa sotto la sua quota (m): l'emersione, «Esci».
var tuffo := 0.0
## Quanto sono accese le vene sott'acqua, e di quanto la luce le risale oltre il pelo (la possessione).
var vita := 5.0
var sale := 0.0
## Dove sta la luce che cerca (mondo).
var luce_a := Vector3(-0.35, 1.25, -0.9)
## L'inclinazione della nave (gradi); NAN: dal tempo.
var rollio_fisso := NAN
## 0..1, l'acqua che cola sul vetro.
var colata := 0.0
## 0..1: i due faretti su di lei e il logo.
var accensione := 1.2

var acqua: WaterBody
var sotto: UnderwaterEffect
var luce_mare: WaterGlowLight
var _vene: ShaderMaterial
var _vetro: ShaderMaterial
var _logo_mat: ShaderMaterial
var _fasci: Array[ShaderMaterial] = []
var _pulviscolo: ShaderMaterial
var _t := 0.0


## Prepara la scena: spegne le luci del titolo di prima, allaga la sala e mette le luci nuove.
func prepara(menu: Node3D) -> void:
	_spegni_vecchie(menu)
	_ambiente(menu)
	_allaga()
	_luci()
	_dentro_l_acqua()
	_vene_di_lei()
	_sotto_la_camera()
	_vetro_davanti()
	aggiorna(0.0)


func _spegni_vecchie(menu: Node3D) -> void:
	for n in ["Statua/LuceCampana", "Statua/FaroGalleriaSinistro", "Statua/FaroGalleriaDestro", "Statua/FarettoBasso0",
			"Statua/FarettoBasso1", "Statua/FarettoBasso2", "Statua/FarettoBasso3", "Statua/Controluce", "Statua/LuceViso",
			"NebbiaBassa", "Luna"]:
		var v := menu.get_node_or_null(NodePath(n)) as Node3D
		if v:
			v.visible = false
	for p in [["LuceEmergenzaSinistra", -8.2, 4.3], ["LuceEmergenzaDestra", 7.6, 4.6]]:
		var l := menu.get_node_or_null(NodePath(p[0])) as LuceEmergenza
		if l and sfondo:
			# avvitate al muro (l'asse Y della lampada è la normale della parete)
			var t := sfondo.sul_muro(p[1], p[2])
			l.global_transform = Transform3D(t.basis * Basis(Vector3.RIGHT, PI * 0.5), t.origin)
			l.portata = 11.0
			l.energia = 3.4
			l.energia_nebbia = 1.3


func _ambiente(menu: Node3D) -> void:
	var we := menu.get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if we == null or we.environment == null:
		return
	we.environment.volumetric_fog_density = 0.035


## L'acqua vera: da muro a muro, sul pavimento a piastrelle.
func _allaga() -> void:
	var pav := MeshInstance3D.new()
	pav.name = "Fondo"
	var pm := PlaneMesh.new()
	pm.size = Vector2(28, 28)
	pav.mesh = pm
	pav.material_override = load(PIASTRELLE)
	add_child(pav)
	pav.position = Vector3(0, 0, -5)
	var st := (load(STILE_ACQUA) as Resource).duplicate() as WaterStyle
	# (il rosso passa quanto il blu: se no la luce rosa, da cinque metri, arriva grigia)
	st.absorption = Vector3(0.13, 0.25, 0.16)
	st.turbidity = 0.10
	st.underwater_fog_color = Color(0.004, 0.014, 0.020)
	st.scatter_color = Color(0.012, 0.035, 0.040)
	st.underwater_distortion = 0.004
	st.foam_shore_amount = 0.15
	st.wave_strength_a = 0.09
	st.wave_strength_b = 0.06
	acqua = WaterBody.new()
	acqua.name = "Marea"
	acqua.size = Vector2(27, 27)
	acqua.bottom = 0.0
	acqua.max_level = 8.0
	acqua.simulate_ripples = false
	acqua.env_box_min = Vector3(-13, 0, -18)
	acqua.env_box_max = Vector3(13, 16, 8)
	acqua.style = st
	acqua.level = livello
	add_child(acqua)
	acqua.global_position = Vector3(0, 0, -5)
	acqua.level = livello
	acqua.material.set_shader_parameter(&"distanza_vetro", VETRO)
	acqua.material.set_shader_parameter(&"menisco", 0.007)


func _luci() -> void:
	luce_mare = WaterGlowLight.new()
	luce_mare.name = "LuceCheCerca"
	luce_mare.light_color = ROSA
	luce_mare.light_energy = ENERGIA_MARE
	luce_mare.omni_range = 5.0
	luce_mare.omni_attenuation = 1.2
	luce_mare.glow_strength = 70.0
	luce_mare.glow_radius = 5.0
	luce_mare.light_volumetric_fog_energy = 0.0
	add_child(luce_mare)
	# il controluce freddo che scende dalla cupola, e il faro stanco della galleria sul viso
	_faro("ControluceCupola", Vector3(-2.2, 10.5, -5.5), Vector3(0, 4.6, 0), Color(0.62, 0.78, 1.0), 18.0, 16.0, 16.0, 1.6)
	_faro("FaroViso", Vector3(3.4, 7.6, 6.4), Vector3(0, 4.9, 0.2), Color(1.0, 0.86, 0.68), 5.0, 16.0, 9.0, 0.5)


func _faro(nome: String, da: Vector3, a: Vector3, c: Color, en: float, port: float, ang: float, neb: float) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.name = nome
	s.light_color = c
	s.light_energy = en
	s.spot_range = port
	s.spot_angle = ang
	s.spot_angle_attenuation = 0.8
	s.light_volumetric_fog_energy = neb
	s.shadow_enabled = true
	s.set_meta(&"grafica_priorita_ombra", 0)
	add_child(s)
	s.look_at_from_position(da, a, Vector3.UP)
	return s


## Quello che dà corpo all'acqua: le lame di luce che scendono dal pelo e il pulviscolo sospeso.
func _dentro_l_acqua() -> void:
	for f in [[Vector3(0.9, 0.0, -1.6), 5.0, 0.0], [Vector3(-2.4, 0.0, -0.4), 4.2, 0.37], [Vector3(2.6, 0.0, 1.0), 3.2, 0.71]]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(f[1], 4.2)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/menu/fasci_acqua.gdshader")
		m.set_shader_parameter(&"rumore", load(RUMORE))
		m.set_shader_parameter(&"seme", f[2])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position = f[0] as Vector3 + Vector3.UP * 2.1
		mi.rotation.z = 0.16
		_fasci.append(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = 260
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	for i in mm.instance_count:
		var s := caso.randf_range(0.006, 0.020)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s),
				Vector3(caso.randf_range(-4.5, 4.5), caso.randf_range(0.2, 3.7), caso.randf_range(-3.0, 5.2))))
	var pm := MultiMeshInstance3D.new()
	pm.name = "PulviscoloAcqua"
	pm.multimesh = mm
	_pulviscolo = ShaderMaterial.new()
	_pulviscolo.shader = preload("res://shaders/menu/pulviscolo_acqua.gdshader")
	pm.material_override = _pulviscolo
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pm)


func _vene_di_lei() -> void:
	_vene = ShaderMaterial.new()
	_vene.shader = preload("res://shaders/menu/menu_vene.gdshader")
	_vene.set_shader_parameter(&"tex", load(TEX_VENE))
	if statua == null or statua.get_model_instance() == null:
		return
	statua.idle_channel_light = 0.4
	for mi: MeshInstance3D in statua.get_model_instance().find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			if orig == null or orig.resource_name != "M_tentacoli":
				continue
			var m := mi.get_surface_override_material(s)
			if m is BaseMaterial3D:
				(m as BaseMaterial3D).emission_energy_multiplier = 0.25
				m.next_pass = _vene


func _sotto_la_camera() -> void:
	camera.fov = FOV
	camera.near = 0.08
	sotto = UnderwaterEffect.new()
	sotto.name = "SottAcqua"
	sotto.bubbles = false
	camera.add_child(sotto)
	var m := _post()
	m.set_shader_parameter(&"distanza_vetro", VETRO)
	m.set_shader_parameter(&"menisco", 0.007)


func _post() -> ShaderMaterial:
	return sotto.get(&"_mat") as ShaderMaterial if sotto else null


func _vetro_davanti() -> void:
	var l := CanvasLayer.new()
	l.name = "Vetro"
	l.layer = 45
	add_child(l)
	var r := ColorRect.new()
	r.name = "Gocce"
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vetro = ShaderMaterial.new()
	_vetro.shader = preload("res://shaders/menu/vetro_gocce.gdshader")
	r.material = _vetro
	l.add_child(r)
	if logo:
		_logo_mat = ShaderMaterial.new()
		_logo_mat.shader = preload("res://shaders/menu/logo_smalto.gdshader")
		_logo_mat.set_shader_parameter(&"rumore", load(RUMORE))
		logo.material = _logo_mat
		# appeso: gira intorno a un gancio sopra lo schermo
		logo.pivot_offset = Vector2(logo.size.x * 0.5, -60.0)


# --- Il mare ----------------------------------------------------------------------------------------

## L'inclinazione della nave (gradi): un'onda lunga con un'altra più corta. Quando ci sarà l'autoload Nave è la sua.
func rollio() -> float:
	if not is_nan(rollio_fisso):
		return rollio_fisso
	return 0.95 * sin(_t * TAU / 11.0) + 0.45 * sin(_t * TAU / 6.7 + 1.3)


func _process(delta: float) -> void:
	aggiorna(delta)


func aggiorna(delta: float) -> void:
	if camera == null or acqua == null:
		return
	_t += delta
	acqua.level = livello
	var gradi := rollio()
	var p := _passo(livello)
	var a: float = p[1] + sin(_t * 0.11) * 0.012
	var r: float = p[0]
	var pos := Vector3(sin(a) * r, livello + SOPRA_IL_PELO - tuffo, cos(a) * r)
	var guarda := Vector3(0.0, p[2], 0.0)
	var avanti := guarda - pos
	avanti.y = 0.0
	guarda += avanti.normalized().cross(Vector3.UP) * float(p[3])
	camera.look_at_from_position(pos, guarda, Vector3.UP)
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(gradi * 0.6))
	var d := camera.global_basis.x
	var pend := Vector2(d.x, d.z).normalized() * tan(deg_to_rad(gradi))
	var post := _post()
	if post:
		post.set_shader_parameter(&"pendenza", pend)
	acqua.material.set_shader_parameter(&"pendenza", pend)
	luce_mare.global_position = luce_a
	_vene.set_shader_parameter(&"pelo", livello)
	_vene.set_shader_parameter(&"sale", sale)
	_vene.set_shader_parameter(&"vita", vita)
	var lampo := tempesta.intensita if tempesta else 0.0
	for m in _fasci:
		m.set_shader_parameter(&"pelo", livello)
		m.set_shader_parameter(&"lampo", lampo)
	_pulviscolo.set_shader_parameter(&"pelo", livello)
	_pulviscolo.set_shader_parameter(&"luce", luce_a)
	var linea := linea_schermo()
	_vetro.set_shader_parameter(&"pelo", linea.x)
	_vetro.set_shader_parameter(&"pende", linea.y)
	_vetro.set_shader_parameter(&"colata", colata)
	if _logo_mat:
		logo.rotation = deg_to_rad(gradi * 0.45)
		_logo_mat.set_shader_parameter(&"lampo", clampf(lampo, 0.0, 1.2))
		_logo_mat.set_shader_parameter(&"accensione", accensione)
		var s := camera.unproject_position(luce_a)
		var vicino := 1.0 - smoothstep(150.0, 900.0, s.distance_to(logo.position + logo.size * Vector2(0.5, 1.4)))
		_logo_mat.set_shader_parameter(&"rosa", vicino * luce_mare.light_energy / ENERGIA_MARE)


## Raggio, angolo, mira e spostamento della camera per un livello dell'acqua.
static func _passo(l: float) -> Array:
	var i := 0
	while i < passi.size() - 2 and l > float(passi[i + 1][0]):
		i += 1
	var a: Array = passi[i]
	var b: Array = passi[i + 1]
	var k := clampf(inverse_lerp(float(a[0]), float(b[0]), l), 0.0, 1.0)
	var out := []
	for j in range(1, 5):
		out.append(lerpf(a[j], b[j], k))
	return out


## Dove il pelo tocca il vetro: quota al centro dello schermo e differenza fra destra e sinistra (frazioni
## dell'altezza dello schermo, 0 in alto).
func linea_schermo() -> Vector2:
	var y := []
	for x in [0.0, 1.0]:
		y.append(_linea_a(x))
	return Vector2((y[0] + y[1]) * 0.5, y[1] - y[0])


func _linea_a(x: float) -> float:
	var misura := camera.get_viewport().get_visible_rect().size
	var post := _post()
	var pend: Vector2 = post.get_shader_parameter(&"pendenza") if post else Vector2.ZERO
	var c := camera.global_position
	var sopra := 0.0
	var giu := 1.0
	# (bisezione: la quota del punto del vetro scende con y)
	for i in 12:
		var m := (sopra + giu) * 0.5
		var p := camera.project_position(Vector2(x, m) * misura, VETRO)
		if p.y > livello + pend.dot(Vector2(p.x - c.x, p.z - c.z)):
			sopra = m
		else:
			giu = m
	return (sopra + giu) * 0.5
