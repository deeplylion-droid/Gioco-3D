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
const MENISCO := 0.011
const FOV := 42.0
const SOPRA_IL_PELO := 0.02
## La camera per livello dell'acqua: [livello, raggio, angolo, quota di mira, spostamento di lei a destra].
static var passi := [
	[1.24, 4.30, -0.12, 1.92, -1.05],      # l'alba: l'acqua a filo del piedistallo, il cubo coi piedi a mollo
	[2.05, 7.35, -0.10, 3.22, -1.80],
	[2.95, 6.0, -0.06, 4.35, -1.45],
	[3.70, 5.2, 0.0, 4.75, -1.25],
]
const ROSA := Color(1.0, 0.16, 0.46)
## La luce che cerca illumina poco le cose (sopra il pelo lei resta spenta) e molto l'acqua.
const ENERGIA_MARE := 1.0
const MED := "res://assets/models/medusa/"
const CATALOGO := preload("res://addons/audio/catalogo.gd")
const FACCINA := "res://assets/menu/vetro/faccina.png"
## Dove sta il vetro nelle pose degli oblò (LeiOblo.OBLO): davanti alla sua origine e sopra.
const FARETTO := 18.0
const OCCHIO_LONTANO := 2.4
const OCCHIO_VICINO := 0.35
const OBLO := Vector2(0.95, 4.62)
## Di quanto il suo viso sta sopra il pelo quando è al vetro (m).
const ALZATA := 0.25
const PIASTRELLE := "res://addons/acqua/materials/piastrelle_vasca.tres"
const STILE_ACQUA := "res://addons/acqua/presets/stile_3_scura.tres"
## Il mare visto oltre la cupola (dietro il muro, contro il cielo).
const MARE := Vector3(0.0, 17.2, -34.0)
const RUMORE := "res://addons/acqua/textures/noise_rgba.png"

var camera: Camera3D
var statua: MedusaStatue
var tempesta: Tempesta
var sfondo: MenuSfondo
## Il logo (TextureRect) da far oscillare e bagnare.
var logo: TextureRect

## Quota del pelo dell'acqua (m, mondo).
var livello := 2.05
## L'apertura: 1 siamo sotto, vicini, e guardiamo in su (lei intera ed enorme nel cerchio della superficie); 0 al nostro posto.
var emerge := 0.0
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

## Chi dirige e la luce che cerca. Con [member dirige] falso i numeri qui sopra li mette chi prova.
var regia := MenuRegia.new()
var luce := MenuLuce.new()
var dirige := true
## Vero finché c'è un pannello aperto: la marea resta giù.
var sospesa := false
## 0..1: il fiato di lei sul vetro e quanto è disegnata la faccina.
var fiato := 0.0
var disegno := 0.0
var ombra := 0.0
var palpebra := 0.0
## Dove guarda lei: il centro (schermo) della voce scelta, o il puntatore.
var guarda_schermo := Vector2(300, 340)
var sguardo := 0.0
## Il punto arancione nel mare, solo prima della prima partita (racconto): lampi visti finora.
var qualcuno_arriva := false
var lampi := 0
var tentacoli: MenuTentacoli
## Le visite (MenuVisite), se ce n'è una; lei di spalle davanti al vetro; quanto si muove la nave (1 tempesta).
var visite: MenuVisite
var di_spalle := false
var calma := 1.0
## Quante bussate hanno suonato (per i test).
var suonati := 0

var acqua: WaterBody
var sotto: UnderwaterEffect
var luce_mare: WaterGlowLight
var _vene: Array[ShaderMaterial] = []
var _vetro: ShaderMaterial
var _logo_mat: ShaderMaterial
var _fasci: Array[ShaderMaterial] = []
var _pulviscolo: ShaderMaterial
var _t := 0.0
var vivo: CorpoLei
var _accesa := false
var _faretto_occhio: SpotLight3D
var _posto := Transform3D.IDENTITY
var _luce_vetro: OmniLight3D
var _luce_cupola: OmniLight3D
var _al_vetro := false
var _occhio_mat: ShaderMaterial
## Quando è al vetro: quanto sta a destra del suo posto e quanto è scivolata giù (m). Il posto si rifà a ogni fotogramma,
## perché il vetro si muove con la camera.
var _destra := 0.0
var _giu := 0.0
var _scossa := 0.0
var _colpo_di_nave := false
var _punto: MeshInstance3D
var _pulito: Image
var _pulito_tex: ImageTexture
var _tw_vetro: Tween
var _cerchio: ShaderMaterial
var _rett_cerchio: ColorRect
var _lampeggiato := false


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
	_mare_oltre()
	regia.evento.connect(_su_evento)
	luce.tonfo.connect(func(): scossa(1.0))
	if tempesta:
		tempesta.lampo.connect(_su_lampo)
	aggiorna(0.0)


