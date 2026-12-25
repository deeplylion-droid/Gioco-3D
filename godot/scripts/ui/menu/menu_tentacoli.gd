class_name MenuTentacoli
extends SkeletonModifier3D
## I tentacoli di lei nel titolo: sotto il pelo dell'acqua ondeggiano piano, sopra restano inchiodati alla posa (nessun
## osso si muove di un millimetro: tests/test_menu_scena.gd). Le punte appoggiate al piedistallo restano dove sono. E
## l'occhio, che guarda dove gli si dice, mai oltre [constant OCCHIO_MASSIMO].

const OCCHIO_MASSIMO := 15.0
const AMPIEZZA := 0.085

## La quota (mondo) sotto cui si muovono.
var quota := 2.0
var quanto := 1.0
## 0..1: la punta di un tentacolo si arriccia e si alza (31 s nel copione).
var arriccia := 0.0
var quale_arriccia := 1
## Dove guarda l'occhio (mondo) e quanto (0: la posa).
var guarda := Vector3.ZERO
var sguardo := 0.0
## La testa oltre la posa (radianti): di lato, in giù, inclinata.
var testa := Vector3.ZERO
var _testa := -1
var _t := 0.0
var _catene: Array[PackedInt32Array] = []
var _occhio := -1
var _gira := Quaternion.IDENTITY


func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_occhio = sk.find_bone("occhio")
	_testa = sk.find_bone("testa")
	for i in range(1, 22):
		var c := PackedInt32Array()
		for j in range(0, 12):
			for n in ["tentacolo_%02d_%02d" % [i, j]]:
				var b := sk.find_bone(n)
				if b >= 0:
					c.append(b)
		if c.size() > 1:
			_catene.append(c)


func quante_catene() -> int:
	return _catene.size()


func _process_modification_with_delta(delta: float) -> void:
	_t += delta
	var sk := get_skeleton()
	if sk == null:
		return
	if quanto > 0.0:
		for i in _catene.size():
			_ondeggia(sk, _catene[i], i)
	if _testa >= 0 and testa != Vector3.ZERO:
		var p := sk.get_bone_global_pose(_testa)
		var b := Basis(Vector3.UP, testa.x) * Basis(Vector3.RIGHT, testa.y) * Basis(Vector3.BACK, testa.z)
		sk.set_bone_global_pose(_testa, Transform3D(b * p.basis, p.origin))
	if _occhio >= 0:
		_guarda(sk, delta)


func _ondeggia(sk: Skeleton3D, c: PackedInt32Array, i: int) -> void:
	var n := c.size()
	var g := sk.global_transform
	# (la quota nello spazio dello scheletro, che è dritto e in scala 1)
	var q := quota - g.origin.y
	var pose: Array[Transform3D] = []
	var giu := false
	for b in c:
		var p := sk.get_bone_global_pose(b)
		pose.append(p)
		giu = giu or p.origin.y < q
	if not giu:
		return
	var nuovi := PackedVector3Array()
	var fase := i * 1.7
	for k in n:
		var o := pose[k].origin
		var lungo := float(k) / (n - 1)
		var dentro := smoothstep(0.02, 0.30, q - o.y)
		# la punta è appoggiata: si muove il mezzo
		var peso := dentro * quanto * smoothstep(1.02, 0.55, lungo) * AMPIEZZA
		var d := Vector3(sin(_t * 0.75 + fase - lungo * 3.4) + 0.45 * sin(_t * 1.31 + fase * 2.1 - lungo * 5.0), 0.0,
				0.7 * cos(_t * 0.62 + fase * 1.3 - lungo * 3.0)) * peso
		if i == quale_arriccia and arriccia > 0.0 and lungo > 0.55 and dentro > 0.0:
			var a := arriccia * (lungo - 0.55) / 0.45
			d += (Vector3.UP * 0.34 + Vector3(-o.x, 0, -o.z).normalized() * 0.16 * sin(a * PI)) * a * a
		nuovi.append(o + d)
	for k in n:
		if nuovi[k].is_equal_approx(pose[k].origin) and (k == n - 1 or nuovi[k + 1].is_equal_approx(pose[k + 1].origin)):
			continue
		var b := pose[k].basis
		if k < n - 1:
			var da := (pose[k + 1].origin - pose[k].origin).normalized()
			var a := (nuovi[k + 1] - nuovi[k]).normalized()
			if da.dot(a) > -0.99:
				b = Basis(Quaternion(da, a)) * b
		sk.set_bone_global_pose(c[k], Transform3D(b, nuovi[k]))


func _guarda(sk: Skeleton3D, delta: float) -> void:
	var p := sk.get_bone_global_pose(_occhio)
	var vuole := Quaternion.IDENTITY
	if sguardo > 0.001:
		var dir := p.basis.y.normalized()
		var verso := (sk.global_transform.affine_inverse() * guarda - p.origin).normalized()
		var ang := dir.angle_to(verso)
		if ang > 0.001 and ang < PI - 0.01:
			vuole = Quaternion(dir.cross(verso).normalized(), minf(ang, deg_to_rad(OCCHIO_MASSIMO)) * sguardo)
	_gira = _gira.slerp(vuole, 1.0 - exp(-delta * 5.0))
	if _gira.get_angle() > 0.0001:
		sk.set_bone_global_pose(_occhio, Transform3D(Basis(_gira) * p.basis, p.origin))
