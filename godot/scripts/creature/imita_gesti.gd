class_name ImitaGesti
extends SkeletonModifier3D
## Lei rifà i tuoi gesti veri (RegistroGesti): il braccio destro teso, una lancia che non c'è, la testa e il busto che
## seguono il tuo sguardo, il rinculo dei tuoi colpi. Un po' in ritardo, un po' più piccolo, e in fondo un gesto che non è tuo.
## Si mette sotto lo Skeleton3D di lei (MedusaAffacciata), dopo le altre pose:
##   var i := ImitaGesti.new(); scheletro.add_child(i)
##   i.rifai(RegistroGesti.la_piu_mossa(&"primo_zaino"))
##   i.finita.connect(...)    i.spruzzo.connect(...)   # la sua bocca fa il verso della pompa

signal finita
signal spruzzo(acceso: bool)

@export var ampiezza := 0.85
@export var ritardo := 0.15
## Alla fine: alza lo sguardo, e il braccio scende da solo (s).
@export var coda := 1.4

var peso := 0.0
var t := -1.0
var _c := {}
var _spruzza := false
var _rinculo := 0.0
var _y := 0.0
var _p := 0.0
var _ossa := {}
## Dalla spalla alla mano, com'è davvero dopo la posa (per i test: fuori di qui lo scheletro ha già rimesso le sue).
var braccio_teso := Vector3.ZERO


func rifai(clip: Dictionary) -> bool:
	if clip.is_empty():
		return false
	_c = clip
	t = 0.0
	_spruzza = false
	active = true
	return true


func smetti() -> void:
	t = -1.0
	_dal_vivo = -1.0
	_prima = -1.0


## Dal vivo: fa quello che fai tu, [param dopo] secondi dopo, allo specchio (è di fronte: la tua sinistra è la sua destra).
## Lo zero è dove guardi adesso.
var _dal_vivo := -1.0
var _zero := 0.0
var _prima := -1.0
## Quanti gesti tuoi (colpi di pompa, girate brusche) ha già rifatto dal vivo.
var rifatti := 0


func specchio(dopo := 0.5) -> void:
	_dal_vivo = dopo
	_prima = -1.0
	rifatti = 0
	active = true
	var r := RegistroGesti.quando(0.0)
	_zero = float(r.get("yaw", 0.0))


## Una volta sola, prima di te: alza la mira e spara la sua lancia che non c'è, mentre tu stai fermo.
func prima_di_te() -> void:
	_prima = 0.0


func _specchia(delta: float) -> void:
	peso = move_toward(peso, 1.0, delta / 0.6)
	var r := RegistroGesti.quando(_dal_vivo)
	if _prima >= 0.0:
		_prima += delta
		# (il gesto che fai sempre: su, due colpi, giù)
		_y = lerpf(_y, 0.0, 1.0 - exp(-8.0 * delta))
		_p = lerpf(_p, 0.10 if _prima < 1.2 else 0.0, 1.0 - exp(-9.0 * delta))
		_a_spruzzo(_prima > 0.35 and _prima < 0.62 or _prima > 0.80 and _prima < 1.02)
		return
	if r.is_empty():
		return
	var y := -wrapf(float(r.yaw) - _zero, -PI, PI)
	var prima := _y
	_y = clampf(y, -1.1, 1.1) * ampiezza
	_p = clampf(float(r.pitch), -0.9, 0.7) * ampiezza
	if absf(_y - prima) > 3.0 * delta:
		_brusca = 0.25
	elif _brusca > 0.0:
		_brusca -= delta
		if _brusca <= 0.0:
			rifatti += 1
	_a_spruzzo(float(r.getto) > 0.2)


var _brusca := 0.0


func _a_spruzzo(s: bool) -> void:
	if s != _spruzza:
		_spruzza = s
		if s:
			_rinculo = 1.0
			rifatti += 1
		spruzzo.emit(s)


func durata() -> float:
	return float(_c.n) * float(_c.dt) + ritardo + coda if not _c.is_empty() else 0.0


func _v(campo: String, quando: float) -> float:
	var a: PackedFloat32Array = _c[campo]
	var x := clampf(quando / float(_c.dt), 0.0, a.size() - 1.001)
	var i := int(x)
	return lerpf(a[i], a[mini(i + 1, a.size() - 1)], x - i)