## La visita di questa volta (MenuVisite), dopo [method prepara].
func visita(quale: StringName, di_notte := false, rosse := []) -> void:
	if quale in [&"normale", &"avvio_sicuro"] and not di_notte:
		return
	visite = MenuVisite.new()
	visite.name = "Visite"
	visite.scena = self
	add_child(visite)
	visite.prepara(quale, rosse)
	if di_notte:
		visite.notte(rosse)


## L'occhio da vicino: più piano, se no brucia.
func occhio_da_vicino(si: bool) -> void:
	_occhio_mat.set_shader_parameter(&"luce_iride", OCCHIO_VICINO * 2.0 if si else OCCHIO_LONTANO)


## Il colore del filo di luce sulla linea dell'acqua, dove qualcosa la buca.
func filo(colore: Vector3) -> void:
	_post().set_shader_parameter(&"filo_colore", colore)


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
	we.environment.volumetric_fog_density = 0.020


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
	acqua.material.set_shader_parameter(&"menisco", MENISCO)


func _luci() -> void:
	luce_mare = WaterGlowLight.new()
	luce_mare.name = "LuceCheCerca"
	luce_mare.light_color = ROSA
	luce_mare.light_energy = ENERGIA_MARE
	luce_mare.omni_range = 5.0
	luce_mare.omni_attenuation = 1.2
	luce_mare.glow_strength = 14.0
	luce_mare.glow_radius = 2.6
	luce_mare.light_volumetric_fog_energy = 0.0
	add_child(luce_mare)
	# l'alone largo intorno al nocciolo (due bagliori: uno solo, da vicino, ha il bordo netto)
	var alone := WaterGlowLight.new()
	alone.name = "Alone"
	alone.light_color = ROSA
	alone.light_energy = 0.05
	alone.omni_range = 3.0
	alone.light_volumetric_fog_energy = 0.0
	alone.glow_strength = 640.0
	alone.glow_radius = 7.0
	luce_mare.add_child(alone)
	# il controluce freddo che scende dalla cupola
	_faro("ControluceCupola", Vector3(-2.2, 10.5, -5.5), Vector3(0, 4.6, 0), Color(0.62, 0.78, 1.0), 16.0, 16.0, 13.0, 0.7)
