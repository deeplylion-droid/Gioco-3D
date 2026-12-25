class_name SoloMano
extends SkeletonModifier3D
## Lei che esce con una mano da una vasca bassa (68 cm d'acqua): il resto del corpo sbucherebbe da sotto il fondo. Qui restano
## l'avambraccio che esce e i tratti di tentacolo dentro l'acqua o fuori; tutto il resto si raccoglie nel gomito.
## Vale solo mentre lei è di una delle [member acque] (ScarichiTorre): altrove non tocca niente.

const NIENTE := 0.004
var acque: Array = []
## Quanto sotto il pelo può ancora stare un osso (m).
var fonda := 0.56
var _i := {}


func attiva_ora() -> bool:
	return AcquaDiLei._proprietaria != null and is_instance_valid(AcquaDiLei._proprietaria) and AcquaDiLei._proprietaria in acque


func _process_modification_with_delta(_delta: float) -> void:
	if not attiva_ora():
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var n := sk.get_bone_count()
	if _i.is_empty():
		for k in n:
			_i[sk.get_bone_name(k)] = k
	var glob: Array[Transform3D] = []
	for k in n:
		glob.append(sk.get_bone_global_pose(k))
	var a: AcquaDiLei = AcquaDiLei._proprietaria
	var limite := a.pelo - fonda
	var mondo := sk.global_transform
	var lato := ".L" if (mondo * glob[_i["mano.L"]].origin).y > (mondo * glob[_i["mano.R"]].origin).y else ".R"
	var gomito: Vector3 = glob[_i["avambraccio" + lato]].origin
	# (il gomito non buca il fondo: al più sta lì sopra)
	var gm := mondo * gomito
	if gm.y < limite:
		gomito = mondo.affine_inverse() * Vector3(gm.x, limite, gm.z)
	var tieni := PackedByteArray()
	tieni.resize(n)
	for nome: String in _i:
		var k: int = _i[nome]
		if nome.ends_with(lato) and nome != "braccio" + lato and not nome.begins_with("spalla") and not nome.begins_with("clavicola"):
			tieni[k] = 1
		elif nome.begins_with("tentacolo") and (mondo * glob[k].origin).y > limite:
			tieni[k] = 1
	# i pezzi di tentacolo sotto il fondo si raccolgono nel primo osso che resta (dalla punta alla radice)
	for k in range(n - 1, -1, -1):
		if tieni[k]:
			continue
		var dove := gomito
		if sk.get_bone_name(k).begins_with("tentacolo"):
			for c in sk.get_bone_children(k):
				dove = glob[c].origin
		glob[k] = Transform3D(glob[k].basis.orthonormalized().scaled(Vector3.ONE * NIENTE), dove)
	for k in n:
		var g := sk.get_bone_parent(k)
		sk.set_bone_pose(k, glob[k] if g < 0 else glob[g].affine_inverse() * glob[k])
