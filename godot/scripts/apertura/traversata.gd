class_name Traversata
extends Node3D
## La traversata (docs/visione/reparti/apertura.md, 3.1): il mare copre la cupola della sala per tredici secondi.
## Un tempo solo, [method vai_a]: uguale ogni volta, quindi si scatta e si prova. Non toglie mai un comando al giocatore,
## non gira la camera, non apre bocca. Alla fine tutto torna com'era: materiali, luci, ambiente.
##
## Lei non si vede mai intera e non si vede l'occhio: la campana (più larga della cupola) e nove nastri, dentro lo shader del
## mare. Un numero solo, lei_c, la porta da ovest a est; la sua luce cammina con lei e fa girare le ombre delle costole.
## Mentre passa lo dice a LuceDiLei: il segno al polso e il cuore la sentono come ogni altra volta.

signal finita

const DURATA := 21.0
const CENTRO := Vector3(0.0, 12.5, -5.0)
## Le lastre rotte della cupola (gli stessi buchi della pioggia di atmosfera, 3.5) e quanto sono larghe (m).
const BUCHI := [Vector3(6.89, 15.65, -10.66), Vector3(1.04, 14.53, -15.60), Vector3(-3.24, 17.26, -8.95),
	Vector3(-3.95, 17.26, -8.24), Vector3(-12.20, 13.22, -3.80), Vector3(-6.76, 14.53, 3.24), Vector3(1.04, 14.53, 5.60),
	Vector3(1.96, 17.73, -2.61)]
## Due colonne grosse e storte, le altre sottili: mai otto uguali.
const GROSSE := [0.55, 1.75, 0.6, 0.5, 1.9, 0.75, 1.25, 0.8]
const LASTRE := [1.75, 2.09, 1.0, 1.0, 2.41, 2.09, 2.09, 0.61]
const VERSO_ONDA := Vector2(0.93, 0.36)
## Il colpo spegne tutte le luci dentro la sala, tranne il lampione che le tiene acceso il viso.
const RESTANO := ["luce_lampione", "luce_cartellone"]
const SALA := AABB(Vector3(-20.6, -4.0, -24.6), Vector3(41.2, 24.0, 45.4))

## 2 tutto, 1 solo il mare, 0 niente (il ritorno alla 0.6.1).
static var traversata := 2

const LEI_VERSO := Vector2(0.96, -0.28)
const COLONNA_SUA := 6
const SUONO := "res://audio/apertura/traversata.ogg"

var t := -1.0
## Quanto è vicina, per il cuore e il segno al polso (LuceDiLei.segnala).
var vicinanza := 0.0
var punto_luce := Vector3.ZERO
var bambola: Node3D
var _luce_lei: SpotLight3D
var _nastro: MeshInstance3D
var _mat_nastro: ShaderMaterial
var _luce_nastro: OmniLight3D
var _voltata := false
var _suono: AudioStreamPlayer
var in_corso := false
var _vetro: MeshInstance3D
var _vetro_prima: Material
var _mat: ShaderMaterial
var _mat_guscio: ShaderMaterial
var _guscio: MeshInstance3D
var _luce: SpotLight3D
var _colonne: Array[ShaderMaterial] = []
var _mesh_colonne: Array[MeshInstance3D] = []
var _spruzzi: Array[FogVolume] = []
var _luci: Array = []          # [Light3D, maschera, nebbia, quando muore]
var _spente := {}
var _lampade_giu := false
var _basso := false
var _scheda_messa := 0
var _tetto: MeshInstance3D
var _ritratto: SpotLight3D
var _reti: Array[Decal] = []
var _sonda: ReflectionProbe
var _sonde_altrui: Array[ReflectionProbe] = []
var _env: Environment
var _env_prima := {}


