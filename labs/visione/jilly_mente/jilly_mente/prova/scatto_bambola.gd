class_name ScattoBambola
extends SkeletonModifier3D
## Tiene le ossa di sopra a scatti (bambola) e lascia fluide le altre.
signal tic(ampiezza: float)
@export_range(0.0, 1.0) var quanto := 1.0
@export var ogni := Vector2(0.55, 1.4)   # quanto sta ferma (s)
@export var scatto := 0.10               # quanto dura lo scatto (s)
@export var soglia := deg_to_rad(2.0)    # sotto questa differenza non scatta
var ossa: PackedInt32Array = []
var _da := {}
var _a := {}
var _t := 0.0
var _prossimo := 0.0
var _k := 1.0
var _rng := RandomNumberGenerator.new()

func prepara(nomi: PackedStringArray, seme: int) -> void:
	_rng.seed = seme
	var sk := get_skeleton()
	ossa.clear()
	for n in nomi:
		var i := sk.find_bone(n)
		if i >= 0:
			ossa.append(i)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or ossa.is_empty():
		return
	var dt := get_process_delta_time()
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
			tic.emit(massimo)
		_prossimo = _t + _rng.randf_range(ogni.x, ogni.y)
	_k = minf(1.0, _k + dt / scatto)
	var e := 1.0 - pow(1.0 - _k, 3.0)
	for i in ossa:
		var viva := sk.get_bone_pose_rotation(i)
		var tenuta := (_da[i] as Quaternion).slerp(_a[i], e)
		sk.set_bone_pose_rotation(i, viva.slerp(tenuta, quanto))
