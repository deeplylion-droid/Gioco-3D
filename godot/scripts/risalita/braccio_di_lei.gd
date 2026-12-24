class_name BraccioDiLei
extends SkeletonModifier3D
## Il braccio destro o sinistro di lei che va dove gli si dice, sopra l'animazione che sta facendo: due ossa (braccio e
## avambraccio) risolte a mano, il polso girato come si chiede, le dita distese o chiuse. Serve alla Galleria della nanna: la mano
## sulla fronte, i tre colpetti, l'asciugamano.

@export var lato := "R"
## 0 = l'animazione com'è, 1 = la mano dove si chiede.
var forza := 0.0
## Il polso (globale), dove vanno le dita e da che parte guarda il dorso.
var polso := Vector3.ZERO
var dita := Vector3.FORWARD
var dorso := Vector3.UP
## Da che parte sta il gomito.
var gomito := Vector3.DOWN
## Quanto le dita sono chiuse in più rispetto a distese (0-1), e quanto prendono la posa distesa al posto dell'animazione.
var chiuse := 0.15
var distese := 1.0

var _ossa := {}
var _dita: Array[int] = []
var _assi: Array[Vector3] = []
var _pronto := false
## Nel riposo: il verso delle dita e il dorso, nel sistema dell'osso della mano.
var _dita_r := Vector3.UP
var _dorso_r := Vector3.BACK


func _prepara(sk: Skeleton3D) -> void:
	_pronto = true
	for b in ["braccio", "avambraccio", "mano"]:
		_ossa[b] = sk.find_bone("%s.%s" % [b, lato])
	for d in ["indice", "medio", "anulare", "mignolo"]:
		for k in [1, 2, 3]:
			_dita.append(sk.find_bone("%s_%d.%s" % [d, k, lato]))
	var m := sk.get_bone_global_rest(_ossa.mano)
	var q := func(n: String) -> Vector3: return m.affine_inverse() * sk.get_bone_global_rest(sk.find_bone(n + "." + lato)).origin
	_dita_r = (q.call("medio_1") as Vector3).normalized()
	var largo: Vector3 = (q.call("indice_1") as Vector3) - (q.call("mignolo_1") as Vector3)
	# il dorso: la mano destra con le dita avanti ha l'indice a sinistra (dal dorso)
	_dorso_r = largo.cross(_dita_r).normalized() * (1.0 if lato == "R" else -1.0)
	# le nocche si piegano intorno all'asse che attraversa la mano, dalla parte del palmo
	var asse := largo.normalized()
	if asse.cross(_dita_r).dot(_dorso_r) > 0.0:
		asse = -asse
	for o in _dita:
		_assi.append((sk.get_bone_global_rest(o).basis.inverse() * (m.basis * asse)).normalized() if o >= 0 else Vector3.RIGHT)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or forza <= 0.001:
		return
	if not _pronto:
		_prepara(sk)
	var ib: int = _ossa.braccio
	var ia: int = _ossa.avambraccio
	var im: int = _ossa.mano
	if ib < 0 or ia < 0 or im < 0:
		return
	var inv := sk.global_transform.affine_inverse()
	var gb := sk.get_bone_global_pose(ib)
	var ga := sk.get_bone_global_pose(ia)
	var gm := sk.get_bone_global_pose(im)
	var l1 := gb.origin.distance_to(ga.origin)
	var l2 := ga.origin.distance_to(gm.origin)
	var meta := gm.origin.lerp(inv * polso, forza)
	var via := meta - gb.origin
	var d := clampf(via.length(), absf(l1 - l2) * 1.05, (l1 + l2) * 0.995)
	var asse := via.normalized()
	var g := (inv.basis * gomito)
	var lat := (g - asse * g.dot(asse)).normalized()
	# (sfuma anche il gomito, dalla posa dell'animazione)
	var gz := ga.origin - gb.origin
	var lz := (gz - asse * gz.dot(asse))
	if lz.length() > 0.001:
		lat = lz.normalized().slerp(lat, forza).normalized()
	var c := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - c * c, 0.0))
	var pg := gb.origin + asse * c + lat * h
	var pm := gb.origin + asse * d
	gb.basis = Basis(Quaternion((ga.origin - gb.origin).normalized(), (pg - gb.origin).normalized())) * gb.basis
	var nuova_a := Basis(Quaternion((gm.origin - ga.origin).normalized(), (pm - pg).normalized())) * ga.basis
	ga = Transform3D(nuova_a, pg)
	# la mano: dita e dorso dove si chiede
	var df := (inv.basis * dita).normalized()
	var dd := (inv.basis * dorso)
	dd = (dd - df * dd.dot(df)).normalized()
	var voluta := Basis(df.cross(dd), df, dd)
	var riposo := Basis(_dita_r.cross(_dorso_r), _dita_r, _dorso_r)
	var bm := (voluta * riposo.inverse()).orthonormalized()
	var scala := gm.basis.get_scale()
	bm = Basis(gm.basis.get_rotation_quaternion().slerp(bm.get_rotation_quaternion(), forza)).scaled_local(scala)
	# il polso non si strizza: la torsione in più la prendono avambraccio e braccio, un po' per uno
	var naturale := (ga.basis * (sk.get_bone_global_pose(ia).basis.inverse() * gm.basis)).get_rotation_quaternion()
	var delta_q := (bm.get_rotation_quaternion() * naturale.inverse()).normalized()
	var asse_a := (pm - pg).normalized()
	var giro := 2.0 * atan2(Vector3(delta_q.x, delta_q.y, delta_q.z).dot(asse_a), delta_q.w)
	giro = wrapf(giro, -PI, PI)
	ga.basis = Basis(asse_a, giro * 0.65) * ga.basis
	gb.basis = Basis((pg - gb.origin).normalized(), giro * 0.3) * gb.basis
	sk.set_bone_global_pose(ib, gb)
	sk.set_bone_global_pose(ia, ga)
	sk.set_bone_global_pose(im, Transform3D(bm, pm))
	for i in _dita.size():
		var o := _dita[i]
		if o >= 0:
			var r := sk.get_bone_rest(o).basis.get_rotation_quaternion()
			var chiuso := r * Quaternion(_assi[i], chiuse * [0.9, 1.1, 0.8][i % 3])
			sk.set_bone_pose_rotation(o, sk.get_bone_pose_rotation(o).slerp(chiuso, distese * forza))