## [param sala] è il nodo «Sala» (coi figli Cupola e Luci); [param env] l'ambiente in uso.
func prepara(sala: Node3D, env: Environment) -> void:
	_env = env
	_vetro = sala.find_child("sala_cupola_vetro", true, false) as MeshInstance3D
	var forma: Shader = load("res://shaders/apertura/cupola_sommersa.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = forma
	_mat.set_shader_parameter(&"verso_onda", VERSO_ONDA)
	# preset basso: rumore a due ottave, niente raggi né bolle, una rete di luce sola, niente sonda, ombre solo di lei
	_basso = String(Grafica.valori.get("preset", "alto")) == "basso"
	_mat.set_shader_parameter(&"semplice", _basso)
	_mat_guscio = _mat.duplicate() as ShaderMaterial
	_mat_guscio.set_shader_parameter(&"guscio", true)
	_guscio = MeshInstance3D.new()
	_guscio.name = "GuscioDiMare"
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0
	sm.is_hemisphere = true
	sm.radial_segments = 64
	sm.rings = 24
	_guscio.mesh = sm
	_guscio.material_override = _mat_guscio
	_guscio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guscio.scale = Vector3(13.25, 5.75, 13.25)
	_guscio.visible = false
	_mat_guscio.render_priority = -20
	add_child(_guscio)
	_guscio.global_position = CENTRO
	_crea_luce()
	_crea_colonne()
	_crea_sonda()
	_crea_reti()
	_crea_tetto()
	_crea_ritratto(sala)
	_crea_lei()
	var d := VERSO_ONDA.normalized()
	# (la luna e i lampi di RegiaLuce stanno nel suo autoload: sott'acqua non c'è luna)
	for n in sala.get_parent().find_children("*", "Light3D", true, false) + RegiaLuce.find_children("*", "DirectionalLight3D", true, false):
		var l := n as Light3D
		if is_ancestor_of(l):
			continue
		var della_nave := l is DirectionalLight3D or (SALA.has_point(l.global_position) and not _resta(String(l.name))
				and not (GameState.player and GameState.player.is_ancestor_of(l)))
		if della_nave:
			# muoiono in fila, man mano che il fronte ci passa sopra
			var s := Vector2(l.global_position.x, l.global_position.z + 5.0).dot(d) if not l is DirectionalLight3D else 0.0
			_luci.append([l, 0, 0.0, 3.5 + 2.0 * clampf((s + 20.0) / 40.0, 0.0, 1.0)])


static func _resta(nome: String) -> bool:
	for r: String in RESTANO:
		if nome.begins_with(r):
			return true
	return false


func _crea_luce() -> void:
	_luce = SpotLight3D.new()
	_luce.name = "LuceDelMare"
	_luce.light_color = Color(0.34, 0.92, 0.82)
	_luce.spot_range = 60.0
	_luce.spot_angle = 22.5
	_luce.spot_attenuation = 0.35
	_luce.spot_angle_attenuation = 0.5
	_luce.light_projector = load("res://assets/apertura/reti_di_luce.jpg")
	_luce.shadow_enabled = not _basso
	_luce.shadow_blur = 0.6
	_luce.light_size = 0.0
	_luce.light_volumetric_fog_energy = 0.16
	_luce.light_specular = 0.0
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.set_meta(&"grafica_priorita_ombra", 0)
	add_child(_luce)


## Le reti di luce sulle piastrelle, sulle cose, sulle mani: due proiezioni che scivolano una sull'altra, così la rete
## respira e non è mai una figurina ferma. Il pavimento bagnato è quasi nero: la luce sola non basta a farle leggere.
func _crea_reti() -> void:
	for i in (1 if _basso else 2):
		var d := Decal.new()
		d.name = "Reti%d" % i
		d.size = Vector3(46.0, 15.0, 46.0) * (1.0 if i == 0 else 0.86)
		d.texture_emission = load("res://assets/apertura/reti_di_luce_fili.jpg")
		d.modulate = Color(0.34, 0.92, 0.95, 1.0)
		d.albedo_mix = 0.0
		d.normal_fade = 0.35
		d.upper_fade = 0.02
		d.lower_fade = 0.02
		d.visible = false
		add_child(d)
		_reti.append(d)


## Il tetto della sala ha fessure fra le travi: la luce del mare entra solo dalla cupola. Un anello che fa solo ombra.
func _crea_tetto() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		var da := Vector3(sin(a), 0.0, cos(a))
		var db := Vector3(sin(b), 0.0, cos(b))
		for v: Vector3 in [da * 12.5, da * 45.0, db * 45.0, da * 12.5, db * 45.0, db * 12.5]:
			st.add_vertex(v)
		# e un bordo che scende di due metri: le testate delle travi intorno al buco restano in ombra
		var giu := Vector3(0.0, -2.2, 0.0)
		for v: Vector3 in [da * 12.5, db * 12.5, db * 12.5 + giu, da * 12.5, db * 12.5 + giu, da * 12.5 + giu]:
			st.add_vertex(v)
	_tetto = MeshInstance3D.new()
	_tetto.name = "OmbraDelTetto"
	_tetto.mesh = st.commit()
	_tetto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tetto.material_override = m
	_tetto.visible = false
	add_child(_tetto)
	_tetto.global_position = CENTRO + Vector3(0.0, 0.1, 0.0)


## Il lampione resta acceso, ed è l'unica cosa calda in fondo al mare: una luce in più sul viso, dalla stessa lampada.
func _crea_ritratto(sala: Node3D) -> void:
	var lamp := sala.find_child("luce_lampione", true, false) as SpotLight3D
	if lamp == null:
		return
	_ritratto = SpotLight3D.new()
	_ritratto.name = "RitrattoSottAcqua"
	_ritratto.light_color = lamp.light_color.lerp(Color(1.0, 0.86, 0.88), 0.75)      # i capelli restano rosa
	_ritratto.spot_angle = 30.0
	_ritratto.spot_range = 8.0
	_ritratto.spot_attenuation = 0.8
	_ritratto.light_volumetric_fog_energy = 2.5
	_ritratto.visible = false
	add_child(_ritratto)
	_ritratto.global_transform = lamp.global_transform


func _crea_lei() -> void:
	_luce_lei = SpotLight3D.new()
	_luce_lei.name = "LuceDiLeiSopra"
	_luce_lei.light_color = Color(1.0, 0.20, 0.55)
	_luce_lei.spot_range = 70.0
	_luce_lei.spot_angle = 40.0
	_luce_lei.spot_attenuation = 0.35
	_luce_lei.spot_angle_attenuation = 1.6
	_luce_lei.shadow_enabled = true
	_luce_lei.light_size = 0.0
	_luce_lei.light_volumetric_fog_energy = 0.30
	_luce_lei.visible = false
	_luce_lei.set_meta(&"grafica_priorita_ombra", 0)
	add_child(_luce_lei)


## Il nastro: giù nella colonna dietro la bambola, sotto il pelo della vasca, su, fino al mento.
func _crea_nastro() -> void:
	if bambola == null:
		return
	var o := (bambola.call(&"get_eye_position") as Vector3) if bambola.has_method(&"get_eye_position") else bambola.global_position + Vector3(0.0, 1.5, 1.7)
	var c := Curve3D.new()
	c.add_point(Vector3(1.04, 13.6, 5.6), Vector3.ZERO, Vector3(0.10, -4.0, 0.0))
	c.add_point(Vector3(1.06, 2.6, 5.7), Vector3(-0.05, 3.0, 0.0), Vector3(0.0, -1.6, 0.2))
	c.add_point(Vector3(1.05, 1.5, 7.4), Vector3(0.0, -0.9, -0.9), Vector3(0.0, 0.9, 0.9))
	c.add_point(o + Vector3(0.62, 0.45, -0.25), Vector3(0.15, 0.35, -0.7), Vector3(-0.08, -0.18, 0.28))
	c.add_point(o + Vector3(0.18, -0.24, 0.10), Vector3(0.16, 0.12, 0.06), Vector3.ZERO)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lungo := c.get_baked_length()
	var n := 160
	var prec: Array[Vector3] = []
	for i in n + 1:
		var q := float(i) / n
		var p := c.sample_baked(lungo * q, true)
		var tg := (c.sample_baked(minf(lungo * q + 0.05, lungo), true) - c.sample_baked(maxf(lungo * q - 0.05, 0.0), true)).normalized()
		var lato := tg.cross(Vector3(0.25, 0.1, 1.0).normalized()).normalized().rotated(tg, sin(q * 9.0) * 0.5)
		var w := lerpf(0.15, 0.022, pow(q, 1.6)) * (1.0 + 0.12 * sin(q * 70.0))
		var nn := lato.cross(tg).normalized()
		if i > 0:
			var q0 := float(i - 1) / n
			for v: Array in [[prec[0], prec[2], Vector2(0, q0)], [prec[1], prec[2], Vector2(1, q0)], [p + lato * w, nn, Vector2(1, q)],
					[prec[0], prec[2], Vector2(0, q0)], [p + lato * w, nn, Vector2(1, q)], [p - lato * w, nn, Vector2(0, q)]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
		prec = [p - lato * w, p + lato * w, nn]
	_nastro = MeshInstance3D.new()
	_nastro.name = "Nastro"
	_nastro.mesh = st.commit()
	_mat_nastro = ShaderMaterial.new()
	_mat_nastro.shader = load("res://shaders/apertura/nastro_lei.gdshader")
	_nastro.material_override = _mat_nastro
	_nastro.visible = false
	add_child(_nastro)
	_nastro.global_transform = Transform3D.IDENTITY
	_luce_nastro = OmniLight3D.new()
	_luce_nastro.light_color = Color(1.0, 0.28, 0.60)
	_luce_nastro.omni_range = 3.4
	_luce_nastro.visible = false
	add_child(_luce_nastro)
	_luce_nastro.global_position = o + Vector3(0.75, 0.35, 0.15)


## Il pavimento bagnato specchia la cupola accesa dal mare: una sonda sola, presa una volta appena il vetro è coperto.
func _crea_sonda() -> void:
	_sonda = ReflectionProbe.new()
	_sonda.name = "SondaDelMare"
	_sonda.size = Vector3(40.0, 11.5, 44.0)     # fin sotto la cupola: le costole restano ferro nero
	_sonda.box_projection = true
	_sonda.interior = true
	_sonda.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_sonda.max_distance = 60.0
	_sonda.intensity = 3.0
	_sonda.update_mode = ReflectionProbe.UPDATE_ONCE
	_sonda.visible = false
	add_child(_sonda)
	_sonda.global_position = Vector3(0.0, 3.4, -2.0)
	_sonda.origin_offset = Vector3(0.0, -1.5, 8.0)


func _crea_colonne() -> void:
	var forma: Shader = load("res://shaders/apertura/cascata.gdshader")
	for i in BUCHI.size():
		var b: Vector3 = BUCHI[i]
		var y := 0.0
		if absf(b.x) < 7.0 and b.z > -13.0 and b.z < 5.0:
			y = -1.6 if b.z > -6.0 else -0.8
		for fuori in [0.0, 1.0, 2.0]:
			var mi := MeshInstance3D.new()
			mi.name = "Colonna%d%s" % [i, ["", "Velo", "Spruzzi"][int(fuori)]]
			var cm := CylinderMesh.new()
			cm.cap_top = false
			cm.cap_bottom = false
			var r: float = (0.14 + 0.13 * float(LASTRE[i])) * [0.5, 1.0, 1.35][int(fuori)] * float(GROSSE[i])
			cm.top_radius = r * 1.25
			cm.bottom_radius = r
			cm.height = b.y - y + 0.3
			cm.radial_segments = 24
			cm.rings = 40
			mi.mesh = cm
			var m := ShaderMaterial.new()
			m.shader = forma
			m.set_shader_parameter(&"seme", b.x * 3.1 + b.z + fuori * 7.0)
			m.set_shader_parameter(&"fuori", fuori)
			m.set_shader_parameter(&"storta", 0.35 + 0.9 * maxf(float(GROSSE[i]) - 0.8, 0.0))
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			add_child(mi)
			mi.global_position = Vector3(b.x, (b.y + y) * 0.5 + 0.15, b.z)
			_colonne.append(m)
			_mesh_colonne.append(mi)
		# la nebbia d'acqua dove la colonna si rompe
		var fv := FogVolume.new()
		fv.name = "Spruzzo%d" % i
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		fv.size = Vector3(4.6, 3.4, 4.6) * (0.6 + 0.3 * float(LASTRE[i]))
		var fm := FogMaterial.new()
		fm.density = 0.0
		fm.albedo = Color(0.75, 0.9, 0.9)
		fm.edge_fade = 0.6
		fv.material = fm
		fv.visible = false
		add_child(fv)
		fv.global_position = Vector3(b.x, y + 0.5, b.z)
		_spruzzi.append(fv)


## Tre fotogrammi con tutto disegnato ma trasparente: le pipeline si compilano adesso, non nel momento del colpo.
func riscalda() -> void:
	_mat_guscio.set_shader_parameter(&"cresta", 0.0)
	_guscio.visible = true
	for m in _mesh_colonne:
		m.visible = true
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree() or in_corso:
			return
	_guscio.visible = false
	for m in _mesh_colonne:
		m.visible = false


func avvia() -> void:
	if in_corso or traversata == 0:
		return
	_comincia()
	t = 0.0
	vai_a(0.0)
	if ResourceLoader.exists(SUONO):
		_suono = AudioStreamPlayer.new()
		_suono.stream = load(SUONO)
		_suono.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
		add_child(_suono)
		_suono.play()


func _comincia() -> void:
	if in_corso:
		return
	in_corso = true
	if _vetro:
		_vetro_prima = _vetro.get_surface_override_material(0)
		_vetro.set_surface_override_material(0, _mat)
	for r in _luci:
		r[1] = (r[0] as Light3D).light_cull_mask
		r[2] = (r[0] as Light3D).light_volumetric_fog_energy
	_voltata = false
	if traversata >= 2:
		_crea_nastro()
	for k in ["ambient_light_color", "ambient_light_energy", "volumetric_fog_density", "volumetric_fog_albedo"]:
		_env_prima[k] = _env.get(k)


func _process(delta: float) -> void:
	if not in_corso or t < 0.0:
		return
	t += delta
	if t >= DURATA:
		finisci()
	else:
		vai_a(t)


## Tutto com'era.
func finisci() -> void:
	if not in_corso:
		return
	in_corso = false
	t = -1.0
	if _vetro:
		_vetro.set_surface_override_material(0, _vetro_prima)
	for r in _luci:
		_accendi(r, true)
	vicinanza = 0.0
	_luce_lei.visible = false
	for n: Node3D in [_nastro, _luce_nastro]:
		if n:
			n.queue_free()
	_nastro = null
	_luce_nastro = null
	if _suono and not _suono.finished.is_connected(_suono.queue_free):
		_suono.finished.connect(_suono.queue_free)
	_guscio.visible = false
	_luce.visible = false
	_tetto.visible = false
	if _ritratto:
		_ritratto.visible = false
	for d in _reti:
		d.visible = false
	for m in _mesh_colonne:
		m.visible = false
	for f in _spruzzi:
		f.visible = false
	_lampade_spente(false)
	_specchia(false)
	if _scheda_messa != 0:
		_scheda_messa = 0
		RegiaLuce.libera(1.5)
	elif not (RegiaLuce.attiva and RegiaLuce.scheda() != null):
		for k in _env_prima:
			_env.set(k, _env_prima[k])
	finita.emit()


func _exit_tree() -> void:
	finisci()


## Una luce altrui si spegne senza toccarle energia e visibilità, che altri script scrivono a ogni fotogramma.
func _accendi(r: Array, accesa: bool) -> void:
	var l := r[0] as Light3D
	if not is_instance_valid(l) or accesa != _spente.has(l):
		return
	if accesa:
		_spente.erase(l)
	else:
		_spente[l] = true
	Strati.maschera_luce(l, int(r[1]) if accesa else 0)
	l.light_volumetric_fog_energy = r[2] if accesa else 0.0


## Lei al tempo [param x]: da ovest a est, la campana fra 8 e 12, i nastri e le sei note fra 12 e 15,6, poi la colonna.
func _lei(x: float) -> void:
	var c := -60.0
	if traversata >= 2 and x >= 7.6 and x < 19.6:
		c = lerpf(-36.0, 6.0, smoothstep(7.2, 13.4, x)) if x < 12.0 else 0.0
		if x >= 12.0:
			var c12 := lerpf(-36.0, 6.0, smoothstep(7.2, 13.4, 12.0))
			c = lerpf(c12, 46.0, clampf((x - 12.0) / 5.0, 0.0, 1.0))
	var forza := smoothstep(7.6, 9.4, x) * (1.0 - smoothstep(16.0, 17.6, x)) if traversata >= 2 else 0.0
	vicinanza = forza
	for m: ShaderMaterial in [_mat, _mat_guscio]:
		m.set_shader_parameter(&"lei_c", c)
		m.set_shader_parameter(&"lei_forza", forza)
	var e := LEI_VERSO.normalized()
	_luce_lei.visible = forza > 0.0
	_luce_lei.light_energy = 38.0 * forza
	_luce_lei.global_position = CENTRO + Vector3(e.x * c * 0.8, 15.0, e.y * c * 0.8)
	_luce_lei.look_at(Vector3(e.x * c * 0.12, 0.0, 3.0), Vector3.FORWARD)
	punto_luce = _luce_lei.global_position
	if forza > 0.0:
		LuceDiLei.segnala(self, forza, punto_luce)
	# la luce cade nella colonna, il nastro sale dalla vasca, la volta, si gira verso di te, si affloscia
	var dentro := smoothstep(16.1, 16.4, x) * (1.0 - smoothstep(19.2, 20.0, x)) if traversata >= 2 else 0.0
	for j in range(COLONNA_SUA * 3, COLONNA_SUA * 3 + 3):
		_colonne[j].set_shader_parameter(&"lei", dentro)
		_colonne[j].set_shader_parameter(&"battito_giu", clampf((x - 16.1) / 0.9, 0.0, 1.0) * 0.95)
	if _nastro:
		_nastro.visible = dentro > 0.0
		_mat_nastro.set_shader_parameter(&"tempo", x)
		_mat_nastro.set_shader_parameter(&"quanto", smoothstep(16.2, 18.0, x) * 1.001)
		_mat_nastro.set_shader_parameter(&"molle", clampf((x - 19.1) / 0.9, 0.0, 1.0))
		_luce_nastro.visible = _nastro.visible
		_luce_nastro.light_energy = 2.2 * smoothstep(17.0, 17.9, x) * (1.0 - smoothstep(19.1, 19.8, x))
	if x >= 18.1 and not _voltata and bambola and bambola.has_method(&"segui_con_la_testa"):
		_voltata = true
		bambola.call(&"segui_con_la_testa", 1.0, 0.35)


func _specchia(mare: bool) -> void:
	if mare == _sonda.visible:
		return
	_sonda.visible = mare
	if mare:
		for n in get_tree().root.find_children("Sonda_Sala", "ReflectionProbe", true, false):
			if (n as ReflectionProbe).visible:
				_sonde_altrui.append(n)
	for n in _sonde_altrui:
		if is_instance_valid(n):
			n.visible = not mare
	if not mare:
		_sonde_altrui.clear()


## Neon, insegne e plafoniere: il vetro acceso delle lampade, come lo spegne il blackout.
func _lampade_spente(spente: bool) -> void:
	if spente == _lampade_giu:
		return
	_lampade_giu = spente
	for n in get_tree().get_nodes_in_group(&"look_sala"):
		if n.has_method(&"_su_luci"):
			n.call(&"_su_luci", GameState.Luci.BLACKOUT if spente else GameState.luci)
	# la lampadina del lampione invece resta accesa
	for mi: MeshInstance3D in get_parent().find_children("amb_lampione*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m and m.emission_enabled:
				if spente:
					m.set_meta(&"prima", m.emission_energy_multiplier)
					m.emission_energy_multiplier = 6.0


## La scena al tempo [param x], tutta, da sola: nessuno stato fra un istante e l'altro.
func vai_a(x: float) -> void:
	_comincia()
	# il muro d'acqua: da lontano a 1,2 s, sul vetro a 3,5, dall'altra parte a 5,5
	var fronte := -200.0
	if x >= 1.2:
		fronte = lerpf(-78.0, -14.0, pow(clampf((x - 1.2) / 2.3, 0.0, 1.0), 1.25))
	if x >= 3.5:
		fronte = lerpf(-14.0, 19.0, (x - 3.5) / 2.0)
	var cresta := lerpf(4.0, 34.0, smoothstep(1.2, 3.4, x)) if x >= 1.2 else 0.0
	var scola := clampf((x - 19.1) / 1.7, 0.0, 1.0)
	var torbido := exp(-maxf(x - 4.2, 0.0) / 0.9) * smoothstep(3.5, 4.0, x)
	var sotto := smoothstep(4.0, 5.6, x) * (1.0 - smoothstep(19.1, 20.6, x))
	var chiaro := lerpf(0.5, 1.0, smoothstep(4.6, 7.0, x))
	for m: ShaderMaterial in [_mat, _mat_guscio]:
		m.set_shader_parameter(&"tempo", x)
		m.set_shader_parameter(&"fronte", fronte)
		m.set_shader_parameter(&"cresta", cresta)
		m.set_shader_parameter(&"scola", scola)
		m.set_shader_parameter(&"torbido", torbido)
		m.set_shader_parameter(&"luce", 1.35 * chiaro * lerpf(1.0, 0.30, vicinanza))
	_guscio.visible = x >= 1.2
	_lei(x)
	var rosa := vicinanza
	_specchia(x > 5.3 and x < 19.6 and not _basso)
	# la luce del mare dondola: le reti e le ombre delle costole camminano sul pavimento
	_luce.visible = sotto > 0.0
	_tetto.visible = _luce.visible
	if _ritratto:
		_ritratto.visible = sotto > 0.0
		_ritratto.light_energy = 11.0 * sotto
	_luce.light_energy = 420.0 * sotto * chiaro * lerpf(1.0, 0.22, rosa)
	# da nord e dall'alto, come la luna di «sala» (3.1): le ombre delle costole arrivano fino alla soglia, in controluce
	var da_dove := Vector3(-0.06, 1.0, -1.0).normalized() * 34.0 + Vector3(1.3 * sin(x * 0.55), 0.0, 1.0 * cos(x * 0.43))
	_luce.global_position = CENTRO + Vector3(0.0, 1.5, 0.0) + da_dove
	_luce.global_basis = Basis.looking_at(-da_dove.normalized(), Vector3.FORWARD) * Basis(Vector3.BACK, 0.04 * x)
	for i in _reti.size():
		var gira := (0.012 * x + 0.4) * (1.0 if i == 0 else -1.7)
		_reti[i].visible = sotto > 0.0
		_reti[i].emission_energy = 0.34 * sotto * chiaro * lerpf(1.0, 0.5, rosa)
		_reti[i].modulate = Color(0.34, 0.92, 0.95).lerp(Color(1.0, 0.42, 0.72), rosa * 0.85)
		_reti[i].global_transform = Transform3D(Basis(Vector3.UP, gira).scaled(Vector3.ONE), Vector3(
				0.7 * sin(x * 0.5 + i * 2.0), 2.2, 2.0 + 0.7 * cos(x * 0.41 + i)))
	for i in BUCHI.size():
		# ogni buco comincia quando ci passa sopra il fronte
		var s := Vector2(BUCHI[i].x, BUCHI[i].z + 5.0).dot(VERSO_ONDA.normalized())
		var da := 3.5 + 2.0 * (s + 14.0) / 33.0
		var cade := clampf(pow(maxf(x - da, 0.0) / 1.35, 1.6), 0.0, 1.2)
		var stacco := clampf(pow(maxf(x - 19.3 - 0.06 * i, 0.0) / 1.3, 1.6), 0.0, 1.2)
		for j in range(i * 3, i * 3 + 3):
			_mesh_colonne[j].visible = cade > 0.0 and stacco < 1.15
			_colonne[j].set_shader_parameter(&"tempo", x)
			_colonne[j].set_shader_parameter(&"forza", 1.0)
			_colonne[j].set_shader_parameter(&"cade", cade)
			_colonne[j].set_shader_parameter(&"stacco", stacco - 0.06)
		var schizza := smoothstep(0.9, 1.1, cade) * (1.0 - smoothstep(0.7, 1.15, stacco))
		_spruzzi[i].visible = schizza > 0.0
		(_spruzzi[i].material as FogMaterial).density = 0.9 * schizza
	for r in _luci:
		_accendi(r, x < float(r[3]) or x > 20.6)
	_lampade_spente(x > 5.0 and x < 20.6)
	if RegiaLuce.attiva and RegiaLuce.scheda() != null:
		_banco_luci(x)       # nel gioco: l'ambiente lo scrive solo RegiaLuce
		return
	_env.ambient_light_color = (_env_prima["ambient_light_color"] as Color).lerp(Color(0.015, 0.085, 0.135).lerp(Color(0.030, 0.022, 0.060), rosa), sotto)
	_env.ambient_light_energy = lerpf(_env_prima["ambient_light_energy"], 1.0, sotto)
	_env.volumetric_fog_density = lerpf(_env_prima["volumetric_fog_density"], 0.0065, sotto)
	_env.volumetric_fog_albedo = (_env_prima["volumetric_fog_albedo"] as Color).lerp(Color(0.34, 0.74, 0.80).lerp(Color(0.42, 0.40, 0.62), rosa), sotto)


## Le schede della traversata sul banco di RegiaLuce: il mare, lei, di nuovo il mare; poi torna quella della sala.
func _banco_luci(x: float) -> void:
	var quale := 0
	if x >= 4.0 and x < 19.1:
		quale = 2 if x >= 7.8 and x < 16.0 and traversata >= 2 else 1
	if quale == _scheda_messa:
		return
	_scheda_messa = quale
	if quale == 0:
		RegiaLuce.libera(1.5)
		return
	var s := SchedaLuce.new()
	s.alto = Color(0.015, 0.085, 0.135) if quale == 1 else Color(0.030, 0.022, 0.060)
	s.basso = s.alto
	s.energia = 1.0
	s.esposizione = 1.0
	s.contrasto = 1.15
	s.nebbia = 0.0065
	RegiaLuce.fissa(s, 1.6)
