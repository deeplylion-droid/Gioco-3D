class_name GocceOcchi
extends MultiMeshInstance2D
## Le gocce sugli occhi del giocatore. Cadono per il loro peso, a scatti, come l'acqua vera. Quando lei è vicina vanno
## verso di lei, sempre, anche se è dietro di te. Nel silenzio prima dell'uscita si fermano e tremano. Respinta, ricadono.
## NON MENTONO MAI, e non si spiegano mai: tutto il finale vive di questo. Chi le muove è solo Percezione.
##
##   GocceOcchi.bagna(6)             acqua in faccia: 18 riemergendo, 6 il getto contro un muro vicino, 1 dal soffitto
##   GocceOcchi.schizza(punto_uv)    l'acqua si apre lì: schizzano via
##   GocceOcchi.asciuga()            via tutte (menu, ripartenze)
##   GocceOcchi.quante()             quante ce ne sono
##
## Vivono circa 22 s: da asciutto la bussola non ce l'hai. Opzione «Gocce sugli occhi» (Grafica, "gocce_occhi").
## Un quadrato per goccia in un MultiMesh 2D: si paga solo dove c'è una goccia.

const SHADER := preload("res://addons/grafica/lente/goccia_occhi.gdshader")
const N := 24
## Al preset basso ne bastano dodici.
const N_BASSO := 12
const VITA := 22.0
## Il mezzo dello schermo resta quasi libero: lì le gocce si assottigliano (il mirino si vede sempre).
const LIBERO := 0.16
const FUORI := Vector2(-999, -999)

static var attive: GocceOcchi

## Quante al massimo (dal preset).
var massimo := N
## Dove sta lei sullo schermo in UV (anche fuori), quanto le chiama (0-1), quanto stanno ferme (0-1).
var punto := Vector2(0.5, 0.5)
var tiro := 0.0
var fermo := 0.0

var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _r := PackedFloat32Array()
var _vita := PackedFloat32Array()
var _att := PackedFloat32Array()
var _coda := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _t := 0.0


static func bagna(quante_gocce: int, grandi := 1.0) -> void:
	if attive and bool(Grafica.valore("gocce_occhi")):
		attive.metti(quante_gocce, grandi)


static func schizza(da: Vector2, forza := 0.9) -> void:
	if attive == null:
		return
	for i in N:
		if attive._vita[i] > 0.0:
			attive._v[i] = (attive._p[i] - da).normalized() * forza * attive._rng.randf_range(0.6, 1.0)


static func asciuga() -> void:
	if attive:
		attive._vita.fill(0.0)
		attive._disegna()


static func quante() -> int:
	return N - attive._vita.count(0.0) if attive else 0


func _init(seme := 7) -> void:
	name = "GocceOcchi"
	_rng.seed = seme
	_p.resize(N)
	_v.resize(N)
	_r.resize(N)
	_vita.resize(N)
	_att.resize(N)
	_coda.resize(N)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	mm.mesh = qm
	mm.instance_count = N
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func _enter_tree() -> void:
	attive = self


func _exit_tree() -> void:
	if attive == self:
		attive = null


func metti(quante_gocce: int, grandi := 1.0) -> void:
	for k in quante_gocce:
		var i := _vita.find(0.0)
		if i < 0 or quante() >= massimo:
			return
		var a := _rng.randf_range(0.0, TAU)
		_p[i] = (Vector2(0.5, 0.5) + Vector2(cos(a), sin(a) * 0.72) * _rng.randf_range(0.30, 0.72)).clamp(Vector2(0.02, 0.03), Vector2(0.98, 0.97))
		_v[i] = Vector2.ZERO
		_r[i] = lerpf(0.008, 0.032, pow(_rng.randf(), 1.7)) * grandi
		_vita[i] = 1.0
		_att[i] = _rng.randf_range(0.5, 1.6)
		_coda[i] = 0.0


func _process(delta: float) -> void:
	passo(minf(delta, 0.05))


## Un passo di [param dt] secondi.
func passo(dt: float) -> void:
	_t += dt
	if quante() == 0:
		visible = false
		return
	var dim := get_viewport_rect().size
	var asp := Vector2(dim.x / dim.y, 1.0)
	for i in N:
		if _vita[i] <= 0.0:
			continue
		var verso_lei := (punto - _p[i]) * asp
		var lontano := verso_lei.length()
		var dove := verso_lei / maxf(lontano, 0.001) * clampf(lontano / 0.12, 0.0, 1.0)
		var a := Vector2(0.0, _r[i] * 5.0).lerp(dove * 0.34, tiro) * (1.0 - fermo)
		# attrito: le piccole restano appese, le grosse corrono; a scatti, come l'acqua vera
		if a.length() < 0.055 * _att[i] * (1.0 - 0.6 * tiro) and _v[i].length() < 0.01:
			_v[i] = Vector2.ZERO
		else:
			_v[i] = (_v[i] + a * dt * 2.0) * exp(-2.6 * dt * _att[i])
		_v[i] *= exp(-14.0 * fermo * dt)
		_p[i] += _v[i] * dt / asp
		_coda[i] = lerpf(_coda[i], clampf(_v[i].length() * 0.55 / maxf(_r[i], 0.004), 0.0, 9.0), 1.0 - exp(-5.0 * dt))
		_vita[i] = maxf(_vita[i] - dt / VITA, 0.0)
		if not Rect2(-0.05, -0.05, 1.1, 1.1).has_point(_p[i]):
			_vita[i] = 0.0
	_disegna()


func _disegna() -> void:
	if not is_inside_tree():
		return
	var dim := get_viewport_rect().size
	var asp := Vector2(dim.x / dim.y, 1.0)
	visible = quante() > 0
	for i in N:
		if _vita[i] <= 0.0:
			multimesh.set_instance_transform_2d(i, Transform2D(0.0, FUORI))
			multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
			continue
		var trema := Vector2(sin(_t * 61.0 + i), cos(_t * 53.0 + i * 1.3)) * 0.0008 * fermo
		var verso := _v[i].normalized() if _v[i].length() > 0.004 else Vector2.DOWN
		var px := _r[i] * dim.y
		var mezzo := smoothstep(LIBERO * 0.5, LIBERO, ((_p[i] - Vector2(0.5, 0.5)) * asp).length())
		multimesh.set_instance_transform_2d(i, Transform2D(verso.orthogonal() * -px, verso * px, (_p[i] + trema) * dim))
		multimesh.set_instance_custom_data(i, Color(_r[i], _coda[i], clampf(_vita[i] * 4.0, 0.0, 1.0) * lerpf(0.35, 1.0, mezzo), fposmod(i * 0.37, 1.0)))


## Per i test: velocità media (altezze di schermo al secondo) e distanza media da un punto (UV).
func velocita_media() -> Vector2:
	var s := Vector2.ZERO
	var k := 0
	for i in N:
		if _vita[i] > 0.0:
			s += _v[i]
			k += 1
	return s / maxi(k, 1)


func distanza_media(da: Vector2) -> float:
	var s := 0.0
	var k := 0
	for i in N:
		if _vita[i] > 0.0:
			s += _p[i].distance_to(da)
			k += 1
	return s / maxi(k, 1)
