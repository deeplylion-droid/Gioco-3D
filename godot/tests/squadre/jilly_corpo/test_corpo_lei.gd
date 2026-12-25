extends Node
## Il corpo vivo di lei (CorpoLei): stati, cuore, pupilla che si stringe con la luce; ciocche girate dalla parte giusta;
## triangoli entro il tetto; i gesti coi loro segni, il busto sempre coperto dai tentacoli che la avvolgono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_corpo_lei.gd

const M := "res://assets/models/medusa/"
const PRIMA_BUILD := ["affiora", "si_copre", "coperta", "scivola_sotto", "cucu", "manata", "offre", "offre_attesa", "ripassa_orma",
	"ripassa_orma_palmo", "prova_sorriso", "nasconde_dietro", "io_e_te", "prende_viso", "abbraccia", "tocca_segno"]
const ACQUA_E_VETRO := ["nuota", "passa_sopra", "traversata_suona", "in_mezzo", "in_mezzo_tiene", "vetro_posa", "vetro_fermo", "vetro_bussa",
	"vetro_ciao", "commiato", "saluta_loro",
	"riverenza", "applaude", "culla", "aspetta_applauso", "dirige"]
## Il tetto (chi recita: 80.000) vale per quello che si vede: bocca chiusa e palpebra raccolta sono a parte. Con un margine del 15%.
const TETTO := 92000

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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var lei := MedusaAffacciata.new()
	lei.model = load(M + "medusa.glb")
	lei.bell_material = load(M + "medusa_campana.tres")
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	get_tree().root.add_child(lei)
	await _frames(3)
	var vivo := lei.vivo
	_check(vivo != null, "ha il corpo vivo")
	if vivo == null:
		_fine()
		return
	var occhio := lei.get_model_instance().find_child("Medusa_Occhio", true, false) as MeshInstance3D
	vivo.segue_umore = false
	vivo.stato(&"bambola", 0.05)
	await _frames(30)
	_check(is_zero_approx(float(occhio.get_instance_shader_parameter(&"cuore"))), "da bambola il cuore è fermo")
	vivo.stato(&"furiosa", 0.05)
	await _frames(60)
	_check(float(occhio.get_instance_shader_parameter(&"crepe")) > 0.95 and float(occhio.get_instance_shader_parameter(&"vene")) > 0.95, "furiosa: crepe aperte e vene")
	vivo.stato(&"tenera", 0.05)
	await _frames(400)
	var larga := float(occhio.get_instance_shader_parameter(&"pupilla"))
	vivo.abbaglio = 1.0
	await _frames(40)
	var stretta := float(occhio.get_instance_shader_parameter(&"pupilla"))
	_check(larga > 1.4 and stretta < larga * 0.7, "la pupilla si stringe con la luce (%.2f -> %.2f)" % [larga, stretta])
	vivo.abbaglio = 0.0

	# il modello
	var tri := 0
	for mi: MeshInstance3D in lei.get_model_instance().find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name) in ["Medusa_Gola", "Medusa_Denti", "Medusa_Strappo", "Medusa_Palpebre"]:
			tri += mi.mesh.get_faces().size() / 3
		if mi.name == "Medusa_Ciocche":
			var f := mi.mesh.get_faces()
			var vol := 0.0
			for i in range(0, f.size(), 3):
				vol += f[i].dot(f[i + 1].cross(f[i + 2]))
			# (nelle mesh di Godot le facce dritte girano in senso orario: volume negativo)
			_check(vol < 0.0, "le ciocche dei capelli sono girate verso fuori")
	_check(tri <= TETTO, "triangoli che si vedono: %d (al più %d)" % [tri, TETTO])

	# i gesti
	var ap := lei.get_model_instance().find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := lei.get_model_instance().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for g: String in PRIMA_BUILD + ACQUA_E_VETRO:
		_check(ap.has_animation(StringName("gesti/" + g)), "c'è il gesto " + g)
	var segni := lei.gesto(&"manata")
	_check(absf(float(segni.get("colpo", 0.0)) - 0.46) < 0.01, "la manata dice quando colpisce")
	await _frames(5)
	_check(ap.current_animation == &"gesti/manata", "e parte")
	# le prese: la testa del giocatore cade dove la vuole la clip, e lei è dalla parte giusta
	var cam := Transform3D(Basis.looking_at(Vector3(0.6, 0.0, -0.8)), Vector3(3.0, 1.7, -2.0))
	for g: StringName in [&"prende_viso", &"abbraccia"]:
		_check(lei.metti_presa(cam, g), "la presa %s dice dove sta la testa" % g)
		var o: Array = MedusaAffacciata.dati_gesto(g).occhi
		_check((lei.global_transform * Vector3(o[0], o[1], o[2])).distance_to(cam.origin) < 0.01, "%s: la testa è al suo posto" % g)
		var davanti: bool = (lei.global_position - cam.origin).dot(-cam.basis.z) > 0.0
		_check(davanti == (g == &"prende_viso"), "%s: lei è %s" % [g, "davanti" if g == &"prende_viso" else "alle spalle"])
	lei.global_transform = Transform3D.IDENTITY
	# al bordo i due tentacoli grossi passano davanti al petto in ogni istante di ogni gesto
	ap.stop()
	var petto := sk.find_bone("petto")
	var peggio := 9.0
	var dove := ""
	for g: String in PRIMA_BUILD + ["affacciata"]:
		if g in ["prende_viso", "abbraccia"]:
			continue
		var a := ap.get_animation(StringName("gesti/" + g))
		for k in 5:
			ap.play(StringName("gesti/" + g))
			ap.seek(a.length * k / 4.01, true)
			sk.force_update_all_bone_transforms()
			var inv := sk.get_bone_global_pose(petto).affine_inverse()
			var davanti := 0
			for b in sk.get_bone_count():
				var n := sk.get_bone_name(b)
				if n.begins_with("tentacolo_03") or n.begins_with("tentacolo_04"):
					var p := inv * sk.get_bone_global_pose(b).origin
					if absf(p.x) < 0.30 and p.z > 0.15 and p.y > -0.15 and p.y < 0.35:
						davanti += 1
			if davanti < peggio:
				peggio = davanti
				dove = g
	_check(peggio >= 2, "il busto è avvolto in tutti i gesti del bordo (al meno %d ossa davanti, in %s)" % [peggio, dove])
	lei.queue_free()
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
