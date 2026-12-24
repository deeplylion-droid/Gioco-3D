class_name LanternaCampeggio
extends Node3D
## La lanterna da campeggio del bambino col cubo (visione «bambini e squalo», interventi 2 e 5). Nasce spenta; [method accendi]
## è un clic: un guizzo, un attimo più bassa, poi sale. Sta per terra, l'origine è sotto la base. La sua ombra resta anche col
## preset basso (grafica_priorita_ombra 0): è lei che racconta com'è fatto davvero chi ha davanti.

signal accesa_ora

const MODELLO := preload("res://assets/bambini_oggetti/lanterna_campeggio.glb")

@export var accesa_all_inizio := false
@export var energia := 5.0
@export var portata := 3.4
@export var colore := Color(1.0, 0.72, 0.38)

var accesa := false
var luce: OmniLight3D
var _bulbo: StandardMaterial3D
var _vetro: StandardMaterial3D
var _corpo: BaseMaterial3D
var _k := 0.0
var _t := 0.0
var _tween: Tween


func _ready() -> void:
	var m := MODELLO.instantiate()
	add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("bulbo"):
			_bulbo = StandardMaterial3D.new()
			_bulbo.albedo_color = Color(0.9, 0.86, 0.78)
			_bulbo.emission_enabled = true
			_bulbo.emission = colore
			mi.material_override = _bulbo
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif String(mi.name).begins_with("vetro"):
			_vetro = StandardMaterial3D.new()
			_vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_vetro.albedo_color = Color(0.95, 0.88, 0.7, 0.28)
			_vetro.roughness = 0.12
			_vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
			_vetro.emission_enabled = true
			_vetro.emission = colore
			mi.material_override = _vetro
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			# (la luce è dentro: la base e le aste farebbero un'ombra enorme su tutto il pavimento)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# (la sua luce è dentro e non lo illumina: da accesa il giallo si scalda da solo)
			var orig := mi.get_active_material(0) as BaseMaterial3D
			if orig:
				_corpo = orig.duplicate() as BaseMaterial3D
				_corpo.emission_enabled = true
				_corpo.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				_corpo.emission = colore
				_corpo.emission_texture = _corpo.albedo_texture
				mi.material_override = _corpo
	luce = OmniLight3D.new()
	luce.name = "Luce"
	luce.light_color = colore
	luce.omni_range = portata
	luce.omni_attenuation = 0.75
	luce.light_size = 0.012
	luce.shadow_enabled = true
	luce.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	luce.shadow_bias = 0.03
	luce.shadow_blur = 1.6
	luce.shadow_normal_bias = 0.6
	luce.light_volumetric_fog_energy = 0.5
	luce.set_meta("grafica_priorita_ombra", 0)
	luce.position.y = 0.124
	add_child(luce)
	_metti(1.0 if accesa_all_inizio else 0.0)
	accesa = accesa_all_inizio


func accendi() -> void:
	if accesa:
		return
	accesa = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_metti, 0.0, 0.75, 0.03)
	_tween.tween_method(_metti, 0.75, 0.18, 0.09)
	_tween.tween_method(_metti, 0.18, 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	_clic()
	accesa_ora.emit()


func spegni(secondi := 0.12) -> void:
	if not accesa:
		return
	accesa = false
	if secondi > 0.0:
		_clic(0.85)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_metti, _k, 0.0, secondi)


func _clic(tono := 1.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a and is_inside_tree():
		a.call(&"suona", &"clic_lanterna", global_position + Vector3.UP * 0.15, 0.0, tono)


func _process(delta: float) -> void:
	if _k <= 0.0 or luce == null:
		return
	# (il respiro della fiammella: piano, mai uno sfarfallio)
	_t += delta
	luce.light_energy = energia * _k * (1.0 + 0.05 * sin(_t * 2.3) + 0.03 * sin(_t * 5.1 + 1.0))


func _metti(k: float) -> void:
	_k = k
	luce.visible = k > 0.001
	luce.light_energy = energia * k
	_bulbo.emission_energy_multiplier = 5.0 * k
	_vetro.emission_energy_multiplier = 0.35 * k
	if _corpo:
		_corpo.emission_energy_multiplier = 0.5 * k