# due lame strette da dietro, ai lati: accendono solo il bordo dei capelli e delle spalle. Il viso resta nero
	_faro("BordoDestro", Vector3(3.6, 6.6, -4.2), Vector3(0, 5.0, 0), Color(0.80, 0.88, 1.0), 34.0, 12.0, 9.0, 0.0)
	_faro("BordoSinistro", Vector3(-4.0, 5.6, -3.6), Vector3(0, 4.9, 0), Color(1.0, 0.50, 0.70), 12.0, 12.0, 9.0, 0.0)
	# un filo di luce sul solo occhio, largo quanto l'occhio
	_faretto_occhio = _faro("SoloOcchio", Vector3(0.5, 5.35, 6.0), Vector3(0, 5.11, 0.2), Color(1.0, 0.93, 0.95), FARETTO, 8.0, 2.4, 0.0)
	_faretto_occhio.shadow_enabled = false
	# senza nebbia (preset basso) il fascio non si vede e la cupola sparirebbe: una luce fredda sulle travi
	_luce_cupola = OmniLight3D.new()
	_luce_cupola.name = "LuceCupola"
	_luce_cupola.position = Vector3(1.5, 14.5, -5.0)
	_luce_cupola.light_color = Color(0.50, 0.68, 1.0)
	_luce_cupola.light_energy = 36.0
	_luce_cupola.omni_range = 15.0
	_luce_cupola.light_volumetric_fog_energy = 0.0
	add_child(_luce_cupola)
	if tempesta:
		tempesta.energia_lampo = 1.5
		if tempesta.luce:
			tempesta.luce.light_volumetric_fog_energy = 0.35      # il lampo sta dietro di lei, non nell'aria davanti
	_luce_vetro = OmniLight3D.new()
	_luce_vetro.name = "LuceAlVetro"
	_luce_vetro.light_color = Color(1.0, 0.35, 0.6)
	_luce_vetro.light_energy = 0.30
	_luce_vetro.light_size = 0.1
	_luce_vetro.light_specular = 0.0
	_luce_vetro.omni_range = 4.0
	_luce_vetro.light_volumetric_fog_energy = 0.0
	_luce_vetro.visible = false
	add_child(_luce_vetro)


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
	if statua == null or statua.get_model_instance() == null:
		return
	_posto = statua.global_transform
	statua.idle_channel_light = MenuRegia.CAMPANA_SPENTA
	# lo stesso corpo di tutto il gioco (CorpoLei): sul piedistallo è una bambola, con l'acqua addosso è viva
	vivo = statua.vivo
	if vivo:
		vivo.segue_umore = false      # (qui la regia è del titolo, non della sua mente)
		vivo.stato(&"bambola", 0.01)
		vivo.mette(&"luce", 0.0, 0.01)
	var ten := _materiale_tentacoli()
	# l'occhio è la cosa più luminosa del quadro
	_occhio_mat = (load(MED + "medusa_occhio.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	_occhio_mat.set_shader_parameter(&"luce_iride", OCCHIO_LONTANO)
	for mi: MeshInstance3D in statua.get_model_instance().find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count() if mi.mesh else 0:
			var orig := mi.mesh.surface_get_material(s)
			if orig and orig.resource_name == "M_tentacoli":
				mi.set_surface_override_material(s, ten)
			elif orig and orig.resource_name == "M_occhio_bulbo":
				mi.set_surface_override_material(s, _occhio_mat)
			elif String(mi.name) == "Medusa_Interno" and mi.get_active_material(s) is BaseMaterial3D:
				# la struttura arancione nella campana vinceva sul viso
				var interno := mi.get_active_material(s).duplicate() as BaseMaterial3D
				interno.emission_energy_multiplier = minf(interno.emission_energy_multiplier, 0.14)
				mi.set_surface_override_material(s, interno)
	var sks := statua.get_model_instance().find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		tentacoli = MenuTentacoli.new()
		tentacoli.name = "MenuTentacoli"
		sks[0].add_child(tentacoli)
	var ap := _anima()
	if ap and not ap.has_animation_library(&"inseguimento"):
		ap.add_animation_library(&"inseguimento", load(MED + "medusa_inseguimento.res"))


func _anima() -> AnimationPlayer:
	return statua.get_model_instance().find_child("AnimationPlayer", true, false) as AnimationPlayer if statua and statua.get_model_instance() else null


func _materiale_tentacoli() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/menu/tentacoli_menu.gdshader")
	m.set_shader_parameter(&"trama", load(MED + "medusa_trama.png"))
	m.set_shader_parameter(&"tex_colore", load(MED + "tentacoli_base.jpg"))
	m.set_shader_parameter(&"tex_luce", load(MED + "tentacoli_emissione.jpg"))
	m.set_shader_parameter(&"tex_normal", load(MED + "tentacoli_normal.png"))
	_vene.append(m)
	return m


func _sotto_la_camera() -> void:
	camera.fov = FOV
	camera.near = 0.08
	sotto = UnderwaterEffect.new()
	sotto.name = "SottAcqua"
	sotto.bubbles = false
	camera.add_child(sotto)
	# (c'è un vetro davanti: l'acqua cola su quello, non sugli occhi)
	sotto.exited_water.connect(func(): GocceOcchi.asciuga.call_deferred())
	var m := _post()
	m.set_shader_parameter(&"distanza_vetro", VETRO)
	m.set_shader_parameter(&"menisco", MENISCO)
	m.set_shader_parameter(&"rifrazione_vetro", 1.0)      # (la fa vetro_gocce, con la campana dentro)
	m.set_shader_parameter(&"filo_colore", Vector3(0.9, 0.20, 0.46))


func _post() -> ShaderMaterial:
	return sotto.get(&"_mat") as ShaderMaterial if sotto else null


func _vetro_davanti() -> void:
	var l := CanvasLayer.new()
	l.name = "Vetro"
	# (fra il logo, 40, e la Lente, 45: è un vetro della scena, non l'occhio del giocatore)
	l.layer = 42
	add_child(l)
	var r := ColorRect.new()
	r.name = "Gocce"
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vetro = ShaderMaterial.new()
	_vetro.shader = preload("res://shaders/menu/vetro_gocce.gdshader")
	_vetro.set_shader_parameter(&"rumore", load(RUMORE))
	_vetro.set_shader_parameter(&"faccina", load(FACCINA))
	_pulito = Image.create_empty(160, 90, false, Image.FORMAT_L8)
	_pulito_tex = ImageTexture.create_from_image(_pulito)
	_vetro.set_shader_parameter(&"pulito", _pulito_tex)
	r.material = _vetro
	l.add_child(r)
	_rett_cerchio = ColorRect.new()
	_rett_cerchio.name = "Cerchio"
	_rett_cerchio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rett_cerchio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cerchio = ShaderMaterial.new()
	_cerchio.shader = preload("res://shaders/menu/da_sotto.gdshader")
	_cerchio.set_shader_parameter(&"rumore", load(RUMORE))
	_rett_cerchio.material = _cerchio
	_rett_cerchio.visible = false
	# (un livello suo: due passaggi che leggono lo schermo nello stesso livello leggono la stessa copia)
	var su := CanvasLayer.new()
	su.name = "VetroSotto"
	su.layer = 43
	add_child(su)
	su.add_child(_rett_cerchio)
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
	if Nave.attiva:
		return clampf(Nave.gradi, -2.4, 2.4)
	# (nei test e negli scatti la nave è ferma) ogni tanto (la prima volta a 14 s) uno sbandamento più forte
	var s := fposmod(_t, 47.0) - 14.0
	return 0.75 * sin(_t * TAU / 11.0) + 0.35 * sin(_t * TAU / 6.7 + 1.3) + 1.7 * exp(-s * s / 3.0)


func _process(delta: float) -> void:
	aggiorna(delta)


func aggiorna(delta: float) -> void:
	if camera == null or acqua == null:
		return
	_t += delta
	if dirige:
		_dirigi(delta)
	acqua.level = livello
	var gradi := rollio() * calma
	var p := _passo(livello)
	var a: float = p[1] + sin(_t * 0.11) * 0.012
	var r: float = p[0]
	_scossa = maxf(_scossa - delta * 3.5, 0.0)
	var pos := Vector3(sin(a) * r, livello + SOPRA_IL_PELO - tuffo, cos(a) * r)
	var guarda := Vector3(0.0, p[2], 0.0)
	var avanti := guarda - pos
	avanti.y = 0.0
	guarda += avanti.normalized().cross(Vector3.UP) * float(p[3])
	camera.fov = FOV
	if emerge > 0.0:
		# sotto, a tre metri, lo sguardo in su: la si vede dai tentacoli al ricciolo
		var e := emerge * emerge * (3.0 - 2.0 * emerge)
		pos = pos.lerp(Vector3(sin(a) * 3.7 - 0.15, 1.35 + 0.25 * smoothstep(0.0, T_SALE, _t), cos(a) * 3.7), e)
		guarda = guarda.lerp(Vector3(-1.25, 3.55, 0.0), e)
		camera.fov = lerpf(FOV, 63.0, e)
	camera.look_at_from_position(pos, guarda, Vector3.UP)
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(gradi * 0.6))
	# (la scossa, due pixel, solo sull'immagine: l'acqua resta dov'è)
	camera.h_offset = 0.0016 * sin(_t * 90.0) * _scossa
	camera.v_offset = 0.0024 * cos(_t * 77.0) * _scossa
	if emerge > 0.0:
		# il cerchio sta intorno a lei, qualunque sia la forma dello schermo
		var c := camera.unproject_position(Vector3(0.12, 3.5, 0.0)) / camera.get_viewport().get_visible_rect().size
		_cerchio.set_shader_parameter(&"centro", Vector2(clampf(c.x, 0.3, 0.8), 0.43))
	var d := camera.global_basis.x
	var pend := Vector2(d.x, d.z).normalized() * tan(deg_to_rad(gradi))
	var post := _post()
	if post:
		post.set_shader_parameter(&"pendenza", pend)
		# (UnderwaterEffect l'ha letto prima di noi: mentre la pompa tira giù l'acqua resterebbe indietro)
		post.set_shader_parameter(&"body_level", livello)
	acqua.material.set_shader_parameter(&"pendenza", pend)
	luce_mare.global_position = luce_a
	for m in _vene:
		m.set_shader_parameter(&"pelo", livello)
		m.set_shader_parameter(&"sale", sale)
		m.set_shader_parameter(&"vita", vita)
	_lei(gradi)
	_luce_cupola.visible = int(Grafica.valore("nebbia")) == 0
	var lampo := tempesta.intensita if tempesta else 0.0
	for m in _fasci:
		m.set_shader_parameter(&"forza", 0.075 if emerge <= 0.0 else 0.0)
		m.set_shader_parameter(&"pelo", livello)
		m.set_shader_parameter(&"lampo", lampo)
	_pulviscolo.set_shader_parameter(&"pelo", livello)
	_pulviscolo.set_shader_parameter(&"luce", luce_a)
	var linea := linea_schermo()
	_vetro.set_shader_parameter(&"pelo", linea.x if emerge <= 0.0 else 3.0)
	_vetro.set_shader_parameter(&"pende", linea.y)
	_vetro.set_shader_parameter(&"colata", colata)
	var mis := camera.get_viewport().get_visible_rect().size
	_vetro.set_shader_parameter(&"vetro_sx", camera.project_position(Vector2(0, linea.x * mis.y), VETRO))
	_vetro.set_shader_parameter(&"vetro_dx", camera.project_position(Vector2(mis.x, linea.x * mis.y), VETRO))
	_vetro.set_shader_parameter(&"vetro_alto", 2.0 * VETRO * tan(deg_to_rad(camera.fov * 0.5)) * camera.global_basis.y.y)
	_vetro.set_shader_parameter(&"orizzonte", camera.unproject_position(camera.global_position
			+ Vector3(-camera.global_basis.z.x, 0, -camera.global_basis.z.z).normalized() * 100.0).y / mis.y)
	_vetro.set_shader_parameter(&"menisco", MENISCO)
	# (tutti sott'acqua, durante l'emersione, non c'è una linea su cui spezzarsi)
	var intero := 1.0 - smoothstep(0.04, 0.20, tuffo)
	_vetro.set_shader_parameter(&"rifrazione", lerpf(1.0, 1.33, intero))
	_vetro.set_shader_parameter(&"specchio", 0.75 * intero)
	_vetro.set_shader_parameter(&"tempo", _t)
	_vetro.set_shader_parameter(&"fiato", fiato)
	_vetro.set_shader_parameter(&"disegno", disegno)
	_vetro.set_shader_parameter(&"ombra", ombra)
	if _punto:
		_punto.visible = qualcuno_arriva and lampo > 0.02
		(_punto.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.36, 0.06) * clampf(lampo * 3.0, 0.0, 1.6)
	if _logo_mat:
		logo.rotation = deg_to_rad(gradi * 0.45)
		_logo_mat.set_shader_parameter(&"lampo", clampf(lampo, 0.0, 1.2))
		_logo_mat.set_shader_parameter(&"accensione", accensione)
		var s := camera.unproject_position(luce_a)
		var vicino := 1.0 - smoothstep(150.0, 900.0, s.distance_to(logo.position + logo.size * Vector2(0.5, 1.4)))
		_logo_mat.set_shader_parameter(&"rosa", vicino * luce_mare.light_energy / ENERGIA_MARE)


# --- La regia ---------------------------------------------------------------------------------------

func _dirigi(delta: float) -> void:
	_apertura()
	if sospesa and regia.fase != MenuRegia.Fase.RITIRA:
		regia.fermo = 0.0
	else:
		regia.avanza(delta)
	livello = regia.livello
	sale = regia.sale
	vita = 5.0 * regia.vita
	statua.idle_channel_light = regia.campana
	luce.avanza(delta, livello, regia.fase)
	luce_a = luce.posizione
	# l'ultima parola sulla luce: quando le entra dentro, sotto si spegne
	luce_mare.light_energy = ENERGIA_MARE * lerpf(1.0, 0.45, smoothstep(0.0, MenuRegia.SALE_ALTEZZA, sale))
	var f := regia.fermo
	palpebra = regia.palpebra
	if vivo and not _al_vetro and not di_spalle:
		_anima_lei(regia.fase in [MenuRegia.Fase.POSSEDUTA, MenuRegia.Fase.GUARDA], 3.0)
	sguardo = 1.0 if regia.al_vetro() else smoothstep(33.0, 36.5, f) * (1.0 if regia.fase != MenuRegia.Fase.RITIRA else 0.0)
	if tentacoli:
		tentacoli.arriccia = smoothstep(31.0, 32.6, f) * (1.0 - smoothstep(34.0, 36.5, f))
	fiato = move_toward(fiato, 1.0 if regia.fase == MenuRegia.Fase.VETRO and f >= MenuRegia.T_RESPIRA else 0.0, delta * (0.42 if regia.fase == MenuRegia.Fase.VETRO else 0.8))
	if regia.fase == MenuRegia.Fase.VETRO:
		disegno = clampf((f - MenuRegia.T_DISEGNA) / 5.5, 0.0, 1.0)
	if not _colpo_di_nave and qualcuno_arriva and _t >= 240.0:
		# (racconto) un colpo piccolo sullo scafo, sotto i piedi: è lui che arriva
		_colpo_di_nave = true
		scossa(0.7)
		Nave.spinta(0.5, 0.8)
		suona(&"nave_colpo_lontano", -4.0)


## Le prime battute (s): il cerchio si apre, il lampo, si sale, si è fuori.
const T_LAMPO := 0.55
const T_SALE := 1.45
const T_FUORI := 2.25

func _apertura() -> void:
	# (di spalle o all'alba non c'è lei lassù: si comincia già fuori, col vetro che cola)
	var sotto_il_pelo := visite == null or not visite.visita in [&"ritorno", &"alba"]
	if sotto_il_pelo and _t < T_FUORI:
		emerge = 1.0 - smoothstep(T_SALE, T_FUORI + 0.25, _t)
		var apre := smoothstep(0.10, 0.95, _t)
		_cerchio.set_shader_parameter(&"raggio", 0.46 * apre + 1.9 * pow(clampf((_t - T_SALE) / (T_FUORI - T_SALE), 0.0, 1.0), 2.2))
		_cerchio.set_shader_parameter(&"tempo", _t)
		if not _lampeggiato and _t >= T_LAMPO and tempesta:
			_lampeggiato = true
			tempesta.lampo_ora(1.25, 0.9, PI * 0.82)
	else:
		emerge = 0.0
	_dentro_il_cerchio(emerge > 0.0)
	var da := T_FUORI if sotto_il_pelo else 0.0
	colata = clampf(1.0 - (_t - da) / 2.0, 0.0, 1.0) if _t >= da else 0.0
	accensione = 1.2 * (1.0 if _t > da + 0.6 else (0.75 if (_t > da + 0.2 and _t < da + 0.3) or _t > da + 0.45 else 0.10))


## Sotto: il pelo vero e la nebbia dell'acqua non servono (il cerchio li fa sull'immagine finita, campana compresa).
func _dentro_il_cerchio(si: bool) -> void:
	if _rett_cerchio.visible == si and acqua.visible != si:
		return
	_rett_cerchio.visible = si
	acqua.visible = not si
	sotto.visible = not si


## Lei, ogni fotogramma: i tentacoli sott'acqua, l'occhio, la palpebra (del copione o del peso, quando la nave sbanda).
func _lei(gradi: float) -> void:
	if statua == null or not statua.visible:
		return
	if _al_vetro:
		statua.global_transform = posto_al_vetro(_destra).translated(Vector3.DOWN * _giu)
		_luce_vetro.global_position = camera.global_position - camera.global_basis.z * 0.55 + Vector3.DOWN * 0.55 + camera.global_basis.x * 0.75
	elif di_spalle:
		statua.global_transform = visite.posto()
	var peso := 0.5 * smoothstep(1.55, 2.0, absf(gradi))
	var chiusa := maxf(palpebra, 0.0 if _al_vetro else peso)
	statua.call(&"_imposta_chiusura", chiusa)
	# (il filo di luce è per l'occhio: sulla palpebra chiusa farebbe una palla grigia)
	_faretto_occhio.light_energy = 0.0 if di_spalle else FARETTO * pow(1.0 - chiusa, 2.0)
	if tentacoli == null:
		return
	tentacoli.quota = livello + sale
	tentacoli.sguardo = sguardo * (1.0 - chiusa)
	tentacoli.guarda = camera.project_position(guarda_schermo, 0.35 if _al_vetro or di_spalle else VETRO)


func _su_evento(nome: StringName) -> void:
	match nome:
		&"quasi":
			scossa(0.6)
			suona(&"nave_colpo_lontano", -8.0)
		&"lampo_vuoto":
			_nel_lampo(func(): statua.visible = _al_vetro or not regia.piedistallo_vuoto())
		&"spunta":
			_metti_al_vetro("sbircia", -0.16)
		&"al_vetro":
			_metti_al_vetro("schiacciata", 0.09)
		&"bussa":
			_bussa()
		&"se_ne_va":
			if _tw_vetro:
				_tw_vetro.kill()
			_tw_vetro = create_tween()
			_tw_vetro.tween_property(self, ^"_giu", 1.6, MenuRegia.SCIVOLA).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		&"rimessa_a_posto":
			_nel_lampo(_rimetti_a_posto)


## Quello che cambia mentre nessuno guarda: un lampo vicino, e nel fotogramma più chiaro si fa.
func _nel_lampo(cosa: Callable) -> void:
	if tempesta:
		tempesta.lampo_ora(1.3, 0.35, PI * 0.82)
	await get_tree().create_timer(0.05).timeout
	cosa.call()


## Al vetro: viva e tenera, vuole compagnia. Da vicino l'occhio riempie lo schermo: la stessa luce lo brucerebbe.
func _vesti(viva: bool) -> void:
	_occhio_mat.set_shader_parameter(&"luce_iride", OCCHIO_VICINO if viva else OCCHIO_LONTANO)
	_faretto_occhio.visible = not viva
	if vivo:
		_accesa = viva
		vivo.lascia(&"luce")
		vivo.stato(&"tenera" if viva else &"bambola", 0.3)
		if not viva:
			vivo.mette(&"luce", 0.0, 0.3)


## Sul piedistallo: da bambola la luce di dentro è spenta del tutto (il viso resta nero), da viva si accende.
func _anima_lei(viva: bool, secondi: float) -> void:
	if viva == _accesa:
		return
	_accesa = viva
	vivo.stato(&"curiosa" if viva else &"bambola", secondi)
	if viva:
		vivo.lascia(&"luce")
	else:
		vivo.mette(&"luce", 0.0, secondi)


func _rimetti_a_posto() -> void:
	if _tw_vetro:
		_tw_vetro.kill()
	_al_vetro = false
	_luce_vetro.visible = false
	var ap := _anima()
	if ap:
		ap.stop()
	for sk: Skeleton3D in statua.get_model_instance().find_children("*", "Skeleton3D", true, false):
		sk.reset_bone_poses()
	statua.global_transform = _posto
	statua.visible = true
	_vesti(false)
	if disegno > 0.0:
		ombra = 1.0
	disegno = 0.0


## Lei al vetro in una delle pose degli oblò, [param a_destra] metri a destra del suo posto; se spunta, arriva da fuori.
func _metti_al_vetro(posa: String, a_destra: float) -> void:
	var ap := _anima()
	if ap == null:
		return
	var arriva := not _al_vetro
	_al_vetro = true
	_vesti(true)
	statua.visible = true
	ap.play(StringName("inseguimento/oblo_" + posa), 0.0 if arriva else 0.8)
	if _tw_vetro:
		_tw_vetro.kill()
	_tw_vetro = create_tween()
	if arriva:
		_giu = 0.0
		_destra = a_destra + 0.75
	_tw_vetro.tween_property(self, ^"_destra", a_destra, 2.4 if arriva else 2.0).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_OUT if arriva else Tween.EASE_IN_OUT)
	_luce_vetro.visible = true


