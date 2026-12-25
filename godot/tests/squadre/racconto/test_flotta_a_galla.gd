extends Node
## La flotta nel livello vero, sull'acqua vera della piscina: a terra fino al blackout; al buio, a piscina vuota, non si vede; quando la piscina
## è tornata piena galleggia sul pelo e lo segue; l'arancione viene davanti a chi gioca e aspetta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/racconto/test_flotta_a_galla.gd

var _male := 0


func _ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  NO    ", cosa)
	if not c:
		_male += 1


func _ready() -> void:
	_run.call_deferred()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Lo scarto più grande dal pelo dell'acqua (m), di quelle che non toccano il fondo.
func _scarto(fl: Node, acqua: WaterBody) -> float:
	var s := absf(fl.arancione.global_position.y - acqua.get_surface_height(fl.arancione.global_position))
	for i in fl._posti.size():      # (senza schermo il MultiMesh non ridà le posizioni)
		var o: Vector3 = fl._posti[i].origin
		if o.y > fl._fondi[i] + 0.001:
			s = maxf(s, absf(o.y - acqua.get_surface_height(o)))
	return s


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Regista.attivo = false      # (la piscina la riempie la prova)
	MenuProva.parti(get_tree(), "sala_pompe")
	for i in 4000:
		await get_tree().process_frame
		var q := GameState.player
		if q and is_instance_valid(q) and q.is_inside_tree() and q.input_enabled and i > 60:
			break
	# (la sala si finisce di montare un po' dopo il giocatore)
	for i in 3000:
		if get_tree().current_scene and get_tree().current_scene.get_node_or_null(^"30_racconto_flotta") and get_tree().current_scene.get_node_or_null(^"Piscina/AcquaPozza"):
			break
		await get_tree().process_frame
	await _passi(60)
	var liv := get_tree().current_scene
	var fl := liv.get_node_or_null(^"30_racconto_flotta")
	var piscina := liv.get_node_or_null(^"Piscina/SvuotaPiscina") as PiscinaOnde
	var acqua := liv.get_node_or_null(^"Piscina/AcquaPozza") as WaterBody
	var p := GameState.player
	_ok(fl != null and piscina != null and acqua != null, "flotta, piscina e acqua ci sono")
	GameState.luci = GameState.Luci.values()[0]
	piscina.vasca.fill = 0.0
	await _passi(20)
	print("acqua: vuota %s, livello %.2f, fondo %.2f, rettangolo %s" % [acqua.is_empty(), acqua.level, acqua.bottom, acqua.get_rect()])
	_ok(fl.barchette.visible and fl.stato == fl.Stato.A_TERRA, "prima del blackout sono a terra")
	GameState.luci = GameState.Luci.BLACKOUT
	await _passi(20)
	_ok(not fl.barchette.visible and not fl.arancione.visible, "al buio, a piscina vuota, non si vedono")
	var vicino := Vector3(0, 0.05, -14.5)
	p.teleport(vicino)
	p.look_at_point(Vector3(0, -1.9, 0))
	await _passi(20)
	piscina.riempi()
	await _passi(120)
	_ok(not fl.barchette.visible, "mai sotto gli occhi")
	p.look_at_point(vicino + Vector3(0, 1.6, -10))
	await _passi(60)
	var n: int = fl.barchette.multimesh.visible_instance_count
	print("a galla: %d bianche, livello %.2f, scarto %.3f m, arancione %s" % [n, acqua.level, _scarto(fl, acqua), fl.arancione.global_position.snappedf(0.01)])
	_ok(fl.barchette.visible and fl.arancione.visible and n > 25, "la piscina è piena: galleggiano")
	_ok(_scarto(fl, acqua) < 0.04, "sul pelo vero")
	# il livello si muove: lo seguono
	var pieno := piscina.vasca.fill
	var alto := acqua.level
	piscina.vasca.fill = pieno * 0.8
	await _passi(90)
	print("livello da %.2f a %.2f, scarto %.3f m" % [alto, acqua.level, _scarto(fl, acqua)])
	_ok(acqua.level < alto - 0.05 and _scarto(fl, acqua) < 0.04, "seguono il pelo che scende")
	piscina.vasca.fill = pieno
	await _passi(90)
	# sulla spiaggia, dove l'acqua comincia
	var sp := liv.get_viewport().world_3d.direct_space_state
	var riva := Vector3.INF
	for i in 120:
		var q := Vector3(0.6, -0.1, -13.0 + i * 0.1)
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 4.0, Layers.WORLD))
		if not h.is_empty() and h.position.y < acqua.level + 0.10:
			riva = h.position
			break
	_ok(riva != Vector3.INF, "la riva è a %s" % riva.snappedf(0.01))
	var arrivi := [0]
	fl.arrivata.connect(func(): arrivi[0] += 1)
	p.teleport(riva + Vector3(0, 0.05, -0.5))
	p.look_at_point(fl.arancione.global_position)
	var secondi := 0.0
	var vicina := INF
	while arrivi[0] == 0 and secondi < 90.0:
		await get_tree().physics_frame
		secondi += get_physics_process_delta_time()
		for t: Transform3D in fl._posti:
			vicina = minf(vicina, Vector2(t.origin.x - fl.arancione.global_position.x, t.origin.z - fl.arancione.global_position.z).length())
	var d := Vector2(fl.arancione.global_position.x - p.global_position.x, fl.arancione.global_position.z - p.global_position.z).length()
	if arrivi[0] == 0:
		print("libere %d, arrivo %s, strada %d, chi gioca %s" % [fl._libere.size(), fl._arrivo, fl._strada.size(), p.global_position.snappedf(0.01)])
	print("viene in %.0f s, a %.2f m da chi gioca; la più vicina delle altre a %.2f m" % [secondi, d, vicina])
	_ok(arrivi[0] == 1 and secondi > 34.0 and secondi < 65.0 and d < 2.4, "l'arancione arriva")
	_ok(vicina > 0.24, "senza passare dentro le altre")
	GameState.luci = GameState.Luci.values()[0]
	await _passi(10)
	_ok(fl.stato == fl.Stato.A_TERRA and fl.barchette.multimesh.visible_instance_count == -1, "ripartendo da prima tornano a terra")
	print("test_flotta_a_galla: ", "OK" if _male == 0 else "%d NO" % _male)
	get_tree().quit(1 if _male else 0)
