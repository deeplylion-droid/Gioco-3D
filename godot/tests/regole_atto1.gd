extends Node
## L'inizio della partita, dal risveglio con lo squalo al primo blackout, giocato da solo dagli occhi di chi gioca: gli stessi passi di
## test_strada_080 (tratto 1), scritti senza nominare niente che nella 0.6.1 non c'è. Si guarda o si ascolta con regole_guarda.gd.
## Uso: regole_atto1.gd <cartella> modo=foto|suoni|righe [ogni=2.5] [fino=stanzino|sala|pompe|blackout] [morte=1]

const LEVEL := "res://scenes/sala_principale.tscn"
const INTERNI := Vector3(-9.7, 0.0, 40.9)

var s: RefCounted
var o: Node
var level: Node
var tec: Node3D
var _fermo := false
var _ok := 0
var _ko := 0
var _a := {}
var p: Player:
	get:
		return GameState.player if GameState.player and is_instance_valid(GameState.player) else null


func _ready() -> void:
	_run.call_deferred()


func _qui(f: String) -> String:
	return String((get_script() as Script).resource_path).get_base_dir().path_join(f)


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		_fermo = true
		printerr("  FALLITO ", cosa)


func _run() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	for x in args:
		if "=" in x:
			_a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	seed(7)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var g: Script = (Game as Node).get_script()
	if g.get_script_property_list().any(func(q: Dictionary) -> bool: return q.name == "come_nel_gioco") or "static var come_nel_gioco" in g.source_code:
		g.set(&"come_nel_gioco", true)
	RisveglioSqualo.forza_nei_test = true
	if _a.has("lingua"):
		get_node(^"/root/Lingua").call(&"imposta", _a["lingua"])
	if _a.get("joypad", "0") == "1":
		(load("res://scripts/ui/tasti.gd") as Script).set(&"_joypad", true)
	if get_node_or_null(^"/root/Regista"):
		get_node(^"/root/Regista").set(&"attivo", true)
	o = (load(_qui("regole_guarda.gd")) as GDScript).new()
	o.cartella = args[0]
	o.modo = _a.get("modo", "foto")
	o.ogni = float(_a.get("ogni", "2.5"))
	o.disegni = int(_a.get("disegni", "2"))
	o.da = float(_a.get("da", "0"))
	o.a = float(_a.get("a", "1e9"))
	o.veri = _a.get("veri", "0") == "1"
	o.vivi = int(_a.get("vivi", "0"))
	o.con_luci = _a.get("luci", "0") == "1"
	o.varianti = _a.get("varianti", "0") != "0"
	if o.varianti and _a["varianti"] != "1":
		o.solo_prove = (_a["varianti"] as String).split(",")
	o.sonde_finite = _a.get("sonde", "0") == "1"
	o.spie = _a.get("spie", "0") == "1"
	if _a.get("cubo", "0") == "1":
		(load("res://addons/acqua/scripts/water_env_capture.gd") as Script).set(&"spia", Callable(o, &"_faccia"))
	if _a.get("ferma", "0") == "1":
		(load("res://addons/acqua/scripts/water_ripple_sim.gd") as Script).set(&"prova_ferma", true)
		print("INCRESPATURE ferme mentre non si disegna: ", (load("res://addons/acqua/scripts/water_ripple_sim.gd") as Script).get(&"prova_ferma"))
	if _a.has("succhi"):
		for x in (_a["succhi"] as String).split(","):
			o.succhi.append(int(x))
	if _a.has("acque"):
		for x in (_a["acque"] as String).split(","):
			o.acque.append(int(x))
	if _a.has("prepara"):
		o.prepara = (_a["prepara"] as String).split_floats(",")
	if _a.has("quando"):
		o.quando = (_a["quando"] as String).split_floats(",")
	if o.modo == "foto":
		Grafica.applica_preset("alto" if o.veri else "basso")
	get_tree().root.add_child(o)
	s = (load(_qui("regole_passi.gd")) as GDScript).new(self, check)
	GameState.player_died.connect(func(causa: Variant) -> void: print("  morto (%s)" % causa))
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	await get_tree().process_frame
	await get_tree().process_frame
	o.vai("risveglio")
	for i in 60 * 120:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and p and p.is_inside_tree() and p.input_enabled and not GameState.is_restoring():
			break
	level = get_tree().current_scene
	tec = level.get_node_or_null(^"Tecnici") as Node3D
	check(p != null and p.input_enabled, "si gioca")
	if _a.has("inizio"):
		await o.disegna_per(int(_a["inizio"]))
	await _atto()
	o.vai("fine")
	await s.passi(60)
	o.finisci()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0)


