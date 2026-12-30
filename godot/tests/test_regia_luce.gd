extends Node
## L'immagine com'era nella 0.6.1 (RegiaLuce non tocca l'ambiente, LUT, fuoco lontano, vignettatura), il cuore di lei
## (LuceDiLei), i ruoli delle luci e il 40% (LuciBianche).
## godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_regia_luce.gd

var _male := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, vero: bool) -> void:
	print(("  ok  " if vero else "  MALE  ") + cosa)
	if not vero:
		_male += 1


func _aspetta(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func _run() -> void:
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")   # (al basso le chiavi non fanno ombra: si prova la luce piena)
	GameState.luci = GameState.Luci.PRIMA_DEL_RISVEGLIO
	var mondo := Node3D.new()
	get_tree().root.add_child(mondo)
	get_tree().current_scene = mondo
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/interni/ambiente_interni.tres") as Environment).duplicate()
	var env := we.environment
	mondo.add_child(we)
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()
	cam.position = Vector3(0, 1, 50)
	await _aspetta(0.2)
	var prima := _ambiente(env)
	mondo.add_child(ZonaLuce.nuova(&"interni", AABB(Vector3(-5, 0, -5), Vector3(10, 4, 10))))
	cam.position = Vector3(0, 1, 0)
	await _aspetta(1.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _aspetta(1.0)
	_ok("nessuno riscrive l'ambiente: né entrando in una zona né al blackout", _ambiente(env) == prima)
	_ok("l'esposizione è quella del file", is_equal_approx(env.tonemap_exposure, 1.0) and env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	var lut := env.adjustment_color_correction as ImageTexture3D
	_ok("la LUT di serie è «Notte fredda», 32 per lato, a 8 bit", Grafica.GRADING[int(Grafica.valore("color_grading"))] == "Notte fredda"
			and lut != null and lut.get_width() == 32 and lut.get_format() == Image.FORMAT_RGB8)
	var attr := cam.attributes as CameraAttributesPractical
	_ok("il fuoco lontano comincia a 14 m", attr != null and attr.dof_blur_far_enabled and is_equal_approx(attr.dof_blur_far_distance, 14.0))
	_ok("la Lente a riposo è spenta", not Grafica.lente.visible)
	Lente.palpebre(0.5, 0.0)
	await _aspetta(0.1)
	_ok("e si accende quando una scena la chiede", Grafica.lente.visible)
	Lente.palpebre(0.0, 0.0)
	await _aspetta(0.1)
	_ok("poi si rispegne", not Grafica.lente.visible)
	_ok("la vignettatura a riposo è leggera", Grafica._vignetta.stretta < 0.01)

	# lei
	var chi := Node3D.new()
	mondo.add_child(chi)
	var colpi := [0]
	LuceDiLei.colpo.connect(func(_v: float) -> void: colpi[0] += 1)
	var piu := 0.0
	for i in 60 * 12:
		LuceDiLei.segnala(chi, 0.0, Vector3.ZERO)
		await get_tree().process_frame
		piu = maxf(piu, LuceDiLei.battito)
	_ok("lontana: 55 battiti al minuto (%d in 12 s), colmo %.2f" % [colpi[0], piu], absi(colpi[0] - 11) <= 1 and piu > 0.8)
	for i in 120:
		LuceDiLei.segnala(chi, 1.0, Vector3(1, 2, 3))
		await get_tree().process_frame
	colpi[0] = 0
	for i in 60 * 6:
		LuceDiLei.segnala(chi, 1.0, Vector3(1, 2, 3))
		await get_tree().process_frame
	_ok("addosso: 140 (%d in 6 s)" % colpi[0], absi(colpi[0] - 14) <= 1 and LuceDiLei.punto == Vector3(1, 2, 3))
	_ok("e la vignettatura si stringe (%.2f)" % Grafica._vignetta.stretta, Grafica._vignetta.stretta > 0.85)
	LuceDiLei.trattieni(chi, true)
	await _aspetta(1.0)
	_ok("trattiene il fiato: il rosa si ferma", LuceDiLei.battito == 0.0)
	LuceDiLei.trattieni(chi, false)
	await _aspetta(4.0)
	_ok("se nessuno la segnala se ne va", LuceDiLei.vicinanza == 0.0)

	# ruoli e fila
	var chiave := RegiaLuce.chiave(mondo, Vector3(0, 3, 0), Vector3.ZERO, Color.WHITE, 10.0, {"sagoma": &"croce_oblo"})
	var lampada := OmniLight3D.new()
	lampada.light_energy = 10.0
	mondo.add_child(RegiaLuce.ruolo(lampada, &"pratica"))
	await _aspetta(0.1)
	LuciBianche.applica()
	_ok("la chiave è piena, la lampada al 40%", is_equal_approx(chiave.light_energy, 10.0) and is_equal_approx(lampada.light_energy, 4.0))
	LuciBianche.ripristina()
	_ok("la sagoma c'è", chiave.light_projector != null and chiave.shadow_enabled)
	for nome in SagomeLuce.NOMI:
		_ok("sagoma %s" % nome, SagomeLuce.dai(nome) != null)
	var morte: Array = []
	RegiaLuce.lampada_spenta.connect(func(n: Node3D, _p: Vector3) -> void: morte.append(n.name))
	for i in 4:
		var l := OmniLight3D.new()
		l.name = "l%d" % i
		l.position = Vector3(0, 1, -2.0 * i - 1.0)
		l.add_to_group(&"fila_prova")
		l.set_meta(RegiaLuce.STRADA, i == 1)
		mondo.add_child(l)
	RegiaLuce.spegni_fila(&"fila_prova", 0.2)
	await _aspetta(1.2)
	_ok("la fila muore da lontano verso di te, mai quella della strada (%s)" % str(morte), morte == [&"l3", &"l2", &"l0"])
	RegiaLuce.riaccendi_fila(&"fila_prova", 0.1)
	await _aspetta(0.8)
	_ok("e si riaccende", is_equal_approx((mondo.get_node(^"l3") as Light3D).light_energy, 1.0) and (mondo.get_node(^"l3") as Light3D).visible)
	var ar := RegiaLuce.area(mondo, Vector2(1, 1), Color.CYAN, 1.0)
	_ok("la luce di superficie (%s)" % ar.get_class(), ar.light_bake_mode == Light3D.BAKE_DISABLED)

	# il livello si ricarica: le luci liberate escono dagli elenchi (90 voci in più a ogni morte)
	var gi := VoxelGI.new()
	gi.set_meta(&"grafica_bake_automatico", false)
	gi.size = Vector3(20, 20, 20)
	mondo.add_child(gi)
	var tante := Node3D.new()
	mondo.add_child(tante)
	for i in 40:
		tante.add_child(OmniLight3D.new())
	await _aspetta(0.2)
	RegiaLuce.sfoltisci(gi)
	_ok("nel rimbalzo al massimo 28 luci (%d), fuori le altre (%d)" % [RegiaLuce.luci_nel_volume(gi).size(), RegiaLuce._sfoltite.size()],
			RegiaLuce.luci_nel_volume(gi).size() == RegiaLuce.LUCI_NEL_RIMBALZO and RegiaLuce._sfoltite.size() >= 12)
	tante.free()
	gi.free()
	await _aspetta(1.2)
	var morte_in_lista: Array = RegiaLuce._sfoltite.keys().filter(func(id: int) -> bool: return not is_instance_id_valid(id))
	_ok("liberate, escono dall'elenco (%d)" % morte_in_lista.size(), morte_in_lista.is_empty())

	print("REGIA LUCE: %s" % ("tutto bene" if _male == 0 else "%d controlli falliti" % _male))
	get_tree().quit(1 if _male else 0)


## Quello che RegiaLuce riscriveva: esposizione, contrasto, luce ambiente, nebbia.
func _ambiente(e: Environment) -> Array:
	return [e.tonemap_exposure, e.tonemap_agx_contrast, e.ambient_light_source, e.ambient_light_color, e.ambient_light_energy, e.volumetric_fog_density, e.sky]