func _physics_process(delta: float) -> void:
	if _dal_vivo >= 0.0:
		_specchia(delta)
		_rinculo *= exp(-9.0 * delta)
		return
	var lungo := float(_c.n) * float(_c.dt) if not _c.is_empty() else 0.0
	peso = move_toward(peso, 1.0 if t >= 0.0 and t < lungo + ritardo else 0.0, delta / 0.6)
	if t < 0.0:
		return
	t += delta
	var q := t - ritardo
	if q < lungo:
		_y = _v("yaw", q) * ampiezza
		_p = _v("pitch", q) * ampiezza
	else:
		_p = lerpf(_p, 0.5, 1.0 - exp(-2.5 * delta))
	var s := q >= 0.0 and q < lungo and _v("getto", q) > 0.2
	if s != _spruzza:
		_spruzza = s
		if s:
			_rinculo = 1.0
		spruzzo.emit(s)
	_rinculo *= exp(-9.0 * delta)
	if t >= durata():
		t = -1.0
		finita.emit()


## Il punto dove tiene la mano, nello spazio dello scheletro, per lo sguardo (_y, _p): per i test.
func bersaglio_mano(sk: Skeleton3D) -> Vector3:
	var spalla := sk.get_bone_global_pose(_osso(sk, "braccio.R")).origin
	return spalla + _dir() * _lungo(sk) * (0.9 - 0.16 * _rinculo) + Vector3(0.06, 0.05 * _rinculo, 0.0)


func _dir() -> Vector3:
	# (lei guarda verso +Z del suo scheletro; il tuo sinistra è il suo sinistra)
	return Vector3(sin(_y) * cos(_p), sin(_p), cos(_y) * cos(_p)).normalized()


func _osso(sk: Skeleton3D, n: String) -> int:
	if not _ossa.has(n):
		_ossa[n] = sk.find_bone(n)
	return _ossa[n]


func _lungo(sk: Skeleton3D) -> float:
	return sk.get_bone_global_rest(_osso(sk, "braccio.R")).origin.distance_to(sk.get_bone_global_rest(_osso(sk, "avambraccio.R")).origin) \
			+ sk.get_bone_global_rest(_osso(sk, "avambraccio.R")).origin.distance_to(sk.get_bone_global_rest(_osso(sk, "mano.R")).origin)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or peso <= 0.001:
		return
	var w := peso * peso * (3.0 - 2.0 * peso)
	_gira(sk, "petto", _y * 0.3 * w, -_p * 0.15 * w)
	_gira(sk, "collo", _y * 0.25 * w, -_p * 0.25 * w)
	_gira(sk, "testa", _y * 0.35 * w, -_p * 0.5 * w)
	var b := _osso(sk, "braccio.R")
	var g := _osso(sk, "avambraccio.R")
	var m := _osso(sk, "mano.R")
	var gb := sk.get_bone_global_pose(b)
	var gg := sk.get_bone_global_pose(g)
	var gm := sk.get_bone_global_pose(m)
	var s := gb.origin
	var a := s.distance_to(gg.origin)
	var c := gg.origin.distance_to(gm.origin)
	var dove := gm.origin.lerp(bersaglio_mano(sk), w)
	var d := clampf(s.distance_to(dove), 0.05, a + c - 0.002)
	var u := (dove - s).normalized()
	# il gomito in fuori e in basso, come chi regge una lancia
	var polo := Vector3(-0.6, -1.0, 0.1)
	polo = (polo - u * polo.dot(u)).normalized()
	var ca := clampf((a * a + d * d - c * c) / (2.0 * a * d), -1.0, 1.0)
	var e := s + a * (u * ca + polo * sqrt(1.0 - ca * ca))
	var h := s + u * d
	sk.set_bone_global_pose(b, Transform3D(Basis(Quaternion((gg.origin - s).normalized(), (e - s).normalized())) * gb.basis, s))
	var gg2 := sk.get_bone_global_pose(g)
	var gm2 := sk.get_bone_global_pose(m)
	sk.set_bone_global_pose(g, Transform3D(Basis(Quaternion((gm2.origin - gg2.origin).normalized(), (h - e).normalized())) * gg2.basis, gg2.origin))
	braccio_teso = sk.get_bone_global_pose(m).origin - s


func _gira(sk: Skeleton3D, nome: String, giro: float, su: float) -> void:
	var i := _osso(sk, nome)
	if i < 0:
		return
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, su) * g.basis, g.origin))
