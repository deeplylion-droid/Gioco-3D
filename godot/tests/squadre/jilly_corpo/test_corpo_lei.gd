extends Node
## Il corpo vivo di lei (CorpoLei): stati, cuore, pupilla che si stringe con la luce; ciocche girate dalla parte giusta;
## triangoli entro il tetto; i gesti coi loro segni, il busto sempre coperto dai tentacoli che la avvolgono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_corpo_lei.gd

const M := "res://assets/models/medusa/"
const PRIMA_BUILD := ["affiora", "si_copre", "coperta", "scivola_sotto", "cucu", "manata", "offre", "offre_attesa", "ripassa_orma",
	"ripassa_orma_palmo", "prova_sorriso", "nasconde_dietro", "io_e_te", "prende_viso", "abbraccia", "in_fila", "tocca_segno"]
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

	# i capelli arrivano dopo la testa, e poi si fermano
	var massimo := 0.0
	for i in 12:
		lei.global_position.x += 0.05
		await get_tree().process_frame
		massimo = maxf(massimo, vivo.trascina.length())
	_check(massimo > 0.02 and massimo <= 0.1201 and vivo.trascina.x < 0.0, "i capelli restano indietro quando si sposta (%.3f m)" % massimo)
	await _frames(150)
	_check(vivo.trascina.length() < 0.012, "e poi si posano (%.4f m)" % vivo.trascina.length())
	lei.global_position = Vector3.ZERO
	await _frames(2)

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

	# le radici: ogni tentacolo nasce da un colletto che arriva dentro il soffitto della campana, e lo segue quando si schiaccia
	var rad := lei.get_model_instance().find_child("Medusa_Radici", true, false) as MeshInstance3D
	_check(rad != null and rad.get_active_material(0) is ShaderMaterial, "le radici dei tentacoli ci sono, col loro materiale")
	if rad:
		var corpo := lei.get_model_instance().find_child("Medusa", true, false) as MeshInstance3D
		corpo.set_blend_shape_value(corpo.find_blend_shape_by_name(&"campana_schiaccia"), 0.7)
		await _frames(2)
		_check(is_equal_approx(rad.get_blend_shape_value(rad.find_blend_shape_by_name(&"campana_schiaccia")),
				corpo.get_blend_shape_value(corpo.find_blend_shape_by_name(&"campana_schiaccia"))), "e seguono la campana quando si schiaccia")
		corpo.set_blend_shape_value(corpo.find_blend_shape_by_name(&"campana_schiaccia"), 0.0)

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
	# la minaccia: tre sagome che si alternano; mai le mani alla stessa altezza; la testa inclinata oltre 25° anche mentre ti segue
	var viste := {}
	for i in 3:
		viste[MedusaAffacciata.clip_da_suonare(ap, &"inseguimento/incombe")] = true
	_check(viste.size() == 3, "tre sagome della minaccia, a turno (%d)" % viste.size())
	var bersaglio := Vector3(0.0, 3.6, 4.5)
	lei.segui_con_la_testa(1.0, 0.01)
	var pm := lei.get_model_instance().find_child("PosaMinaccia", true, false) as PosaMinaccia
	# (la posa coi modificatori applicati si legge solo mentre lo scheletro la manda alla pelle)
	var vera := {}
	sk.skeleton_updated.connect(func() -> void:
		for n in ["mano.L", "mano.R", "testa", "braccio.L"]:
			vera[n] = sk.get_bone_global_pose(sk.find_bone(n)))
	for clip: StringName in viste:
		ap.play(clip)
		var pari := 9.0
		var storta := 90.0
		var durata := ap.get_animation(clip).length
		for i in 8:
			ap.seek(durata * i / 8.0, true)
			for f in 3:
				lei._bersaglio.global_position = bersaglio
				await get_tree().process_frame
			if clip != &"inseguimento/incombe_ferma" or i in [0, 1, 2, 3, 5]:      # (nello scatto le mani si scambiano e la testa passa per il dritto)
				pari = minf(pari, absf(vera["mano.L"].origin.y - vera["mano.R"].origin.y))
				storta = minf(storta, absf(rad_to_deg(pm._inclinata(vera["testa"].basis.orthonormalized()))))
		_check(pari > 0.08, "%s: le mani non sono mai alla stessa altezza (al meno %.2f m)" % [clip, pari])
		_check(storta > 25.0, "%s: la testa resta inclinata troppo (al meno %.0f gradi)" % [clip, storta])
	_check(vera["braccio.L"].basis.get_scale().x > 1.05, "e le braccia si allungano")
	lei.segui_con_la_testa(0.0, 0.01)
	await _frames(5)
	# al bordo i due tentacoli grossi passano davanti al petto in ogni istante di ogni gesto
	ap.stop()
	var petto := sk.find_bone("petto")
	var peggio := 9.0
	var dove := ""
	for g: String in PRIMA_BUILD + ["affacciata"]:
		if g in ["prende_viso", "abbraccia", "in_fila"]:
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
