class_name PosaMinaccia
extends SkeletonModifier3D
## Quello che la posa di minaccia (inseguimento/incombe*) chiede al gioco:
## - la testa inclinata troppo resta inclinata anche mentre ti segue (lo sguardo, LookAtModifier3D, la raddrizzerebbe);
## - le braccia un po' più lunghe di quanto ricordavi, e le mani più grandi con loro: crescono in [constant ENTRA] secondi.
## Lo crea MedusaAffacciata, subito dopo lo sguardo della testa.
const LUNGHE := 1.12
const ENTRA := 0.7

var _ap: AnimationPlayer
var _sguardo: LookAtModifier3D
var _testa := -1
var _braccia := PackedInt32Array()
var _avanti := Vector3.UP
var _su := Vector3.UP
var _k := 0.0


func prepara(sk: Skeleton3D, ap: AnimationPlayer, sguardo: LookAtModifier3D) -> void:
	_ap = ap
	_sguardo = sguardo
	_testa = sk.find_bone("testa")
	for n in ["braccio.L", "braccio.R"]:
		_braccia.append(sk.find_bone(n))
	var rb := sk.get_bone_global_rest(_testa).basis.orthonormalized()
	_avanti = rb.inverse() * Vector3.BACK      # (lei guarda verso +Z)
	_su = rb.inverse() * Vector3.UP


## Quanto è inclinata di lato la testa con la base [param b]: l'angolo fra il suo alto e quello del mondo, intorno allo sguardo.
func _inclinata(b: Basis) -> float:
	var f := (b * _avanti).normalized()
	var dritto := (Vector3.UP - f * f.y)
	return 0.0 if dritto.length() < 0.05 else dritto.signed_angle_to(b * _su, f)


func _process_modification_with_delta(d: float) -> void:
	var minaccia := _ap != null and String(_ap.current_animation).begins_with("inseguimento/incombe")
	_k = move_toward(_k, 1.0 if minaccia else 0.0, d / ENTRA)
	if _k <= 0.0:
		return
	var sk := get_skeleton()
	var e := smoothstep(0.0, 1.0, _k)
	for i in _braccia:
		sk.set_bone_pose_scale(i, Vector3.ONE * lerpf(1.0, LUNGHE, e))
	if _sguardo == null or not _sguardo.active or not minaccia:
		return
	# (l'inclinazione della clip: la posa prima dei modificatori, che la clip ha appena scritto)
	var genitore := sk.get_bone_global_pose(sk.get_bone_parent(_testa)).basis
	var a := _ap.get_animation(_ap.current_animation)
	var t := _traccia(a, sk)
	if t < 0:
		return
	var voluta := _inclinata(genitore * Basis(a.rotation_track_interpolate(t, _ap.current_animation_position)))
	var posa := sk.get_bone_global_pose(_testa)
	var b := posa.basis.orthonormalized()
	var manca := wrapf(voluta - _inclinata(b), -PI, PI) * e
	posa.basis = Basis((b * _avanti).normalized(), manca) * posa.basis
	sk.set_bone_global_pose(_testa, posa)


var _tracce := {}

func _traccia(a: Animation, sk: Skeleton3D) -> int:
	if not _tracce.has(a):
		_tracce[a] = -1
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and a.track_get_path(i).get_concatenated_subnames() == sk.get_bone_name(_testa):
				_tracce[a] = i
	return _tracce[a]