func posto_al_vetro(a_destra: float) -> Transform3D:
	var f := -camera.global_basis.z
	var avanti := Vector3(f.x, 0, f.z).normalized()
	var destra := avanti.cross(Vector3.UP)
	var centro := Vector3(camera.global_position.x, livello + ALZATA, camera.global_position.z) + avanti * (VETRO + 0.10) + destra * (0.21 + a_destra)
	return Transform3D(Basis.looking_at(avanti, Vector3.UP), centro - Vector3.UP * OBLO.y + avanti * OBLO.x)


## Tre colpi sul vetro. Il suono è quello dei tre colpi del finale (racconto): finché non c'è, solo la scossa.
func _bussa() -> void:
	for t in [0.0, 0.42, 0.95]:
		get_tree().create_timer(t).timeout.connect(func():
			if regia.fase == MenuRegia.Fase.VETRO:
				scossa(0.9)
				suona(&"tre_colpi", 0.0))


func scossa(quanto: float) -> void:
	_scossa = maxf(_scossa, quanto)


func suona(nome: StringName, db: float, tono := 1.0) -> void:
	var audio := get_node_or_null(^"/root/Audio")
	if audio and CATALOGO.SUONI.has(nome):
		audio.call(&"suona", nome, null, db, tono)
		return
	# lo stesso file del finale (FinaleCulla._suona), finché non è nel catalogo
	var mio := "res://audio/finale/%s.ogg" % nome
	if audio and ResourceLoader.exists(mio):
		var p := AudioStreamPlayer.new()
		p.stream = load(mio)
		p.volume_db = db + (-4.0)
		p.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
		p.finished.connect(p.queue_free)
		add_child(p)
		p.play()
		suonati += 1


