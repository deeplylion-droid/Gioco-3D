class_name BracciaDiLei
extends SkeletonModifier3D
## Le braccia di lei portate su un punto del mondo sopra l'animazione che c'è: due ossa risolte a mano, il palmo e le dita girati
## come si vuole. Serve alle scene delle rapide in cui lei tocca qualcosa di preciso (la riga del sale, il gommone, la cintura).
##   braccia.porta(&"R", punto, dita, palmo, 0.2)   # punto: dove sta il palmo; dita: dove puntano; palmo: verso dove preme
##   braccia.peso[&"R"] = 1.0                        # 0 l'animazione, 1 la presa

const DITA := ["indice", "medio", "anulare", "mignolo"]

var peso := {&"R": 0.0, &"L": 0.0}
## Quanto sono chiuse le dita (0 stese, 1 pugno), dito per dito se serve (indice, medio, anulare, mignolo).
var chiuse := {&"R": [0.1, 0.1, 0.12, 0.15], &"L": [0.1, 0.1, 0.12, 0.15]}
var gomito := {&"R": Vector3.DOWN, &"L": Vector3.DOWN}
## La testa si raccoglie nel collo (sott'acqua, quando deve uscire solo una mano).
var senza_testa := false
## Dove sta la spalla destra adesso, nello spazio dello scheletro (prima di muovere il braccio).
var spalla := Vector3.ZERO
## E il petto.
var petto := Vector3.ZERO
## Dove sono arrivati davvero i palmi (mondo), dopo aver mosso le braccia.
var dove := {&"R": Vector3.ZERO, &"L": Vector3.ZERO}
## Quanto può piegarsi il polso (gradi fra l'avambraccio e la mano), e quanto è piegato adesso.
var polso_max := 180.0
var piegato := {&"R": 0.0, &"L": 0.0}
## E le punte delle dita distese (mondo).
var punte := {&"R": Vector3.ZERO, &"L": Vector3.ZERO}
## Gomito e polso (mondo).
var avambracci := {}
var _meta := {}
var _ossa := {}


func porta(lato: StringName, punto: Vector3, dita: Vector3, palmo: Vector3, chiuse_quanto := -1.0) -> void:
	var d := dita.normalized()
	_meta[lato] = [punto, d, (palmo - d * palmo.dot(d)).normalized()]
	if chiuse_quanto >= 0.0:
		chiuse[lato] = [chiuse_quanto, chiuse_quanto, chiuse_quanto * 1.05, chiuse_quanto * 1.1]


func _trova(sk: Skeleton3D, lato: StringName) -> Dictionary:
	if _ossa.has(lato):
		return _ossa[lato]
	var o := {"braccio": sk.find_bone("braccio.%s" % lato), "avam": sk.find_bone("avambraccio.%s" % lato), "mano": sk.find_bone("mano.%s" % lato), "dita": []}
	for n in DITA:
		o["dita"].append([sk.find_bone("%s_1.%s" % [n, lato]), sk.find_bone("%s_2.%s" % [n, lato]), sk.find_bone("%s_3.%s" % [n, lato])])
	# da che parte sta il palmo: dove si piega il medio a riposo
	var m := sk.get_bone_global_rest(o["mano"])
	var piega := sk.get_bone_global_rest(o["dita"][1][2]).basis.y
	o["verso"] = signf(piega.dot(m.basis.z.normalized()))
	o["lungo"] = m.origin.distance_to(sk.get_bone_global_rest(o["dita"][1][0]).origin)
	_ossa[lato] = o
	return o


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	spalla = sk.get_bone_global_pose(sk.find_bone("braccio.R")).origin
	petto = sk.get_bone_global_pose(sk.find_bone("petto")).origin
	if senza_testa:
		var t := sk.find_bone("testa")
		var g := sk.get_bone_global_pose(sk.find_bone("petto"))
		sk.set_bone_global_pose(t, Transform3D(g.basis.scaled(Vector3.ONE * 0.02), g.origin - g.basis.y * 0.1))
	for lato: StringName in [&"R", &"L"]:
		if peso[lato] > 0.001 and _meta.has(lato):
			_braccio(sk, lato, _trova(sk, lato), float(peso[lato]))