func _fin(dove: String) -> bool:
	return _a.get("fino", "blackout") == dove


func _acqua() -> float:
	return p.water_pack.tank_amount


func _atto() -> void:
	var interni := level.get_node(^"Interni") as Node3D
	o.vai("corridoio")
	if not await s.vai("dal corridoio del risveglio agli spogliatoi", [Vector3(4.3, 0, 39.6), Vector3(-2.9, 0, 39.6), Vector3(-2.9, 0, 37.0)]):
		return
	o.vai("spogliatoi")
	if not await s.vai("dentro lo stanzino", [Vector3(-1.5, 0, 34.0), Vector3(-1.0, 0, 32.45), Vector3(2.5, 0, 32.45), Vector3(3.6, 0, 32.47)]):
		return
	o.vai("stanzino")
	var z := level.find_children("*", "PackPickup", true, false)
	var preso := func() -> bool: return p.water_pack.equipped and p.has_item(&"zaino_pompa")
	await s.passi(30)
	await s.usa(z[0] as Node3D, preso, 3, 150)
	check(preso.call(), "lo zaino-pompa in spalla")
	await s.passi(60)
	if _fermo or _fin("stanzino"):
		return
	o.vai("lavapiedi")
	if not await s.vai("al lavapiedi", [Vector3(2.5, 0, 32.45), Vector3(-1.0, 0, 32.45), Vector3(-0.45, 0, 31.2), Vector3(0, 0, 29.3)]):
		return
	var lavapiedi: Vector3 = Vector3(9.7, -0.1, -13.2) + INTERNI
	check(await s.aspira(lavapiedi, 19.9), "la tanica si riempie dal lavapiedi (%.1f l)" % _acqua())
	if not await s.vai("davanti al tornello", [Vector3(0, 0, 26.6), Vector3(0.5, 0, 24.95)]):
		return
	o.vai("tornello")
	var pulsante := interni.get_node(^"Meccanismi/PulsanteTornello") as WaterButton
	check(await s.spruzza(pulsante, func() -> bool: return pulsante.powered, 5.0), "il getto preme il pulsante del tornello")
	if not await s.vai("oltre il tornello", [Vector3(0, 0, 25.0), Vector3(0.6, 0, 23.3)]):
		return
	o.vai("saracinesca")
	var turbina := interni.get_node(^"Meccanismi/TurbinaSaracinesca") as Turbine
	var porta := interni.get_node(^"Meccanismi/Saracinesca")
	# (nella 0.6.1 con una tanica non si arriva in cima: qui si vuole andare avanti, con le velocità di adesso)
	porta.set(&"open_speed", 0.2)
	porta.set(&"close_speed", 0.06)
	for giro in 5:
		await s.spruzza(turbina, func() -> bool: return bool(porta.get(&"is_open")) or _acqua() < 0.05, 12.0)
		await s.finche(func() -> bool: return bool(porta.get(&"is_open")), 3.0)
		if bool(porta.get(&"is_open")):
			break
		if not await s.vai("al lavapiedi e ritorno, %d" % (giro + 1), [Vector3(0, 0, 25.0), Vector3(0, 0, 26.6), Vector3(0, 0, 29.3)]):
			return
		await s.aspira(lavapiedi, 19.9)
		if not await s.vai("di nuovo alla turbina", [Vector3(0, 0, 26.6), Vector3(0, 0, 25.0), Vector3(0.6, 0, 23.3)]):
			return
	check(bool(porta.get(&"is_open")), "la turbina alza la saracinesca")
	if _fermo or not await s.chinato("accovacciati sotto la saracinesca", [Vector3(0, 0, 21.5), Vector3(0, 0, 20.3), Vector3(0, 0, 18.5)]):
		return
	o.vai("sala ingresso")
	if not await s.vai("nella sala, fino alla statua", [Vector3(0, 0, 14.4)]):
		return
	p.look_at_point(Vector3(0, 2.4, 4.0))
	await s.passi(300)
	if _fin("sala"):
		return
	if not await s.trova("al bordo della piscina", Vector3(7.35, 0, 2.0)):
		return
	o.vai("piscina")
	var pozza := level.get_node(^"Piscina/Pozza") as WaterTank
	var svuota := level.get_node(^"Piscina/SvuotaPiscina")
	var pieni := 0
	while pozza.fill > 0.001 and pieni < 9:
		s.guarda(Vector3(13.0, 0.5, 2.0))
		await s.passi(20)
		Input.action_press(&"spray")
		await s.finche(func() -> bool: return _acqua() < 0.05, 14.0)
		Input.action_release(&"spray")
		s.guarda(Vector3(6.5, -1.5, 2.0))
		await s.passi(20)
		Input.action_press(&"suck")
		await s.finche(func() -> bool: return _acqua() > 19.95 or pozza.fill <= 0.001 or bool(svuota.get(&"scola")), 10.0)
		Input.action_release(&"suck")
		pieni += 1
		if bool(svuota.get(&"scola")):
			await s.finche(func() -> bool: return pozza.fill <= 0.001, 6.0)
	check(pozza.fill <= 0.001, "la piscina si svuota (%d pieni)" % pieni)
	o.vai("piscina vuota")
	if _fermo or not await s.vai("giù nella piscina vuota", [Vector3(5.6, 0, 2.0)]):
		return
	(level.get_node(^"Piscina/EnigmaGiocattoli") as EnigmaGiocattoli).metti_al_posto()
	var bottone := level.get_node(^"Piscina/PulsantePortello") as WaterButton
	var portello := level.get_node(^"Piscina/Portello")
	check(await s.finche(func() -> bool: return bottone.enabled, 8.0), "il pulsante della botola si accende")
	await s.passi(200)
	if not await s.trova("davanti al pulsante", Vector3(1.6, -2.2, 0.9)):
		return
	check(await s.spruzza(bottone, func() -> bool: return bottone.powered or bool(portello.get(&"is_open")), 6.0), "il getto preme il pulsante")
	check(await s.finche(func() -> bool: return bool(portello.get(&"is_open")), 8.0), "e il portello si apre")
	await s.passi(60)
	if _fermo or not await s.trova("intorno al buco, dal lato della scala", Vector3(0.0, -2.2, 3.4)):
		return
	o.vai("scala del pozzo")
	p.set_look(0.0, deg_to_rad(-60.0))
	Input.action_press(&"move_forward")
	check(await s.finche(func() -> bool: return not p.is_on_ladder() and p.is_on_floor() and p.global_position.y < -8.5, 18.0), "giù per la scala del pozzo")
	Input.action_release(&"move_forward")
	o.vai("camera delle onde e tunnel")
	if _fermo or not await s.vai("la camera delle onde e il tunnel fino alla sala pompe", [tec.to_global(Vector3(4.0, 0, 0.3)), tec.to_global(Vector3(16.0, 0, 0.3)),
			tec.to_global(Vector3(23.0, 0, 0.0)), tec.to_global(Vector3(27.0, 0, 0.0)), tec.to_global(Vector3(31.0, 0, 0.0))]):
		return
	o.vai("sala pompe")
	if _fin("pompe"):
		return
	var r: Node = level.get(&"risveglio")
	for i in 3:
		var t := (r.get(&"turbine") as Array)[i] as Turbine
		if not await _acqua_dalle_pompe(i):
			return
		var c := tec.to_local(t.global_position)
		if not await s.trova("alla turbina %d" % (i + 1), tec.to_global(Vector3(c.x, 0.0, c.z + 2.4))):
			return
		await s.spruzza(t, func() -> bool: return int(r.get(&"avviate")) > i, 8.0)
		check(await s.finche(func() -> bool: return int(r.get(&"avviate")) > i, 3.0), "la turbina %d avvia la sua pompa" % (i + 1))
		if i == 1 and _a.get("monitor", "0") == "1":
			# (chi sente il clic va a vedere il monitor: lo spavento CAM 3)
			await s.trova("davanti al monitor", Vector3(-1.35, -9.0, 42.93))
			var m := level.find_child("Monitor", true, false)
			var tubo := m.get_node_or_null(m.get(&"luce_path") as NodePath) as Node3D if m else null
			if tubo:
				p.look_at_point(tubo.global_position)
			# (il Regista a volte dice di no, per esempio se si è appena spaventati in piscina: qui si vuole vedere)
			var c3 := level.find_child("Colpo3Cam3", true, false)
			if c3 and not bool(c3.get(&"in_corso")):
				print("  (CAM 3 fatto partire a mano)")
				c3.call(&"prova")
			await s.passi(330)
		if _fermo:
			return
	if not await _acqua_dalle_pompe(3) or not await s.trova("davanti alla leva dietro la grata", tec.to_global(Vector3(43.6, 0.0, -4.4))):
		return
	var leva: Node = r.get(&"leva")
	var finto := Node3D.new()
	level.add_child(finto)
	finto.global_position = tec.to_global((tec.get_node(^"Marker/marker_leva") as Node3D).position + Vector3(0, 0.45, 0))
	check(await s.spruzza(finto, func() -> bool: return bool(leva.get(&"abbassata")), 6.0), "il getto tira giù la leva grande")
	finto.queue_free()
	o.vai("il lampo e il blackout")
	# (chi gioca si guarda intorno: la festa dal posto della leva, il cuore, la vasca da cui sale il rosa, poi la porta)
	var coda := int(float(_a.get("coda", "11")) * 60.0)
	for i in coda:
		if i == 100:
			await _gira(tec.to_global(Vector3(36.0, 1.8, 0.0)))
		elif i == 560:
			await _gira(tec.to_global(Vector3(39.5, 1.2, -1.5)))
		elif i == 900:
			await _gira(tec.to_global(Vector3(36.5, 0.3, 0.9)))
		elif i == 1620:
			await _gira(tec.to_global(Vector3(46.0, 1.4, 1.4)))
		await s.passi(1)
	check(await s.finche(func() -> bool: return not bool((r.get(&"porta") as Node).get(&"bloccata")) and int(GameState.luci) == 2 and p != null and p.input_enabled, 40.0), "il risveglio: il lampo, il buio, la porta si sblocca")


## Lo sguardo va da solo verso [param q], in mezzo secondo.
func _gira(q: Vector3) -> void:
	var da := Vector2(p.yaw, p.pitch)
	p.look_at_point(q)
	var a := Vector2(p.yaw, p.pitch)
	for i in 30:
		var k := smoothstep(0.0, 1.0, (i + 1) / 30.0)
		p.set_look(lerp_angle(da.x, a.x, k), lerpf(da.y, a.y, k))
		await s.passi(1)


func _acqua_dalle_pompe(k: int) -> bool:
	if not await s.trova("alla vasca di raccolta, %d" % (k + 1), tec.to_global(Vector3(36.5, 0.0, 3.1))):
		return false
	check(await s.aspira(tec.to_global(Vector3(36.5, -0.15, 1.2))), "la tanica si riempie (%.1f l)" % _acqua())
	return not _fermo
