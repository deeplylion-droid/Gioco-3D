extends Node
## Ripartire dentro le quinte, nella sala vera: dopo una presa il giocatore ritrova il pavimento sotto i piedi, la zona già
## pronta, e il segno da cui era ripartito; lo spettacolo non si rivede.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_quinte_ripartenza.gd

var _no := 0


func check(v: bool, cosa: String) -> void:
	print("  %s %s" % ["OK " if v else "NO ", cosa])
	if not v:
		_no += 1


func _ready() -> void:
	_run.call_deferred()


func zona() -> ZonaQuinte:
	return get_tree().current_scene.find_child("ZonaQuinte", true, false) as ZonaQuinte if get_tree().current_scene else null


func aspetta(cosa: Callable, secondi := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secondi * 1000.0:
		if cosa.call():
			return true
		await get_tree().process_frame
	return false


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tornata(vecchia: int) -> bool:
	var s := get_tree().current_scene
	return s != null and s.get_instance_id() != vecchia and GameState.player != null and is_instance_valid(GameState.player) and zona() != null


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	await aspetta(func(): return GameState.player != null and zona() != null)
	await fisica(30)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	GameState.snapshot["order"] = 148
	GameState.player.teleport(ZonaQuinte.PORTA + Vector3(0.0, 0.05, -1.1))
	check(await aspetta(func(): return AttesaZone.e_pronta(&"show_quinte")), "la zona è pronta")
	var q := zona().quinte
	q._dopo_la_recita()
	await fisica(4)
	var a := TeatroOmbre.passerella(OmbraEsca.SEGNI[0])
	GameState.player.teleport(q.to_global(a) + Vector3(0, 0.05, 0))
	await fisica(20)
	check(int(GameState.snapshot.get("order", 0)) == 153, "il checkpoint del segno A (%s)" % str(GameState.snapshot.get("order")))
	var vecchia := get_tree().current_scene
	GameState.respawn()
	var tornato: bool = await aspetta(_tornata.bind(vecchia.get_instance_id()), 80.0)
	check(tornato, "la sala è tornata")
	if tornato:
		await fisica(90)
		q = zona().quinte
		check(q != null and q.costruita, "le quinte ci sono già")
		if q:
			var l := q.to_local(GameState.player.global_position)
			check(absf(l.y) < 0.15 and Vector2(l.x - a.x, l.z - a.z).length() < 1.2, "in piedi sul segno A (%s)" % str(l.snapped(Vector3.ONE * 0.01)))
			check(q.stato_recita == 2 and q.regola.segno == 0 and q.regola.stato >= OmbraEsca.Stato.INVITO, "si riparte dal faro, senza lo spettacolo (%s)" % OmbraEsca.Stato.keys()[q.regola.stato])
	print("RISULTATO: %d no" % _no)
	get_tree().quit(1 if _no else 0)
