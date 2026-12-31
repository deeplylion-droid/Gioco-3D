class_name LuceConchiglia
extends OmniLight3D
## La lampada a conchiglia che muore: ambra, trema come una resistenza che sta per bruciarsi, ogni tanto cala quasi a
## niente e riprende. Luce e vetro vanno insieme.

@export var piena := 1.5
var vetro: StandardMaterial3D
## Per gli scatti: se non è NAN, l'intensità è ferma (0..1).
var ferma := NAN
## Quanto è accesa (0-1): la usa la scena dello squalo (il buio e i lampi, risveglio_squalo.gd); di serie 1.
var fattore := 1.0
var _t := 0.0
var _calo := 1.0
var _prossimo := 4.0


func _ready() -> void:
	light_color = Color(1.0, 0.58, 0.24)
	light_energy = piena
	omni_range = 5.5
	omni_attenuation = 1.3
	light_size = 0.05
	shadow_enabled = true
	light_volumetric_fog_energy = 0.8


func _process(delta: float) -> void:
	_t += delta
	_prossimo -= delta
	if _prossimo <= 0.0:
		_prossimo = randf_range(5.0, 12.0)
		_calo = randf_range(0.08, 0.35)
	_calo = move_toward(_calo, 1.0, delta * 0.45)
	var k := _calo * (0.88 + 0.07 * sin(_t * 31.0) + 0.05 * sin(_t * 12.7 + 1.0))
	if not is_nan(ferma):
		k = ferma
	k *= fattore
	light_energy = piena * k
	if vetro:
		vetro.emission_energy_multiplier = 2.6 * k * clampf(piena / 2.8, 0.45, 1.0)      # (una lampada più bassa ha il vetro più scuro)
