class_name PausaBambola
extends SkeletonModifier3D
## «Fuori bambola, dentro viva» (jilly-mente, intervento 3). Collo, testa e mani tengono la posa e poi la cambiano in un
## gesto solo, sotto i due decimi di secondo; tutto il resto dello scheletro (busto che respira, braccia, nastri) resta
## quello dell'animazione. Vale sopra ogni animazione che c'è, senza rifarne nessuna. I nastri non li tocca mai.
## Dentro c'è anche la testa inclinata: a sinistra finché gioca, dritta quando ha smesso ([member inclinata]).
## Indietro: [member quanto] = 0.

## Un gesto: di quanti radianti si è mossa la parte che si è mossa di più.
signal gesto(ampiezza: float)

const OSSA := ["collo", "testa", "mano.R", "mano.L"]
## La sinistra arriva 0,12 s dopo la destra: non è una macchina.
const RITARDI := {"mano.L": 0.12}
const INCLINA := 14.0

## 1 gioca (bambola), 0 caccia (mare).
@export_range(0.0, 1.0) var quanto := 1.0
## Quanto tiene la posa (s), a caso fra i due. Mai due gesti in meno di 1,5 s.
@export var fermo := Vector2(1.5, 4.0)
@export var mossa := 0.16
## Quanto passa oltre prima di posarsi (0 niente, 0,9 circa il 5 %).
@export var oltre := 0.9
## Sotto questa differenza non si muove.
@export var soglia := deg_to_rad(3.0)
## Testa a sinistra (gioca) o dritta (ha smesso).
var inclinata := 1.0
## Tutto fermo finché dura (s): «adesso».
var immobile := 0.0

var _ossa := PackedInt32Array()
var _ritardo := PackedFloat32Array()
var _testa := -1
var _asse := Vector3.BACK
var _da: Array[Quaternion] = []
var _a: Array[Quaternion] = []
var _t := 0.0
var _prossimo := 0.0
var _k := 10.0
var _rng := RandomNumberGenerator.new()


func prepara(sk: Skeleton3D, seme := 7) -> void:
	_rng.seed = seme
	_ossa.clear()
	_ritardo.clear()
	for n: String in OSSA:
		var i := sk.find_bone(n)
		if i >= 0:
			_ossa.append(i)
			_ritardo.append(float(RITARDI.get(n, 0.0)))
	_testa = sk.find_bone("testa")
	if _testa >= 0:
		# (l'asse lungo cui guarda il viso, nel sistema dell'osso)
		_asse = sk.get_bone_global_rest(_testa).basis.orthonormalized().inverse() * Vector3.BACK


## Un gesto adesso (se c'è qualcosa da cambiare), senza aspettare la fine della pausa.
func adesso() -> void:
	_prossimo = minf(_prossimo, _t)


func _viva(sk: Skeleton3D, k: int) -> Quaternion:
	var i := _ossa[k]
	var q := sk.get_bone_pose_rotation(i)
	if i == _testa and inclinata != 0.0:
		q = q * Quaternion(_asse.normalized(), -deg_to_rad(INCLINA) * inclinata)
	return q


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or _ossa.is_empty() or quanto <= 0.0:
		_a.clear()
		return
	_t += dt
	immobile = maxf(immobile - dt, 0.0)
	var viva: Array[Quaternion] = []
	for k in _ossa.size():
		viva.append(_viva(sk, k))
	if _a.is_empty():
		_a = viva.duplicate()
		_da = viva.duplicate()
		_prossimo = _t + _rng.randf_range(fermo.x, fermo.y)
	if _t >= _prossimo and immobile <= 0.0:
		var massimo := 0.0
		for k in _ossa.size():
			massimo = maxf(massimo, _a[k].angle_to(viva[k]))
		if massimo >= soglia:
			_da = _a.duplicate()
			_a = viva.duplicate()
			_k = 0.0
			gesto.emit(massimo)
		_prossimo = _t + _rng.randf_range(fermo.x, fermo.y)
	_k += dt
	for k in _ossa.size():
		var x := clampf((_k - _ritardo[k]) / mossa, 0.0, 1.0) - 1.0
		var e := 1.0 + (oltre + 1.0) * x * x * x + oltre * x * x
		var q := _da[k].slerp(_a[k], e)
		sk.set_bone_pose_rotation(_ossa[k], sk.get_bone_pose_rotation(_ossa[k]).slerp(q, quanto))