func _su_lampo(_forza: float) -> void:
	if _punto == null or not qualcuno_arriva or _t < 5.0:
		return
	lampi += 1
	_avvicina()


# --- Il giocatore -----------------------------------------------------------------------------------

## Un tasto, un clic, la croce: la pompa.
func tocco() -> void:
	regia.tocco()


## La voce scelta cambia: la luce ci va sotto, e lei la guarda.
func voce_scelta(centro: Vector2) -> void:
	guarda_schermo = centro
	luce.cerca(sotto_a(centro))


## Il mouse si muove: la luce gli va dietro, la condensa si pulisce.
func puntatore(p: Vector2, velocita: float) -> void:
	regia.mosso()
	if regia.al_vetro():
		guarda_schermo = p
	luce.strattone(velocita, camera.project_position(p, VETRO + 0.5))
	luce.cerca(sotto_a(p))
	if fiato > 0.05:
		_pulisci(p)


## Il punto dell'acqua sotto un punto dello schermo, a quattro metri e mezzo.
func sotto_a(p: Vector2) -> Vector3:
	var w := camera.project_position(p, 4.6)
	return Vector3(clampf(w.x, -3.4, 2.2), livello - MenuLuce.SOTTO, clampf(w.z, 1.2, 4.0))


func _pulisci(p: Vector2) -> void:
	var m := camera.get_viewport().get_visible_rect().size
	var c := Vector2i(p / m * Vector2(160, 90))
	for y in range(-4, 5):
		for x in range(-4, 5):
			var q := c + Vector2i(x, y)
			if x * x + y * y <= 16 and q.x >= 0 and q.y >= 0 and q.x < 160 and q.y < 90:
				_pulito.set_pixelv(q, Color.WHITE)
	_pulito_tex.update(_pulito)


