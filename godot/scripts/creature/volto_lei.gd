class_name VoltoLei
extends Node
## Il viso di lei: pupilla, vene, sorriso e la palpebra lenta (jilly-mente, intervento 3). Sta dentro MedusaAffacciata
## (medusa.volto). La pupilla fa salti piccoli mentre tutto il resto è fermo: è la prima cosa che ti dice che è viva.
##   medusa.volto.pupilla(0.6, 0.35)     # un punto: ti ha trovato
##   medusa.volto.palpebra_lenta()       # si fida
##   medusa.volto.sorriso(1.0, 0.8)      # l'occhio a mezzaluna, quello dello spot

const GIU := 0.9
const CHIUSA := 0.4
const SU := 0.9

## I salti della pupilla (gradi) e ogni quanto (s).
var salti := Vector2(2.0, 4.0)
var ogni := Vector2(0.5, 1.9)
## Tutto fermo, pupilla compresa.
var fermo := false
## Di quanto è spostato lo sguardo adesso (gradi, x di lato e y in alto): lo applica MedusaAffacciata.
var salto := Vector2.ZERO

var _occhio: GeometryInstance3D
var _medusa: MedusaAffacciata
var _val := {&"pupilla": 1.0, &"vene": 0.0, &"sorriso": 0.0}
var _tw := {}
var _tw_palpebra: Tween
var _t := 0.0
var _prossimo := 1.0
var _rng := RandomNumberGenerator.new()


func prepara(m: MedusaAffacciata) -> void:
	_medusa = m
	_occhio = m.get_model_instance().find_child("Medusa_Occhio", true, false) as GeometryInstance3D
	_rng.randomize()


func pupilla(v: float, secondi := 0.3) -> void:
	_vai(&"pupilla", clampf(v, 0.5, 2.0), secondi)


func vene(v: float, secondi := 1.0) -> void:
	_vai(&"vene", v, secondi)


func sorriso(v: float, secondi := 0.8) -> void:
	_vai(&"sorriso", v, secondi)


## La palpebra scende piano, resta chiusa, risale: è il suo «va tutto bene», come i gatti.
func palpebra_lenta() -> void:
	_palpebra([[1.0, GIU], [1.0, CHIUSA], [0.0, SU]])


## Chiude (1) o apre (0) la palpebra in [param secondi] e la lascia lì.
func palpebra(v: float, secondi := 0.25) -> void:
	_palpebra([[v, secondi]])


func _palpebra(passi: Array) -> void:
	if _medusa._palpebre == null:
		return
	if _tw_palpebra:
		_tw_palpebra.kill()
	_tw_palpebra = create_tween()
	var da := _medusa._chiusura
	_medusa._occhio_dritto(1.0, 0.1)
	for p: Array in passi:
		_tw_palpebra.tween_method(_medusa._imposta_chiusura, da, float(p[0]), maxf(p[1], 0.01)).set_trans(Tween.TRANS_SINE)
		da = p[0]
	if da <= 0.0:
		_tw_palpebra.tween_callback(func() -> void: _medusa._occhio_dritto(0.0, 0.2))


func _vai(che: StringName, v: float, secondi: float) -> void:
	if _tw.has(che) and _tw[che]:
		(_tw[che] as Tween).kill()
	if _occhio == null:
		return
	var tw := create_tween()
	_tw[che] = tw
	tw.tween_method(func(x: float) -> void:
		_val[che] = x
		# (col corpo vivo la pupilla e le vene le scrive CorpoVivo, che ci somma lo stato e la luce)
		if is_instance_valid(_medusa) and _medusa.vivo:
			_medusa.vivo.volto[che] = x
		elif is_instance_valid(_occhio):
			_occhio.set_instance_shader_parameter(che, x), float(_val[che]), v, maxf(secondi, 0.01)).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if fermo:
		return
	_t += delta
	if _t >= _prossimo:
		_t = 0.0
		_prossimo = _rng.randf_range(ogni.x, ogni.y)
		# (un salto, non uno scivolo; una volta su tre torna dritta su di te)
		salto = Vector2.ZERO if _rng.randf() < 0.34 else Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(salti.x, salti.y)
