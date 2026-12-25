class_name VaschettaLuce
extends Node3D
## La vaschetta è l'unica luce (docs/visione/reparti/interni.md, intervento 10). Quando torni con la pompa in spalla la lampada dei
## tornelli fa tic e muore: resta una medusina accesa nell'acqua, con la sua rete di luce sul soffitto. Per passare la
## aspiri, e la luce ti viene in mano. Dopo 40 s fermi al buio la lampada torna al 30%.

signal morta

@export var muore := true

const AIUTO := 40.0
const FORZA := 1.5
const RETE := 16.0
const ALTA := 0.60          # m, il lume sopra di lei
const TURCHESE := Color(0.22, 0.95, 0.88)

var spenta := false
var _interni: Node3D
var _lampada: Node3D
var _luce_lampada: Light3D
var _vetro: ShaderMaterial
var _latte: SpotLight3D
var _latte_piena := 0.0
var _medusine: Medusine
var _luce: OmniLight3D
var _rete: SpotLight3D
var _vasca: WaterTank
var _t := 0.0
var _al_buio := 0.0
var _forza_vetro := 1.0


func prepara(interni: Node3D, vetro: ShaderMaterial, latte: SpotLight3D) -> void:
	_interni = interni
	_lampada = interni.get_node_or_null(^"LampadaTornelli") as Node3D
	_vetro = vetro
	_latte = latte
	_vasca = interni.get_node_or_null(^"Acqua/VascaLavapiedi") as WaterTank
	add_to_group(&"persist")


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if _interni == null or p == null:
		return
	var q := _interni.to_local(p.global_position)
	if muore and not spenta and p.water_pack and p.water_pack.equipped and q.x > 8.5 and q.x < 10.9 and q.z < -11.3 and q.z > -20.5:
		spegni()
	if spenta:
		_nuota(delta, q)


func spegni(subito := false) -> void:
	if spenta:
		return
	spenta = true
	if _lampada:
		_lampada.call(&"spegni", not subito)
		if not subito:
			Audio.suona(&"neon_scintilla", _lampada.global_position, -4.0)
			Audio.suona(&"nave_tic", _lampada.global_position, 0.0)
	_tubi_morti(true)
	if _latte:
		_latte_piena = _latte.light_energy
	_accendi_medusina()
	var t := create_tween().set_parallel(true)
	t.tween_method(func(k: float) -> void:
		_forza_vetro = k
		if _vetro:
			_vetro.set_shader_parameter(&"forza", k)
			_vetro.set_shader_parameter(&"luce", Color(0.80, 0.93, 1.0).lerp(TURCHESE, 1.0 - k))
			_vetro.set_shader_parameter(&"lampada", Vector3(9.7, 2.17, -13.4).lerp(Vector3(9.7, 0.1, -13.4), 1.0 - k))
		if _latte:
			_latte.light_energy = _latte_piena * k
			_latte.light_color = Color(0.80, 0.92, 1.0).lerp(TURCHESE, 1.0 - k), 1.0, 0.16, 0.01 if subito else 0.5)
	morta.emit()