## Una voce scelta o premuta suona d'acqua: ognuna la sua goccia, «Esci» sta sotto e suona sorda. Mai un clic, e mai il do che
## chiude la sigla.
const GOCCE := {&"Continua": &"goccia_sol", &"NuovaPartita": &"goccia_mi", &"Opzioni": &"goccia_la", &"Comandi": &"goccia_si"}

## [suono, dB, tono] di una voce scelta o premuta. (I due ui_goccia li porta audio: finché mancano, l'ondina di prima.)
static func suono_della_voce(voce: StringName, premuta := false) -> Array:
	var esci := voce == &"Esci"
	if premuta:
		return [&"ui_goccia_premi", 0.0, 0.7 if esci else 1.0] if CATALOGO.SUONI.has(&"ui_goccia_premi") \
				else [&"goccia_sciabordio", -8.0, 0.55 if esci else 1.0]
	if esci:
		return [&"ui_goccia_esci", -2.0, 1.0] if CATALOGO.SUONI.has(&"ui_goccia_esci") else [&"goccia_sciabordio", -11.0, 0.62]
	return [GOCCE.get(voce, &"goccia_mi"), -13.0, 1.0]


func goccia(voce: StringName, premuta := false) -> void:
	var g := suono_della_voce(voce, premuta)
	suona(g[0], g[1], g[2])


