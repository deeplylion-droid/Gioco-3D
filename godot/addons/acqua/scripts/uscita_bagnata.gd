class_name UscitaBagnata
extends Node3D
## Lei esce bagnata (figlio di LinguaAcqua). Non guarda i tempi delle animazioni: guarda dov'è la sua testa rispetto al
## pelo, così vale per ogni uscita, intera o respinta.
## - la testa buca il pelo salendo: per due decimi il viso è sotto un lenzuolo d'acqua, poi si strappa; corona, schiuma,
##   tre onde larghe che vanno a sbattere sui bordi;
## - resta su: gocciola, e ogni goccia fa il suo cerchio;
## - la testa ripassa il pelo scendendo: lo schizzo del ritorno, e la scia rosa che resta una quarantina di secondi.
## Interruttore: UscitaBagnata.attiva = false.

signal bucata(punto: Vector3)
signal richiusa(punto: Vector3)

const LENZUOLO := preload("res://addons/acqua/shaders/lenzuolo.gdshader")
const RUMORE := preload("res://addons/acqua/textures/noise_rgba.png")
## Da quanto sotto il pelo la testa comincia ad alzare il lenzuolo, e quando si strappa (m sopra il pelo).
const LENZUOLO_DA := -0.10
const STRAPPA_A := 0.42
const STRAPPO_DURA := 0.18
const RAGGIO_TESTA := 0.8
const GOCCIOLA_PER := 6.0

## Spenta finché la resa non è finita (tappa B): si accende da qui.
static var attiva := false

var _quota := 0.0
var _sopra := false
var _visti := 0
var _strappo := -1.0
var _gocciola := 0.0
var _prossima_goccia := 0.0
var _onde := 0
var _onda_t := 0.0
var _onda_punto := Vector3.ZERO
var _onda_forza := 0.0
var _velo: MeshInstance3D
var _velo_mat: ShaderMaterial
var _schizzo: SchizzoTuffo
var _cola: GPUParticles3D


func _ready() -> void:
	top_level = true
	_velo_mat = ShaderMaterial.new()
	_velo_mat.shader = LENZUOLO
	_velo_mat.set_shader_parameter(&"rumore", RUMORE)
	_velo = MeshInstance3D.new()
	_velo.name = "Lenzuolo"
	var m := SphereMesh.new()
	m.radius = RAGGIO_TESTA
	m.height = RAGGIO_TESTA
	m.is_hemisphere = true
	m.radial_segments = 32
	m.rings = 16
	_velo.mesh = m
	_velo.material_override = _velo_mat
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_velo.visible = false
	add_child(_velo)
	_schizzo = SchizzoTuffo.new()
	add_child(_schizzo)
	_cola = GPUParticles3D.new()
	_cola.name = "Cola"
	_cola.amount = 140
	_cola.lifetime = 0.8
	_cola.randomness = 0.6
	_cola.emitting = false
	_cola.draw_pass_1 = SchizzoTuffo._goccia(0.009, 0.10)
	_cola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cola.visibility_aabb = AABB(Vector3(-3, -7, -3), Vector3(6, 9, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.55, 0.9, 0.4)
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	pm.direction = Vector3.DOWN
	pm.spread = 12.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_cola.process_material = pm
	add_child(_cola)


## A ogni fotogramma mentre lei è fuori o sta per esserlo: [param testa] nel mondo, [param quota] il pelo.
func guarda(testa: Vector3, quota: float, delta: float) -> void:
	_quota = quota
	if not attiva:
		_velo.visible = false
		_cola.emitting = false
		return
	var h := testa.y - quota
	# (nei primi fotogrammi dell'uscita la posizione dell'occhio è ancora quella dell'ultima volta)
	if _visti < 3:
		_visti += 1
		_sopra = h > 0.0
		return
	# il lenzuolo: su con la testa, intero finché non supera STRAPPA_A
	if _strappo < 0.0 and h > LENZUOLO_DA and not _sopra:
		_strappo = 0.0
	if _strappo >= 0.0:
		_velo.visible = true
		_velo.global_position = Vector3(testa.x, testa.y - RAGGIO_TESTA * 0.35, testa.z)
		if h > STRAPPA_A:
			_strappo += delta / STRAPPO_DURA
		_velo_mat.set_shader_parameter(&"quota", quota)
		_velo_mat.set_shader_parameter(&"strappo", clampf(_strappo, 0.0, 1.0))
		if _strappo >= 1.0 or h < LENZUOLO_DA - 0.1:
			_strappo = -1.0
			_velo.visible = false
	if not _sopra and h > 0.05:
		_sopra = true
		_rompi(testa, 1.0)
		_gocciola = GOCCIOLA_PER
		bucata.emit(testa)
	elif _sopra and h < -0.05:
		_sopra = false
		_gocciola = 0.0
		_rompi(testa, 0.7)
		richiusa.emit(testa)
	_cola.global_position = testa - Vector3(0.0, 0.7, 0.0)
	_cola.emitting = _gocciola > 0.0 and _sopra
	if _gocciola > 0.0:
		# un velo che scroscia, poi una goccia alla volta
		_cola.amount_ratio = lerpf(0.04, 1.0, pow(clampf((_gocciola - GOCCIOLA_PER + 1.6) / 1.6, 0.0, 1.0), 1.5))
		_goccia(testa, delta)


## Lei è andata via (o non c'è): la prossima volta si ricomincia da capo.
func dimentica() -> void:
	_visti = 0
	_strappo = -1.0
	_gocciola = 0.0
	if _velo:
		_velo.visible = false
		_cola.emitting = false


func _rompi(testa: Vector3, k: float) -> void:
	var p := Vector3(testa.x, _quota, testa.z)
	var w := _massa(p)
	_schizzo.schizza(p, k, w == null or w.ripple_sim == null)
	if w:
		w.add_impulse(p, 0.6, -0.035 * k, 0.8, 0.45)
		w.add_impulse(p, 1.3, -0.02 * k, 0.5, 0.6)
	_onde = 3
	_onda_t = 0.0
	_onda_punto = p
	_onda_forza = k


func _process(delta: float) -> void:
	if _onde <= 0:
		return
	_onda_t -= delta
	if _onda_t > 0.0:
		return
	_onda_t = 0.12
	var w := _massa(_onda_punto)
	if w:
		w.add_impulse(_onda_punto, 0.9, (0.022 if _onde % 2 == 1 else -0.02) * _onda_forza, 0.35, 0.9)
	_onde -= 1


func _goccia(testa: Vector3, delta: float) -> void:
	_gocciola -= delta
	_prossima_goccia -= delta
	if _prossima_goccia > 0.0:
		return
	# fitte appena esce, poi una alla volta
	_prossima_goccia = randf_range(0.03, 0.09) if _gocciola > GOCCIOLA_PER - 1.2 else randf_range(0.18, 0.5)
	var p := Vector3(testa.x + randf_range(-0.7, 0.7), _quota, testa.z + randf_range(-0.7, 0.7))
	var w := _massa(p)
	if w:
		w.add_impulse(p, 0.07, -0.012, 0.0, 0.5)


func _massa(p: Vector3) -> Node:
	return WaterManager.get_body_at(p, 0.3)