func _braccio(sk: Skeleton3D, lato: StringName, o: Dictionary, k: float) -> void:
	var inv := sk.global_transform.affine_inverse()
	var dita: Vector3 = (inv.basis * (_meta[lato][1] as Vector3)).normalized()
	var palmo: Vector3 = (inv.basis * (_meta[lato][2] as Vector3)).normalized()
	var ga := sk.get_bone_global_pose(o["braccio"])
	var gb := sk.get_bone_global_pose(o["avam"])
	var gm := sk.get_bone_global_pose(o["mano"])
	var a := ga.origin.distance_to(gb.origin)
	var b := gb.origin.distance_to(gm.origin)
	var s := ga.origin
	var polo0: Vector3 = (inv.basis * (gomito[lato] as Vector3)).normalized()
	var polso := Vector3.ZERO
	var e := Vector3.ZERO
	# (il palmo resta sul punto e la mano gira verso l'avambraccio finché il polso sta dentro [member polso_max]: cambiando la mano cambia
	# il polso, e col polso il gomito, quindi si ripete)
	for giro in 6:
		# il palmo sta sul punto: il polso è dietro di mezza mano, e 3 cm fuori dalla superficie
		polso = inv * (_meta[lato][0] as Vector3) - dita * float(o["lungo"]) * 0.7 - palmo * 0.035
		polso = gm.origin.lerp(polso, k)
		var v := polso - s
		var l := clampf(v.length(), 0.15, a + b - 0.004)
		v = v.normalized()
		var polo := (polo0 - v * polo0.dot(v)).normalized()
		var ca := clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0)
		e = s + v * a * ca + polo * a * sqrt(1.0 - ca * ca)
		e = gb.origin.lerp(e, k)
		e = s + (e - s).normalized() * a
		polso = e + (s + v * l - e).normalized() * b
		var f := (polso - e).normalized()
		var ang := f.angle_to(dita)
		piegato[lato] = rad_to_deg(ang)
		if ang <= deg_to_rad(polso_max) or giro == 5:
			break
		dita = f.slerp(dita, deg_to_rad(polso_max - 1.0) / ang).normalized()
		palmo = (palmo - dita * palmo.dot(dita)).normalized()
	ga.basis = _gira(ga.basis, e - s)
	sk.set_bone_global_pose(o["braccio"], ga)
	gb = Transform3D(_gira(gb.basis, polso - e), e)
	sk.set_bone_global_pose(o["avam"], gb)
	var z: Vector3 = palmo * float(o["verso"])
	var bm := Basis(dita.cross(z).normalized(), dita, z).orthonormalized()
	bm = Basis(gm.basis.get_rotation_quaternion().slerp(bm.get_rotation_quaternion(), k))
	gm = Transform3D(bm, polso)
	sk.set_bone_global_pose(o["mano"], gm)
	dove[lato] = sk.global_transform * (polso + dita * float(o["lungo"]) * 0.7 + palmo * 0.035)
	avambracci[lato] = [sk.global_transform * e, sk.global_transform * polso]
	punte[lato] = (dove[lato] as Vector3) + (sk.global_basis * dita).normalized() * LeiRapide.PALMO_PUNTA
	var asse := dita.cross(palmo).normalized()
	for i in 4:
		var prima: Transform3D = gm
		var angolo := deg_to_rad(-4.0)
		var c := float(chiuse[lato][i])
		for j in 3:
			var os: int = o["dita"][i][j]
			angolo += deg_to_rad([6.0, 10.0, 8.0][j] + c * [62.0, 75.0, 50.0][j])
			var apre := (float(i) - 1.2) * -0.07 * (1.0 - c) * float(o["verso"]) * (1.0 if lato == &"R" else -1.0)
			var g := Transform3D(Basis(asse, angolo) * Basis(z, apre) * bm, prima * sk.get_bone_rest(os).origin)
			var g0 := sk.get_bone_global_pose(os)
			g.basis = Basis(g0.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), k))
			sk.set_bone_global_pose(os, g)
			prima = g


static func _gira(b: Basis, verso: Vector3) -> Basis:
	var y := b.y.normalized()
	var v := verso.normalized()
	return Basis(Quaternion(y, v)) * b if y.dot(v) < 0.99999 else b
