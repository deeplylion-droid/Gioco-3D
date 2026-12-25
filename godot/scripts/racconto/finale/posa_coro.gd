class_name PosaCoro
extends SkeletonModifier3D
## Le pose del girotondo sopra le animazioni dei bambini di oggi (ossa Meshy: LeftArm, LeftForeArm, LeftHand...): le mani
## arrivano a un punto del mondo, il corpo si siede per terra, la testa si alza di scatto. Due ossa per volta, niente clip.

## Dove vanno le mani (mondo) e quanto (0-1).
var mano_sx := Vector3.ZERO
var mano_dx := Vector3.ZERO
var presa := 0.0
var presa_sx := 1.0
var presa_dx := 1.0
## 1: seduto per terra con le gambe avanti.
var giu := 0.0
## Gradi in più in su della testa.
var testa := 0.0
## Il punto che guarda (mondo) e quanto.
var mira := Vector3.ZERO
var guarda := 0.0

## Dove sono arrivate le mani (mondo): per le prove.
var fatte := [Vector3.INF, Vector3.INF]

var _ossa := {}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _ossa.is_empty():
		for n: String in ["Hips", "Head", "neck", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
				"LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
			_ossa[n] = sk.find_bone(n)
	var su := sk.global_transform.affine_inverse()
	var metro := su.basis.x.length()
	if giu > 0.001 and _ossa.Hips >= 0:
		var h := sk.get_bone_global_pose(_ossa.Hips)
		h.origin.y = lerpf(h.origin.y, 0.13 * metro, giu)
		h.basis = Basis(Vector3.RIGHT, deg_to_rad(-9.0) * giu) * h.basis
		sk.set_bone_global_pose(_ossa.Hips, h)
		for l: Array in [["Left", 1.0], ["Right", -1.0]]:
			var piede := Vector3(float(l[1]) * 0.15, 0.07, 0.36) * metro
			_ik(sk, _ossa[l[0] + "UpLeg"], _ossa[l[0] + "Leg"], _ossa[l[0] + "Foot"], piede, Vector3(float(l[1]) * 0.35, 1.0, 0.2), giu)
	if presa > 0.001:
		_ik(sk, _ossa.LeftArm, _ossa.LeftForeArm, _ossa.LeftHand, su * mano_sx, Vector3(0.2, -1, -0.5), presa * presa_sx)
		_ik(sk, _ossa.RightArm, _ossa.RightForeArm, _ossa.RightHand, su * mano_dx, Vector3(-0.2, -1, -0.5), presa * presa_dx)
		fatte = [sk.global_transform * sk.get_bone_global_pose(_ossa.LeftHand).origin, sk.global_transform * sk.get_bone_global_pose(_ossa.RightHand).origin]
	if _ossa.Head >= 0 and (absf(testa) > 0.1 or guarda > 0.001):
		var t := sk.get_bone_global_pose(_ossa.Head)
		if guarda > 0.001:
			var d := su * mira - t.origin
			var giro := clampf(atan2(d.x, d.z), -1.1, 1.1)
			var alza := clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.8, 0.7)
			t.basis = Basis(Vector3.UP, giro * guarda) * Basis(Vector3.RIGHT, alza * guarda) * t.basis
		t.basis = Basis(Vector3.RIGHT, deg_to_rad(-testa)) * t.basis
		sk.set_bone_global_pose(_ossa.Head, t)


static func _ik(sk: Skeleton3D, a: int, b: int, c: int, meta: Vector3, polo: Vector3, peso: float) -> void:
	if a < 0 or b < 0 or c < 0 or peso <= 0.001:
		return
	var ta := sk.get_bone_global_pose(a)
	var pb := sk.get_bone_global_pose(b).origin
	var pc := sk.get_bone_global_pose(c).origin
	meta = pc.lerp(meta, peso)
	var l1 := (pb - ta.origin).length()
	var l2 := (pc - pb).length()
	var v := meta - ta.origin
	var d := clampf(v.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.999)
	v = v.normalized()
	var coseno := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var lato := (polo - v * polo.dot(v)).normalized()
	var nb := ta.origin + v * coseno * l1 + lato * sqrt(1.0 - coseno * coseno) * l1
	ta.basis = Basis(Quaternion((pb - ta.origin).normalized(), (nb - ta.origin).normalized())) * ta.basis
	sk.set_bone_global_pose(a, ta)
	var tb := sk.get_bone_global_pose(b)
	pc = sk.get_bone_global_pose(c).origin
	tb.basis = Basis(Quaternion((pc - tb.origin).normalized(), (ta.origin + v * d - tb.origin).normalized())) * tb.basis
	sk.set_bone_global_pose(b, tb)
