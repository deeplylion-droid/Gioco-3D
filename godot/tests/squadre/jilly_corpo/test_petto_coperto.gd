extends Node
## Il petto di lei è coperto in ogni posa, com'era nella 0.6.1: niente vestito, lo coprono i suoi tentacoli o l'acqua. Apre tutte le
## animazioni che ha (condotte, oblò, show, teatro d'ombre, spot, tunnel, pozze) e guarda che i due tentacoli grossi, l'uno e il sei, le
## passino sempre davanti; in quelle al bordo dell'acqua, che il petto resti sotto il pelo. Poi le braccia aperte della torre, che non sono
## una clip (StrozzaTubo).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_petto_coperto.gd
const M := "res://assets/models/medusa/"
const LIBRERIE := {"inseguimento": M + "medusa_inseguimento.res", "gesti": M + "medusa_gesti.res", "infermeria": M + "medusa_infermeria.res",
	"spot": M + "medusa_spot.res", "tunnel": M + "medusa_tunnel.res", "show": "res://assets/show/medusa_show.res",
	"ombra": "res://assets/show_quinte/lei_ombra.res"}
const ISTANTI := 7
## Il pelo dell'acqua nelle pose al bordo (LEGGIMI della medusa).
const PELO := 0.88
## La statua ha le mani giunte davanti; «sveglia» e le palpebre non le suona nessuno.
const DEL_MODELLO := ["affacciata", "fluttua", "insegue", "fauce_apre"]

var _ok := 0
var _ko := 0
var _sk: Skeleton3D
var _petto := -1
var _davanti_ossa := PackedInt32Array()


func _check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok" if cond else "KO", msg])


func _ready() -> void:
	_run.call_deferred()


## Quante ossa dei due tentacoli grossi le stanno davanti al petto.
func _davanti() -> int:
	var inv := _sk.get_bone_global_pose(_petto).affine_inverse()
	var n := 0
	for b in _davanti_ossa:
		var p := inv * _sk.get_bone_global_pose(b).origin
		n += int(absf(p.x) < 0.30 and p.z > 0.15 and p.y > -0.15 and p.y < 0.35)
	return n


## A che altezza arriva il seno.
func _seno() -> float:
	var t := _sk.get_bone_global_pose(_petto) * _sk.get_bone_global_rest(_petto).affine_inverse()
	return (t * Vector3(0.0, 3.08, 0.21)).y


## Di quanto una scala si allontana da 1, sull'asse peggiore.
func _piu_largo(q: Vector3) -> float:
	return maxf(absf(q.x - 1.0), maxf(absf(q.y - 1.0), absf(q.z - 1.0)))


func _prendi(lei: Node) -> void:
	_sk = lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_petto = _sk.find_bone("petto")
	_davanti_ossa.clear()
	for b in _sk.get_bone_count():
		if _sk.get_bone_name(b).begins_with("tentacolo_01_") or _sk.get_bone_name(b).begins_with("tentacolo_06_"):
			_davanti_ossa.append(b)


func _run() -> void:
	var lei := LeiOblo.MODELLO.instantiate() as Node3D
	add_child(lei)
	await get_tree().process_frame
	_prendi(lei)
	var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for l: String in LIBRERIE:
		ap.add_animation_library(StringName(l), load(LIBRERIE[l]) as AnimationLibrary)
	var pose := 0
	var scoperte := PackedStringArray()
	for nome: StringName in ap.get_animation_list():
		if not String(nome).contains("/") and not String(nome) in DEL_MODELLO:
			continue
		var an := ap.get_animation(nome)
		var bordo: bool = nome == &"affacciata" or MedusaAffacciata.dati_gesto(StringName(String(nome).get_slice("/", 1))).get("famiglia", "") == "bordo" \
				and String(nome).begins_with("gesti/")
		ap.play(nome)
		for k in ISTANTI:
			ap.seek(an.length * k / (ISTANTI - 1.0) * 0.9999, true)
			_sk.force_update_all_bone_transforms()
			pose += 1
			if bordo and _seno() > PELO - 0.05 or not bordo and _davanti() < 2:
				scoperte.append("%s a %.2f s" % [nome, an.length * k / (ISTANTI - 1.0)])
	_check(pose > 400, "ha aperto tutte le pose (%d)" % pose)
	_check(scoperte.is_empty(), "in ognuna il petto è coperto dai tentacoli o dall'acqua %s" % scoperte)
	lei.queue_free()
	await get_tree().process_frame

	# le braccia aperte della torre
	var torre := MedusaAffacciata.new()
	torre.model = LeiOblo.MODELLO
	torre.material_map = LeiOblo.MATERIALI.duplicate()
	add_child(torre)
	await get_tree().process_frame
	_prendi(torre)
	(torre.find_child("AnimationPlayer", true, false) as AnimationPlayer).active = false
	var st := StrozzaTubo.new()
	_sk.add_child(st)
	_sk.move_child(st, 0)
	st.modo = StrozzaTubo.Modo.APERTE
	var meno := [99]
	var storto := [0.0]
	# (lo scheletro si aggiorna anche senza i suoi modificatori: conta solo quando la posa delle braccia è passata)
	var posata := [false]
	st.modification_processed.connect(func() -> void: posata[0] = true)
	_sk.skeleton_updated.connect(func() -> void:
		if posata[0]:
			posata[0] = false
			meno[0] = mini(meno[0], _davanti())
			storto[0] = maxf(storto[0], _piu_largo(_sk.get_bone_global_pose(_petto).basis.get_scale())))
	for k in 60:
		st.tempo += 0.1
		st.ombrello = clampf(k / 30.0, 0.0, 1.0)
		st.protesa = clampf((k - 30) / 20.0, 0.0, 1.0)
		await get_tree().process_frame
	_check(meno[0] >= 2 and meno[0] < 99, "nella torre, a braccia aperte, i due tentacoli le si incrociano sul petto (al meno %d ossa)" % meno[0])
	_check(storto[0] < 0.02, "e il busto resta com'è mentre la campana si apre a ombrello (%.2f)" % storto[0])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
