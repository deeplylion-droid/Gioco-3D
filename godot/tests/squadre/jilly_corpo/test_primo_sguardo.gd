extends Node
## Il primo fotogramma in cui lei compare: l'occhio e la testa stanno già al loro posto. LookAtModifier3D, la prima volta che lavora (e quando gli
## si dà il bersaglio), sfuma da una rotazione vuota: per 0,35 s il bulbo era girato all'indietro e si guardava dentro la testa (i denti, le ciocche),
## a 60 cm da chi gioca (collaudo delle rapide, 25 dicembre). Si prova: appena creata, creata nascosta e poi mostrata, e dopo un salto lontano.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_primo_sguardo.gd
const M := "res://assets/models/medusa/"

var _ok := 0
var _ko := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok" if cond else "KO", msg])


func _ready() -> void:
	_run.call_deferred()


func _crea(dove: Vector3, giro: float) -> MedusaAffacciata:
	var lei := MedusaAffacciata.new()
	lei.model = load(M + "medusa.glb")
	lei.bell_material = load(M + "medusa_campana.tres")
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.animazione = &"fluttua"
	lei.transform = Transform3D(Basis(Vector3.UP, giro), dove)
	add_child(lei)
	return lei


## Di quanto l'occhio e la testa si allontanano dal viso dell'animazione, al peggio, in [param n] fotogrammi (gradi).
func _guarda(lei: MedusaAffacciata, n: int) -> Vector2:
	var sk := lei.get_model_instance().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var oc := sk.find_bone("occhio")
	var te := sk.find_bone("testa")
	var peggio := [0.0, 0.0]
	var leggi := func() -> void:
		var o := rad_to_deg(sk.get_bone_pose_rotation(oc).angle_to(sk.get_bone_rest(oc).basis.get_rotation_quaternion()))
		var t := rad_to_deg(sk.get_bone_pose_rotation(te).angle_to(sk.get_bone_rest(te).basis.get_rotation_quaternion()))
		peggio[0] = maxf(peggio[0], o)
		peggio[1] = maxf(peggio[1], t)
	sk.skeleton_updated.connect(leggi)
	for i in n:
		await get_tree().process_frame
	sk.skeleton_updated.disconnect(leggi)
	return Vector2(peggio[0], peggio[1])


func _run() -> void:
	# il limite: l'angolo dell'occhio sui due assi, più il poco che ci mette l'animazione
	for giro in [0.0, PI, 2.2]:
		var lei := _crea(Vector3(3, 0, -2), giro)
		var p: Vector2 = await _guarda(lei, 40)
		_check(p.x < 32.0, "appena creata, girata di %.0f: l'occhio non esce dal suo angolo (al massimo %.0f gradi)" % [rad_to_deg(giro), p.x])
		lei.segui_con_la_testa(1.0, 0.1)
		p = await _guarda(lei, 40)
		_check(p.y < 75.0 and p.x < 32.0, "comincia a seguire con la testa: niente capriole (testa %.0f, occhio %.0f gradi)" % [p.y, p.x])
		lei.global_transform = Transform3D(Basis(Vector3.UP, giro + PI), Vector3(-40, 2, 30))
		p = await _guarda(lei, 40)
		_check(p.x < 32.0, "dopo un salto dall'altra parte: occhio %.0f gradi" % p.x)
		lei.queue_free()
	var l := _crea(Vector3.ZERO, 0.0)
	l.visible = false
	for i in 30:
		await get_tree().process_frame
	l.global_transform = Transform3D(Basis(Vector3.UP, 2.5), Vector3(20, 1, 5))
	l.visible = true
	l.segui_con_la_testa(1.0, 0.8)
	var q: Vector2 = await _guarda(l, 60)
	_check(q.x < 32.0 and q.y < 75.0, "nascosta, spostata e mostrata: occhio %.0f, testa %.0f gradi" % [q.x, q.y])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
