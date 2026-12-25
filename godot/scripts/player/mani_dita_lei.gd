class_name DitaLei
extends SkeletonModifier3D
## La destra di lei sul vetro, sopra la sua animazione: il braccio la porta dove sta il palmo del giocatore, la mano si
## mette piatta contro il vetro e le dita si distendono, una alla volta. A pesi zero non fa niente.

const DITA: Array[StringName] = [&"pollice", &"indice", &"medio", &"anulare", &"mignolo"]

## dito -> gradi sollevato dal vetro
var gradi := {}
## Quanto la mano è al suo posto (0-1) e quanto ogni dito è disteso (0-1).
var peso := 0.0
var disteso := [0.0, 0.0, 0.0, 0.0, 0.0]
## Dove va il centro del palmo e com'è il vetro (nel mondo): normale verso il corridoio, su lungo le dita.
var centro := Vector3.ZERO
var normale := Vector3.BACK
var su := Vector3.UP

var _palmo_l := Vector3.ZERO      # il centro del palmo nello spazio dell'osso mano, a riposo
var _verso := Basis.IDENTITY      # dalla cornice (x lato, y dita, z palmo) all'osso mano
var _pronto := false


func _prepara(sk: Skeleton3D) -> void:
	_pronto = true
	var r := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(n))
	var mano: Transform3D = r.call("mano.R")
	var med: Vector3 = (r.call("medio_1.R") as Transform3D).origin
	var lato := ((r.call("indice_1.R") as Transform3D).origin - (r.call("mignolo_1.R") as Transform3D).origin).normalized()
	var dita := (med - mano.origin).normalized()
	lato = (lato - dita * lato.dot(dita)).normalized()
	var fuori := lato.cross(dita).normalized()
	# il palmo guarda verso dove si piega il pollice
	var pol := (r.call("pollice_3.R") as Transform3D).origin - mano.origin
	if fuori.dot(pol) < 0.0:
		fuori = -fuori
	_palmo_l = mano.affine_inverse() * (mano.origin.lerp(med, 0.62) + fuori * 0.10 * mano.origin.distance_to(med))
	# colonne: lato, dita, palmo (la terna può essere sinistra: si tiene il lato che la fa destra)
	var x := dita.cross(fuori).normalized()
	_verso = Basis(x, dita, fuori).inverse() * mano.basis


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or peso <= 0.001:
		return
	if not _pronto:
		_prepara(sk)
	var i_m := sk.find_bone("mano.R")
	if peso > 0.001:
		var inv := sk.global_transform.affine_inverse()
		var n := (inv.basis * normale).normalized()
		var s := (inv.basis * su).normalized()
		s = (s - n * s.dot(n)).normalized()
		var scala := sk.get_bone_global_rest(i_m).basis.get_scale().x
		var b := (Basis(s.cross(n).normalized(), s, n) * _verso).orthonormalized()
		var ora := sk.get_bone_global_pose(i_m)
		var q := ora.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), peso)
		var meta := ora.origin.lerp((inv * centro) - Basis(b.get_rotation_quaternion()) * (_palmo_l * scala), peso)
		# il braccio la segue: due ossa, qualche giro
		for giro in 6:
			for nome in ["avambraccio.R", "braccio.R"]:
				var o := sk.find_bone(nome)
				var g := sk.get_bone_global_pose(o)
				var w := sk.get_bone_global_pose(i_m).origin
				var a := (w - g.origin).normalized()
				var c := (meta - g.origin).normalized()
				if a.dot(c) > 0.99999:
					continue
				g.basis = Basis(Quaternion(a, c)) * g.basis
				sk.set_bone_global_pose(o, g)
		sk.set_bone_global_pose(i_m, Transform3D(Basis(q).scaled(ora.basis.get_scale()), meta))
	if peso <= 0.001:
		return
	# le dita: ogni falange si mette nel piano del vetro (la prima scende un filo, così il polpastrello lo tocca),
	# oppure se ne stacca di [member gradi]
	var n_l := (sk.global_transform.affine_inverse().basis * normale).normalized()
	for k in 5:
		var d: float = disteso[k] * peso
		if d <= 0.001:
			continue
		var g := deg_to_rad(float(gradi.get(DITA[k], 0.0)))
		for i in [1, 2, 3]:
			var o := sk.find_bone("%s_%d.R" % [DITA[k], i])
			if o < 0:
				continue
			var t := sk.get_bone_global_pose(o)
			var dopo := sk.find_bone("%s_%d.R" % [DITA[k], i + 1]) if i < 3 else -1
			var dir := (sk.get_bone_global_pose(dopo).origin - t.origin).normalized() if dopo >= 0 else t.basis.y.normalized()
			var piano := (dir - n_l * dir.dot(n_l)).normalized()
			var scende := (0.29 if i == 1 else 0.0) - sin(g) * (1.0 if i == 1 else 0.6)
			var meta := (piano + n_l * scende).normalized()
			var q := Quaternion.IDENTITY.slerp(Quaternion(dir, meta), d) if dir.dot(meta) > -0.99 else Quaternion.IDENTITY
			t.basis = Basis(q) * t.basis
			sk.set_bone_global_pose(o, t)
