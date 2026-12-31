class_name VetrataPozze
extends Node3D
## «La vetrata» (squadra infermeria, 24 dicembre): le venticinque pozze fanno luce da sotto. Sul soffitto si proiettano i
## venticinque quadrati di colore, tremando con l'acqua; sui muri sale la loro somma; nell'aria ci sono le colonne.
## Ogni colore tolto porta via i suoi quadrati e una parte dei neon: ogni passo verso l'uscita toglie luce. Dove nuota
## lei il quadrato diventa rosa e si gonfia: il soffitto è la mappa di dove sta.
## Non sa niente dell'enigma: legge i livelli delle pozze (EnigmaPozze) e dov'è la luce di lei (AcquaDiLei) e scrive un
## array di 25 colori nei materiali della stanza, che sono quelli di StanzaPozze con lo stesso aspetto più questa luce.
## Per tornare a prima: [member attiva] falso prima di costruire la stanza.

const PARETE := preload("res://shaders/pozze/pozze_parete.gdshader")
const VELO := preload("res://shaders/pozze/pozze_velo.gdshader")
const ARIA := preload("res://shaders/pozze/pozze_aria.gdshader")
const N := 5
## Il rosa di lei nell'acqua (lineare).
const ROSA_LEI := Vector3(1.0, 0.10, 0.42)

## Quanto riflettono la vetrata (nell'ordine dei materiali di StanzaPozze: piastrelle dei muri, delle vasche, intonaco,
## soffitto, grata, cemento).
const LUCIDI := {0: 1.0, 1: 0.25, 4: 3.6}

static var attiva := true

## I colori della luce (lineari), della stessa tinta dell'acqua, con circa la stessa luminosità: il bianco latte non deve
## mangiarsi gli altri.
const LUCE := {
	WaterMix.ARANCIONE: Vector3(1.0, 0.24, 0.004),
	WaterMix.ROSA: Vector3(0.95, 0.17, 0.42),
	WaterMix.VIOLA: Vector3(0.36, 0.055, 1.05),
	WaterMix.TURCHESE: Vector3(0.0, 0.54, 0.42),
	WaterMix.BIANCO_LATTE: Vector3(0.50, 0.46, 0.36),
}

## (30 dicembre: la stanza è chiara come nella 0.6.1 e non di più; a 1 e 0,6 le pozze la passavano)
@export var forza := 0.85
## Quanto fanno luce le pozze stesse (il scatter_ambient dell'acqua, 0,32 prima).
@export var luce_acqua := 0.45
@export var energia_neon := 0.36
## Il pelo che si gonfia dove passa lei (m).
@export var gonfio := 0.03

var enigma: EnigmaPozze
var neon: Array[Node3D] = []
var mano: ManoSoffitto

var _mat: Array[ShaderMaterial] = []
var _pozze := PackedVector4Array()
var _scritte := PackedVector4Array()
var _lei := PackedFloat32Array()
var _vicina: OmniLight3D
var _luci: Array[OmniLight3D] = []
var _nebbia: FogVolume
var _mat_aria: ShaderMaterial
var _gonfie := {}


## Mette la vetrata nella stanza [param stanza] già costruita (coi materiali [param materiali]) con l'enigma
## [param e] e le plafoniere [param plafoniere] (Neon).
static func metti(stanza: Node3D, e: EnigmaPozze, materiali: Array, plafoniere: Array[Node3D], arredo: Node3D) -> VetrataPozze:
	var v := VetrataPozze.new()
	v.name = "Vetrata"
	v.add_to_group(&"vetrata_pozze")
	v.enigma = e
	v.neon = plafoniere
	stanza.add_child(v)
	v._materiali(stanza, materiali, arredo)
	v._crea_luci()
	v._acqua()
	if ManoSoffitto.attiva:
		v.mano = ManoSoffitto.new()
		v.mano.name = "ManoSoffitto"
		v.add_child(v.mano)
		v.mano.prepara(e, v._mat.filter(func(m): return m != v._mat_aria))
	v._aggiorna(1.0)
	return v


func _init() -> void:
	_pozze.resize(N * N)
	_scritte.resize(N * N)
	_lei.resize(N * N)


