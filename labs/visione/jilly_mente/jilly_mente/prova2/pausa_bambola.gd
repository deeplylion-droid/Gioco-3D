class_name PausaBambola
extends SkeletonModifier3D
## Fuori bambola, dentro viva: collo, testa e mani tengono la posa e poi la cambiano in un gesto solo.
## Tutto il resto dello scheletro (busto che respira, braccia, nastri) resta quello dell'animazione.
signal gesto(ampiezza: float)
@export_range(0.0, 1.0) var quanto := 1.0      ## 1 gioca (bambola), 0 caccia (mare)
@export var fermo := Vector2(1.5, 4.0)          ## quanto tiene la posa (s)
@export var mossa := 0.16                       ## quanto dura il gesto (s)
@export var oltre := 0.9                        ## quanto passa oltre prima di posarsi (0 niente, 0,9 circa il 5%)
@export var soglia := deg_to_rad(3.0)           ## sotto questa differenza non si muove
var ossa: PackedInt32Array = []
var _da := {}
var _a := {}
var _t := 0.0
var _prossimo := 0.0
var _k := 1.0
var _rng := RandomNumberGenerator.new()

func prepara(sk: Skeleton3D, nomi: PackedStringArray, seme: int) -> void:
	_rng.seed = seme
	ossa.clear()
	for n in nomi:
		var i := sk.find_bone(n)
		if i >= 0:
			ossa.append(i)

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or ossa.is_empty():
		return
	_t += dt
	if _a.is_empty():
		for i in ossa:
			_a[i] = sk.get_bone_pose_rotation(i)
			_da[i] = _a[i]
	if _t >= _prossimo and _k >= 1.0:
		var massimo := 0.0
		for i in ossa:
			massimo = maxf(massimo, (_a[i] as Quaternion).angle_to(sk.get_bone_pose_rotation(i)))
		if massimo >= soglia:
			for i in ossa:
				_da[i] = _a[i]
				_a[i] = sk.get_bone_pose_rotation(i)
			_k = 0.0
			gesto.emit(massimo)
		_prossimo = _t + _rng.randf_range(fermo.x, fermo.y)
	_k = minf(1.0, _k + dt / mossa)
	var e := 1.0 + (oltre + 1.0) * pow(_k - 1.0, 3.0) + oltre * pow(_k - 1.0, 2.0)
	for i in ossa:
		var viva := sk.get_bone_pose_rotation(i)
		sk.set_bone_pose_rotation(i, viva.slerp((_da[i] as Quaternion).slerp(_a[i], e), quanto))
