extends Node
## Il corpo di lei è quello approvato, dappertutto: i materiali della 0.6.1 su ogni superficie, niente pezzi in più, nessuna immagine
## caricata due volte. E quello che si muove da solo (CorpoLei): il battito nella campana, la pupilla, le vene, i capelli che arrivano dopo.
## Poi i gesti al bordo, l'ombra che da lontano si spegne, la fodera che segue la campana.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/jilly_corpo/test_corpo_lei.gd

const M := "res://assets/models/medusa/"
## Superficie del modello -> il suo materiale nel gioco (vuoto: quello del modello).
const VESTITO := {"M_pelle": "medusa_pelle_bagnata.tres", "M_capelli": "medusa_capelli_bagnata.tres", "M_ciocche": "medusa_ciocche_bagnata.tres",
	"M_mani": "medusa_mani_bagnata.tres", "M_orbita": "medusa_orbita_bagnata.tres", "M_tentacoli": "medusa_tentacoli_bagnata.tres",
	"M_occhio_bulbo": "medusa_occhio.tres", "M_palpebre": "medusa_palpebre_bagnata.tres", "M_campana": "", "M_campana_interno": "",
	"M_occhio_cornea": "", "M_denti": "", "M_fauce_carne": "", "M_strappo": ""}
const AL_BORDO := ["affiora", "si_copre", "coperta", "scivola_sotto", "cucu", "manata", "offre", "offre_attesa", "prova_sorriso", "nasconde_dietro",
	"io_e_te", "tocca_segno"]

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
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	get_tree().root.add_child(lei)
	await _frames(3)
	var modello := lei.get_model_instance()

	# i materiali: gli stessi della 0.6.1 su ogni superficie
	var viste := {}
	var storti := PackedStringArray()
	var doppie := PackedStringArray()
	for mi: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var suo := mi.mesh.surface_get_material(s)
			viste[suo.resource_name] = true
			var m := mi.get_active_material(s)
			if not VESTITO.has(suo.resource_name):
				storti.append("%s: %s non è un pezzo suo" % [mi.name, suo.resource_name])
			elif VESTITO[suo.resource_name] != "" and m.resource_path != M + VESTITO[suo.resource_name]:
				storti.append("%s: %s ha %s" % [mi.name, suo.resource_name, m.resource_path])
			var b := suo as BaseMaterial3D
			for t in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_EMISSION]:
				var im := b.get_texture(t) if b else null
				if im and im.get_width() > 1024:
					doppie.append("%s: %s" % [suo.resource_name, im.resource_path.get_file()])
	_check(storti.is_empty() and viste.size() == VESTITO.size(), "ogni superficie ha il materiale approvato (%d pezzi) %s" % [viste.size(), storti])
	_check(doppie.is_empty(), "nessuna immagine grande dentro il modello: stanno una volta sola in memoria %s" % doppie)
	var campana := modello.find_child("Medusa", true, false) as MeshInstance3D
	var occhio := modello.find_child("Medusa_Occhio", true, false) as MeshInstance3D
	var vetro: ShaderMaterial
	for s in campana.mesh.get_surface_count():
		if campana.mesh.surface_get_material(s).resource_name == "M_campana":
			vetro = campana.get_active_material(s) as ShaderMaterial
	_check(vetro and vetro.shader == LeiOblo.CAMPANA.shader and vetro.get_shader_parameter(&"tex_colore") == LeiOblo.CAMPANA.get_shader_parameter(&"tex_colore"),
			"la campana è il suo vetro")

	# quello che si muove
	var vivo := lei.vivo
	_check(vivo != null, "ha chi muove il battito")
	if vivo == null:
		_fine()
		return
	vivo.segue_umore = false
	vivo.stato(&"bambola", 0.05)
	await _frames(40)
	_check(is_zero_approx(float(campana.get_instance_shader_parameter(&"cuore"))) and is_equal_approx(float(occhio.get_instance_shader_parameter(&"pupilla")), 1.0)
			and is_equal_approx(float(campana.get_instance_shader_parameter(&"luce")), CorpoLei.LUCE), "da bambola è ferma: cuore spento, pupilla e luce com'erano")
	vivo.stato(&"curiosa", 0.05)
	await _frames(60)
	var a1 := float(campana.get_instance_shader_parameter(&"fase"))
	await _frames(5)
	_check(float(campana.get_instance_shader_parameter(&"cuore")) > 0.95 and float(campana.get_instance_shader_parameter(&"fase")) != a1, "da viva il cuore batte")
	_check(float(occhio.get_instance_shader_parameter(&"vene")) < 0.01, "e l'occhio è calmo")
	vivo.stato(&"furiosa", 0.05)
	await _frames(60)
	_check(float(occhio.get_instance_shader_parameter(&"vene")) > 0.95, "furiosa: l'occhio si riempie di vene")
	vivo.stato(&"curiosa", 0.05)
	vivo.pupilla_a(1.7, 0.05)
	await _frames(20)
	_check(absf(float(occhio.get_instance_shader_parameter(&"pupilla")) - 1.7) < 0.05, "le scene le allargano la pupilla")
	vivo.lascia(&"pupilla")
	await _frames(240)
	var larga := float(occhio.get_instance_shader_parameter(&"pupilla"))
	vivo.abbaglio = 1.0
	await _frames(40)
	var stretta := float(occhio.get_instance_shader_parameter(&"pupilla"))
	_check(absf(larga - 1.0) < 0.06 and stretta < larga * 0.8, "torna com'era, e la luce la stringe (%.2f -> %.2f)" % [larga, stretta])
	vivo.abbaglio = 0.0

	# i capelli arrivano dopo la testa, e poi si fermano: allora le forme sono a zero
	var ciocche := modello.find_child("Medusa_Ciocche", true, false) as MeshInstance3D
	var ix := ciocche.find_blend_shape_by_name(&"capelli_x")
	_check(ix >= 0 and is_zero_approx(ciocche.get_blend_shape_value(ix)), "da ferma i capelli stanno come nel modello")
	var massimo := 0.0
	for i in 12:
		lei.global_position.x += 0.05
		await get_tree().process_frame
		massimo = maxf(massimo, -ciocche.get_blend_shape_value(ix))
	_check(massimo > 0.02 and massimo <= 0.1301, "restano indietro quando si sposta (%.3f m)" % massimo)
	await _frames(240)
	var resto := 0.0
	for f in CorpoLei.CAPELLI:
		resto = maxf(resto, absf(ciocche.get_blend_shape_value(ciocche.find_blend_shape_by_name(f))))
	_check(resto < 0.012, "e poi si posano (%.4f m)" % resto)
	lei.global_position = Vector3.ZERO
	await _frames(2)

	# i gesti al bordo: ci sono, coi loro segni, e i tentacoli stanno dove li ha l'«affacciata»
	var ap := modello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var segni := lei.gesto(&"manata")
	_check(absf(float(segni.get("colpo", 0.0)) - 0.46) < 0.01 and ap.current_animation == &"gesti/manata", "la manata parte e dice quando colpisce")
	ap.stop()
	var qui := func(nome: StringName, t: float) -> PackedVector3Array:
		ap.play(nome)
		ap.seek(t, true)
		sk.force_update_all_bone_transforms()
		var out := PackedVector3Array()
		# (rispetto alla campana, che li porta con sé: quando affiora è ancora mezza sotto)
		var vita := sk.get_bone_global_pose(sk.find_bone("campana")).origin
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).begins_with("tentacolo"):
				out.append(sk.get_bone_global_pose(b).origin - vita)
		return out
	var sua: PackedVector3Array = qui.call(&"affacciata", 0.0)
	var fuori := 0.0
	var fodera := modello.find_child("Medusa_Interno", true, false) as MeshInstance3D
	var staccata := 0.0
	for g: String in AL_BORDO:
		_check(ap.has_animation(StringName("gesti/" + g)), "c'è il gesto " + g)
		if not ap.has_animation(StringName("gesti/" + g)):
			continue
		var p: PackedVector3Array = qui.call(StringName("gesti/" + g), 0.0)
		for i in p.size():
			fuori = maxf(fuori, p[i].distance_to(sua[i]))
		staccata = maxf(staccata, absf(fodera.get_blend_shape_value(fodera.find_blend_shape_by_name(&"campana_schiaccia"))
				- campana.get_blend_shape_value(campana.find_blend_shape_by_name(&"campana_schiaccia"))))
	_check(fuori < 0.01, "ogni gesto comincia coi tentacoli dove stanno: nessun salto (%.3f m)" % fuori)
	_check(staccata < 0.01, "la fodera della campana si schiaccia con lei (%.3f)" % staccata)
	# chi si copre o scivola sotto finisce a occhio chiuso: con un'altra clip lo riapre
	ap.play(&"gesti/scivola_sotto")
	ap.seek(1.0, true)
	await _frames(3)
	var chiusa := vivo.palpebra_clip
	ap.play(&"inseguimento/incombe")
	await _frames(40)
	_check(chiusa > 0.95 and is_zero_approx(vivo.palpebra_clip) and not lei.occhio_chiuso(), "finito un gesto a occhio chiuso, lo riapre (%.2f -> %.2f)" % [chiusa, vivo.palpebra_clip])
	ap.play(&"affacciata")

	# l'ombra: da lontano si spegne, da vicino torna; chi fa solo ombra non si tocca
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.global_position = Vector3(0, 1.6, 6.0)
	await _frames(30)
	_check(campana.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "da vicino fa ombra")
	cam.global_position = Vector3(0, 1.6, lei.ombra_fino_a + 1.0)
	await _frames(30)
	_check(campana.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "appena oltre la fa ancora: non lampeggia")
	ciocche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	cam.global_position = Vector3(0, 1.6, lei.ombra_fino_a + 4.0)
	await _frames(30)
	_check(campana.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and ciocche.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
			"da lontano no")
	cam.global_position = Vector3(0, 1.6, 6.0)
	await _frames(30)
	_check(campana.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "e torna")
	lei.queue_free()
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
