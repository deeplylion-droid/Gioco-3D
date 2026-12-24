class_name GocceOcchi
extends MultiMeshInstance2D
## Le gocce sugli occhi del giocatore (prototipo di post_camera, provato su Godot 4.7.2). Un quadrato per goccia: si paga solo dove c'e'.
## Cadono per il loro peso. Quando lei e' vicina vanno verso di lei. Nel silenzio prima dell'uscita si fermano e tremano. Respinta, ricadono.
## Nel finale il punto che le chiama e' il centro dello schermo: il giocatore.
const N := 24
## Il mezzo dello schermo resta quasi libero: li' le gocce si assottigliano (il mirino si vede sempre).
const LIBERO := 0.16
var _p := PackedVector2Array(); var _v := PackedVector2Array()
var _r := PackedFloat32Array(); var _vita := PackedFloat32Array(); var _att := PackedFloat32Array(); var _coda := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()

func _init(seme := 7) -> void:
	_rng.seed = seme
	_p.resize(N); _v.resize(N)
	_r.resize(N); _vita.resize(N); _att.resize(N); _coda.resize(N)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; mm.use_custom_data = true
	var qm := QuadMesh.new(); qm.size = Vector2(2, 2); mm.mesh = qm; mm.instance_count = N
	multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://goccia_occhi.gdshader"); material = m

## Acqua in faccia: [param quante] gocce nuove, sparse, mai nel mezzo.
func bagna(quante: int, grandi := 1.0) -> void:
	for k in quante:
		var i := _vita.find(0.0)
		if i < 0: return
		var a := _rng.randf_range(0.0, TAU)
		_p[i] = (Vector2(0.5, 0.5) + Vector2(cos(a), sin(a) * 0.72) * _rng.randf_range(0.30, 0.72)).clamp(Vector2(0.02, 0.03), Vector2(0.98, 0.97))
		_v[i] = Vector2.ZERO; _r[i] = lerpf(0.006, 0.024, pow(_rng.randf(), 2.0)) * grandi; _vita[i] = 1.0; _att[i] = _rng.randf_range(0.5, 1.6); _coda[i] = 0.0

## Lei esce dall'acqua: le gocce schizzano via dal punto [param punto] (UV).
func schizza(punto: Vector2, forza := 0.9) -> void:
	for i in N:
		if _vita[i] > 0.0: _v[i] = (_p[i] - punto).normalized() * forza * _rng.randf_range(0.6, 1.0)

## Un passo. [param punto]: dove sta lei sullo schermo, in UV (anche fuori: a sinistra e' x -3). [param tiro] 0..1 quanto le chiama.
## [param fermo] 0..1 il silenzio. [param t] il tempo (s).
func passo(dt: float, punto: Vector2, tiro: float, fermo: float, t: float) -> void:
	var dim := get_viewport_rect().size
	var asp := Vector2(dim.x / dim.y, 1.0)
	for i in N:
		if _vita[i] <= 0.0:
			multimesh.set_instance_transform_2d(i, Transform2D(0.0, Vector2(-999, -999))); multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
			continue
		var verso_lei := (punto - _p[i]) * asp
		var lontano := verso_lei.length()
		var dove := verso_lei / maxf(lontano, 0.001) * clampf(lontano / 0.12, 0.0, 1.0)
		var a := Vector2(0.0, _r[i] * 5.0).lerp(dove * 0.34, tiro) * (1.0 - fermo)
		# attrito statico: le piccole restano appese, le grosse corrono; a scatti, come l'acqua vera
		if a.length() < 0.055 * _att[i] * (1.0 - 0.6 * tiro) and _v[i].length() < 0.01: _v[i] = Vector2.ZERO
		else: _v[i] = (_v[i] + a * dt * 2.0) * exp(-2.6 * dt * _att[i])
		_v[i] *= exp(-14.0 * fermo * dt)
		_p[i] += _v[i] * dt / asp
		_coda[i] = lerpf(_coda[i], clampf(_v[i].length() * 0.55 / maxf(_r[i], 0.004), 0.0, 9.0), 1.0 - exp(-5.0 * dt))
		_vita[i] = maxf(_vita[i] - dt * 0.045, 0.0)
		if not Rect2(-0.05, -0.05, 1.1, 1.1).has_point(_p[i]): _vita[i] = 0.0
		var trema := Vector2(sin(t * 61.0 + i), cos(t * 53.0 + i * 1.3)) * 0.0008 * fermo
		var verso := _v[i].normalized() if _v[i].length() > 0.004 else Vector2.DOWN
		var px := _r[i] * dim.y
		var mezzo := smoothstep(LIBERO * 0.5, LIBERO, ((_p[i] - Vector2(0.5, 0.5)) * asp).length())
		multimesh.set_instance_transform_2d(i, Transform2D(verso.orthogonal() * -px, verso * px, (_p[i] + trema) * dim))
		multimesh.set_instance_custom_data(i, Color(_r[i], _coda[i], clampf(_vita[i] * 4.0, 0.0, 1.0) * lerpf(0.35, 1.0, mezzo), fposmod(i * 0.37, 1.0)))

## Per i test: velocita' media (altezze di schermo al secondo) e distanza media da un punto (UV).
func velocita_media() -> Vector2:
	var s := Vector2.ZERO; var k := 0
	for i in N:
		if _vita[i] > 0.0: s += _v[i]; k += 1
	return s / maxi(k, 1)

func distanza_media(punto: Vector2) -> float:
	var s := 0.0; var k := 0
	for i in N:
		if _vita[i] > 0.0: s += _p[i].distance_to(punto); k += 1
	return s / maxi(k, 1)