## Il tubo morto è vetro grigio: bianco com'è prendeva la rete della medusina e si specchiava nell'acqua come una macchia.
func _tubi_morti(si: bool) -> void:
	if _lampada == null:
		return
	var grigio: StandardMaterial3D = null
	if si:
		grigio = StandardMaterial3D.new()
		grigio.albedo_color = Color(0.07, 0.08, 0.08)
		grigio.roughness = 0.35
	for m in _lampada.find_children("*tubi*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = grigio


func _accendi_medusina() -> void:
	if _vasca == null or _medusine:
		return
	_medusine = Medusine.new()
	_medusine.name = "MedusinaVaschetta"
	_medusine.vasca = _vasca
	_medusine.numero = 1
	_medusine.colori = PackedColorArray([TURCHESE])
	_medusine.diametro = 0.17
	_medusine.luminosita = 7.0
	_medusine.luminosita_alone = 0.8
	_medusine.alone = 0.5
	_medusine.attenuazione = 0.1
	_medusine.spinta = 0.05
	_interni.add_child(_medusine)
	# la luce vera: una sull'acqua, una verso l'alto con la rete delle onde sul soffitto
	_luce = OmniLight3D.new()
	_luce.name = "LuceMedusina"
	_luce.light_color = TURCHESE
	_luce.light_energy = FORZA
	_luce.light_specular = 0.0        # (il suo riflesso nell'acqua era una macchia bianca, e lei spariva)
	_luce.omni_range = 5.5
	_luce.omni_attenuation = 1.1
	_luce.shadow_enabled = true
	_luce.light_volumetric_fog_energy = 0.8
	add_child(_luce)
	_rete = SpotLight3D.new()
	_rete.name = "ReteMedusina"
	_rete.light_color = TURCHESE
	_rete.light_energy = RETE
	_rete.spot_range = 4.5
	_rete.spot_angle = 58.0
	_rete.spot_attenuation = 0.6
	_rete.light_projector = _caustiche()
	# (chi sta davanti la ferma: senza ombra gli passava attraverso e finiva sul soffitto dietro di lui. L'ombra la tiene a tutti i
	# preset, come la lanterna: è l'unica luce della stanza, e senza ombra al basso perdeva anche il disegno)
	_rete.shadow_enabled = true
	_rete.shadow_bias = 0.03
	_rete.set_meta(&"grafica_priorita_ombra", 0)
	add_child(_rete)
	_rete.rotation = Vector3(PI / 2.0, 0, 0)


## La rete delle onde proiettata: bordi di celle, disegnata una volta.
static func _caustiche() -> Texture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.frequency = 0.028
	n.seed = 7
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 14.0
	n.domain_warp_frequency = 0.012
	var im := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var d := clampf(n.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
			var v := pow(1.0 - clampf(d * 1.75, 0.0, 1.0), 3.0) * 1.6
			var r := Vector2(x - 128, y - 128).length() / 128.0
			v = minf(1.0, 0.03 + v) * smoothstep(1.0, 0.55, r)
			im.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(im)


func _nuota(delta: float, q: Vector3) -> void:
	_t += delta
	var in_acqua := _medusine != null and _medusine.in_acqua() > 0
	var forza := 1.0 if in_acqua else 0.0
	if _medusine and in_acqua:
		var ps := _medusine.posizioni()
		if not ps.is_empty():
			var m := ps[0]
			_luce.global_position = _luce.global_position.lerp(m + Vector3(0, ALTA, 0), 0.12) if _luce.light_energy > 0.01 else m + Vector3(0, ALTA, 0)
			_rete.global_position = Vector3(m.x, m.y + 0.32, m.z)     # sopra il pelo: da sotto bruciava di bianco la schiuma
			_rete.rotation = Vector3(PI / 2.0 + 0.05 * sin(_t * 0.9), 0.05 * sin(_t * 0.7), _t * 0.05)
	if _luce:
		var resp := 0.88 + 0.12 * sin(_t * 2.4)
		_luce.light_energy = lerpf(_luce.light_energy, FORZA * forza * resp, minf(1.0, delta * 5.0))
		_rete.light_energy = lerpf(_rete.light_energy, RETE * forza * resp * Grafica.forza_senza_sagoma(_rete, 0.2), minf(1.0, delta * 5.0))
		_rete.visible = _rete.light_energy > 0.01     # (aspirata: niente ombra da ridisegnare)
	# chi non capisce non resta al buio: dopo 40 s fra la vaschetta e il tornello la lampada torna, al 30%
	if q.x > 8.5 and q.x < 10.9 and q.z < -11.3 and q.z > -16.6:
		_al_buio += delta
	if _al_buio > AIUTO and _lampada and _lampada.has_method(&"accendi") and not _lampada.has_meta(&"aiuto"):
		_lampada.set_meta(&"aiuto", true)
		var en: Array[float] = []
		for e in _lampada.get(&"_energie"):
			en.append(float(e) * 0.3)
		_lampada.set(&"_energie", en)
		_tubi_morti(false)
		_lampada.call(&"accendi", 0)


func save_state() -> Dictionary:
	return {"spenta": spenta}


func load_state(d: Dictionary) -> void:
	if bool(d.get("spenta", false)):
		spegni(true)
