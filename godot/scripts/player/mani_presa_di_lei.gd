class_name PresaDiLei
extends DitaLei
## La destra di lei che ti prende il polso sinistro (la morte col viso): il braccio la porta lì sopra la sua animazione, il
## palmo guarda il polso e le dita si chiudono attorno, una alla volta. A pesi zero non fa niente.

## Quanto si piega ogni falange quando stringe (gradi).
const PIEGA := [42.0, 48.0, 30.0]
## Quanto si allargano dal medio (gradi) e quanto stringe ognuna: pollice, indice, medio, anulare, mignolo.
const APERTE := [0.0, 11.0, 0.0, 9.0, 20.0]
const STRETTE := [0.6, 0.82, 1.0, 0.93, 0.74]

## 0-1: quanto stringe.
var stringe := 0.0


func _process_modification() -> void:
	super()
	var sk := get_skeleton()
	if sk == null or peso <= 0.001 or stringe <= 0.001:
		return
	var inv := sk.global_transform.affine_inverse().basis
	var n := (inv * normale).normalized()
	var s := (inv * su).normalized()
	s = (s - n * s.dot(n)).normalized()
	# le dita girano verso il palmo
	var asse := s.cross(n).normalized()
	# (e si aprono a ventaglio, ognuna piegata un po' diversa: se no si leggono come un tubo solo)
	var medio := sk.get_bone_global_pose(sk.find_bone("medio_1.R")).origin
	for k in range(1, 5):
		var o1 := sk.find_bone("%s_1.R" % DITA[k])
		if o1 < 0:
			continue
		var t1 := sk.get_bone_global_pose(o1)
		var lato := (t1.origin - medio).dot(asse)
		t1.basis = Basis(n, -signf(lato) * deg_to_rad(APERTE[k]) * peso) * t1.basis
		sk.set_bone_global_pose(o1, t1)
	for k in 5:
		var q: float = clampf(stringe * 1.6 - k * 0.12, 0.0, 1.0) * peso * STRETTE[k]
		for i in 3:
			var o := sk.find_bone("%s_%d.R" % [DITA[k], i + 1])
			if o < 0:
				continue
			var t := sk.get_bone_global_pose(o)
			t.basis = Basis(asse, deg_to_rad(PIEGA[i]) * q) * t.basis
			sk.set_bone_global_pose(o, t)