# --- Il mare oltre la cupola -------------------------------------------------------------------------

## Il profilo nero del mare contro il cielo dei lampi, dietro il bordo della cupola, e il punto arancione: una scialuppa,
## piccolissima, che a ogni lampo è più vicina.
func _mare_oltre() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 240
	for i in n:
		for v in [[i, 0], [i, 1], [i + 1, 1], [i, 0], [i + 1, 1], [i + 1, 0]]:
			st.add_vertex(Vector3(lerpf(-14.0, 26.0, float(v[0]) / n), -8.0 if v[1] == 0 else _cresta(lerpf(-14.0, 26.0, float(v[0]) / n)), 0.0))
	var mi := MeshInstance3D.new()
	mi.name = "MareLontano"
	mi.mesh = st.commit()
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color.BLACK
	nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nero.disable_fog = true
	nero.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = nero
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = MARE
	_punto = MeshInstance3D.new()
	_punto.name = "PuntoArancione"
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.7
	sm.radial_segments = 12
	sm.rings = 6
	_punto.mesh = sm
	var m := nero.duplicate() as StandardMaterial3D
	m.albedo_color = Color(1.0, 0.36, 0.06)
	_punto.material_override = m
	_punto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_punto.visible = false
	add_child(_punto)
	_avvicina()


func _cresta(x: float) -> float:
	return 0.28 * sin(x * 0.42) + 0.16 * sin(x * 0.97 + 0.8) + 0.05 * sin(x * 2.3)


## Più lampi, più vicino: scende dalla cresta verso di noi e cresce da un pixel a pochi.
func _avvicina() -> void:
	var k := 1.0 - exp(-lampi / 9.0)
	var x := lerpf(13.0, 9.6, k)
	_punto.position = MARE + Vector3(x, _cresta(x) + 0.05 - 0.5 * k, 0.4)
	_punto.scale = Vector3.ONE * lerpf(0.16, 0.55, k)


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