func _materiali(stanza: Node3D, materiali: Array, arredo: Node3D) -> void:
	var nuovi := {}
	for m: StandardMaterial3D in materiali:
		var s := ShaderMaterial.new()
		s.shader = PARETE
		s.set_shader_parameter(&"albedo_tex", m.albedo_texture)
		s.set_shader_parameter(&"normal_tex", m.normal_texture)
		s.set_shader_parameter(&"ruvido_tex", m.roughness_texture)
		var t := m.albedo_color.srgb_to_linear()
		s.set_shader_parameter(&"tinta", Vector3(t.r, t.g, t.b))
		s.set_shader_parameter(&"scala", m.uv1_scale.x)
		s.set_shader_parameter(&"ruvido", m.roughness)
		s.set_shader_parameter(&"metallo", m.metallic)
		s.set_shader_parameter(&"ruvido_verde", m.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
		s.set_shader_parameter(&"lucido", float(LUCIDI.get(materiali.find(m), 0.0)))
		nuovi[m] = s
		_mat.append(s)
	for mi: MeshInstance3D in stanza.find_children("*", "MeshInstance3D", true, false):
		if nuovi.has(mi.material_override):
			mi.material_override = nuovi[mi.material_override]
	var velo := ShaderMaterial.new()
	velo.shader = VELO
	_mat.append(velo)
	if arredo:
		for mi: MeshInstance3D in arredo.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = velo
	_mat_aria = ShaderMaterial.new()
	_mat_aria.shader = ARIA
	_nebbia = FogVolume.new()
	_nebbia.name = "Colonne"
	_nebbia.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_nebbia.size = Vector3(8.0, 3.6, 8.0)
	_nebbia.position = Vector3(0, 1.8, 0)
	_nebbia.material = _mat_aria
	add_child(_nebbia)
	_mat.append(_mat_aria)
	var inv := enigma.global_transform.affine_inverse()
	for s in _mat:
		s.set_shader_parameter(&"mondo_a_griglia", inv)
		s.set_shader_parameter(&"forza", forza)


## Due luci bianche invece di quattro (una per fila di plafoniere, vanno coi neon) e una colorata che sta vicino al
## giocatore: tinge la lancia, il guanto e la mano di lei col colore delle pozze che ha intorno.
func _crea_luci() -> void:
	for k in 2:
		var o := OmniLight3D.new()
		o.name = "LuceNeon%d" % (k + 1)
		o.light_color = Color(0.86, 0.97, 0.95)
		o.light_energy = 0.0
		o.omni_range = 7.5
		o.omni_attenuation = 1.2
		o.shadow_enabled = k == 0
		o.set_meta(&"risveglio_ignora", true)
		add_child(o)
		_luci.append(o)
	_vicina = OmniLight3D.new()
	_vicina.name = "LucePozze"
	_vicina.omni_range = 3.2
	_vicina.omni_attenuation = 0.8
	_vicina.light_specular = 1.6
	_vicina.shadow_enabled = false
	_vicina.set_meta(&"risveglio_ignora", true)
	add_child(_vicina)


func _acqua() -> void:
	var stili := {}
	for t in enigma.pozze():
		var b := t.get_node_or_null(^"Acqua") as WaterBody
		if b == null or b.style == null:
			continue
		if not stili.has(b.style):
			var s := b.style.duplicate() as WaterStyle
			s.scatter_ambient = luce_acqua * (0.75 if t.fill_pigment == WaterMix.BIANCO_LATTE else 1.0)
			# (più limpida: si vedono le piastrelle del fondo accese, con le caustiche. Quando c'è lei LeiPozze la fa opaca)
			var bianca := t.fill_pigment == WaterMix.BIANCO_LATTE
			s.turbidity *= 0.5 if bianca else 0.32
			s.absorption *= 0.55
			s.wave_strength_a = 0.09
			s.wave_strength_b = 0.075
			s.refraction_strength = 0.3
			stili[b.style] = s
		b.style = stili[b.style]


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_aggiorna(delta)


## Quanti neon restano accesi con [param tolti] colori tolti.
static func neon_accesi(tolti: int) -> int:
	return [4, 2, 1, 0][clampi(tolti, 0, 3)]


func _aggiorna(delta: float) -> void:
	_leggi_lei(delta)
	var ps := enigma.pozze()
	var somma := Vector3.ZERO
	var t_acqua := Time.get_ticks_msec() * 0.001
	for i in ps.size():
		var t := ps[i]
		var pieno := clampf(t.fill / maxf(enigma.pieno, 0.01), 0.0, 1.0)
		var c: Vector3 = LUCE.get(t.fill_pigment, Vector3.ONE * 0.3)
		# (respira appena, ogni pozza per conto suo)
		c *= pow(pieno, 0.7) * (1.0 + 0.07 * sin(t_acqua * 0.7 + i * 2.4))
		var k := _lei[i] * pieno
		c = c.lerp(ROSA_LEI * 1.7, k)
		_pozze[i] = Vector4(c.x, c.y, c.z, k)
		somma += c
		_gonfia(t, k)
	if _pozze != _scritte:
		_scritte = _pozze.duplicate()
		for m in _mat:
			m.set_shader_parameter(&"pozze", _pozze)
			if m != _mat_aria:
				m.set_shader_parameter(&"media", somma / 25.0 * 5.0)
	_neon()
	_luce_vicina()


## Quanto lei è sotto ogni pozza adesso: dalla sua luce vera (la stessa che si vede nell'acqua).
func _leggi_lei(delta: float) -> void:
	var a: AcquaDiLei = enigma.lei.acqua if enigma.lei else null
	var qui := a != null and AcquaDiLei.chi_la_usa() == a and AcquaDiLei._luce != null \
			and is_instance_valid(AcquaDiLei._luce) and AcquaDiLei._luce.visible
	var p := enigma.to_local(AcquaDiLei._luce.global_position) if qui else Vector3.ZERO
	var e := clampf(AcquaDiLei._luce.light_energy / maxf(a.luce_sotto() * 0.85, 0.01), 0.0, 1.0) if qui else 0.0
	for i in N * N:
		var c := Vector2((i % N - 2) * enigma.passo, (i / N - 2) * enigma.passo)
		var d := Vector2(p.x, p.z).distance_to(c)
		var v := e * (1.0 - smoothstep(0.35, 1.05, d)) if qui else 0.0
		_lei[i] = move_toward(_lei[i], v, delta * 2.5)


func _gonfia(t: WaterTank, k: float) -> void:
	var prima: float = _gonfie.get(t, 0.0)
	if absf(prima - k) < 0.01 and not (k < 0.01 and prima > 0.0):
		return
	var b := t.get_node_or_null(^"Acqua") as WaterBody
	if b == null or t.fill < enigma.pieno - 0.02:
		return
	# (lo slot 1 è anche dell'aspirazione: sulla pozza che si aspira non si tocca, e lì il livello è già sceso)
	if k < 0.01:
		_gonfie.erase(t)
		b.clear_flow(1)
	else:
		_gonfie[t] = k
		b.set_flow(1, t.global_position, 3.0, k, 0.0, -gonfio, 0.0, 0.0)


func _neon() -> void:
	var accesi := neon_accesi(enigma.tolti.size() + enigma.svuotando.size())
	# (quello accanto alla porta stagna è l'ultimo a morire)
	for i in neon.size():
		var n := neon[i] as Neon
		var su := i < accesi
		if su and n.modalita == Neon.Modalita.SPENTO:
			n.accendi()
		elif not su and n.modalita != Neon.Modalita.SPENTO:
			n.spegni()
	for k in 2:
		var e := 0.0
		var p := Vector3.ZERO
		for i in neon.size():
			if i % 2 == k:
				var l := (neon[i] as Neon).livello
				e += l
				p += neon[i].position * l
		_luci[k].visible = e > 0.02
		_luci[k].light_energy = energia_neon * e
		if e > 0.02:
			_luci[k].position = p / e + Vector3(0, -1.0, 0)


func _luce_vicina() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_vicina.visible = false
		return
	var p := enigma.to_local(cam.global_position)
	if absf(p.x) > 5.0 or absf(p.z) > 5.0 or absf(p.y) > 5.0:
		_vicina.visible = false
		return
	var c := luce_in(p)
	var m := maxf(maxf(c.x, c.y), c.z)
	_vicina.visible = m > 0.01
	if m <= 0.01:
		return
	_vicina.light_color = Color(c.x / m, c.y / m, c.z / m).linear_to_srgb()
	_vicina.light_energy = minf(m * 1.4, 2.4)
	# dal basso, appena verso le pozze, e di lato alla lancia: prende il fianco che il giocatore vede
	var verso := Vector3(-p.x, 0.0, -p.z).limit_length(0.25)
	var lato := -cam.global_basis.x * 0.55
	_vicina.global_position = enigma.to_global(Vector3(p.x + verso.x, maxf(p.y - 0.75, 0.3), p.z + verso.z)) + lato


## Il colore della luce delle pozze nel punto [param p] (griglia), come nello shader.
func luce_in(p: Vector3) -> Vector3:
	var c := Vector3.ZERO
	for i in N * N:
		var l := Vector3((i % N - 2) * 1.1, 0.0, (i / N - 2) * 1.1) - p
		# (la quarta potenza: comandano le due o tre pozze più vicine, se no sarebbe sempre lo stesso malva)
		var d2 := l.length_squared() + 0.4
		c += Vector3(_pozze[i].x, _pozze[i].y, _pozze[i].z) * 3.0 / (d2 * d2)
	return c


## Le intensità scritte adesso (test e collaudo).
func valori() -> PackedVector4Array:
	return _pozze
