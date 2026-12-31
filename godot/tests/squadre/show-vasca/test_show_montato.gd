extends Node
## Lo show montato nella sala vera (RisalitaGioco.show_attivo): dallo sbocco delle quinte alla tribuna, poi, a show finito,
## botola, galleria, scala, corridoio e il vano di C3 oltre la grata, fino al magazzino. La grata non fa passare; la vasca si
## carica dietro il teatro e si toglie nel corridoio; si riparte dal checkpoint d'uscita e da quello della tribuna.
##   godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show-vasca/test_show_montato.gd

var ok := 0
var no := 0
var p: Player
var ris: RisalitaGioco


func _ready() -> void:
	_run.call_deferred()


func prova(nome: String, si: bool) -> void:
	ok += int(si)
	no += int(not si)
	print(("  ok   " if si else "  NO   ") + nome)


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func finche(f: Callable, s: float) -> bool:
	for i in int(s * 60):
		if f.call():
			return true
		await get_tree().physics_frame
	return f.call()


func cammina(punti: Array, s := 15.0) -> bool:
	for q: Vector3 in punti:
		Input.action_press(&"move_forward")
		var arrivato := false
		for i in int(s * 60):
			var d := q - p.global_position
			if Vector2(d.x, d.z).length() < 0.3:
				arrivato = true
				break
			p.set_look(atan2(-d.x, -d.z), 0.0)
			await get_tree().physics_frame
		Input.action_release(&"move_forward")
		if not arrivato:
			print("       fermo in %s andando a %s" % [p.global_position, q])
			return false
	return true


func _giocatore() -> void:
	await finche(func(): return GameState.player != null and is_instance_valid(GameState.player), 60.0)
	p = GameState.player
	ris = get_tree().current_scene.get_node(^"Risalita") as RisalitaGioco


func _run() -> void:
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	await fisica(3)
	await _giocatore()
	await finche(func(): return p.input_enabled, 20.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	prova("c'è chi carica la vasca, e la vasca non c'è ancora", ris.vasca_show != null and ris.vasca_show.vasca == null)
	var z := ris.vasca_show

	print("== C3 chiusa")
	await finche(func(): return AttesaZone.e_pronta(&"raccordo"), 5.0)
	GameState.capture_snapshot("prova", 150, Transform3D(Basis(), Vector3(-17.2, 0.05, 38.45)))
	p.teleport(Vector3(-17.2, 0.05, 38.45), 0.0)
	prova("il raccordo arriva e C3 è preparata", await finche(func(): return z.uscita._raccordo_fatto, 60.0))
	var grata := z.uscita.get_node_or_null(^"GrataC3") as MeshInstance3D
	prova("la grata verde c'è (%d triangoli, %s)" % [int(grata.get_meta(&"triangoli")) if grata else 0, grata.get_aabb() if grata else ""], grata != null and int(grata.get_meta(&"triangoli")) > 500)
	await cammina([Vector3(-15.0, 0, 38.45)], 6.0)
	prova("la grata non fa passare", not await cammina([Vector3(-15.0, 0, 35.0)], 4.0) and p.global_position.z > 37.0)

	print("== dalle quinte alla tribuna")
	GameState.capture_snapshot("prova", 155, Transform3D(Basis(), Vector3(-48.0, 2.65, 22.5)))
	p.teleport(Vector3(-48.0, 2.65, 22.5), 0.0)
	p.input_enabled = true
	var lento := 0.0
	var t0 := Time.get_ticks_msec()
	while z.vasca == null and Time.get_ticks_msec() - t0 < 180000:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		lento = maxf(lento, (Time.get_ticks_usec() - a) / 1000.0)
		if p.global_position.y < 2.0:
			p.teleport(Vector3(-48.0, 2.65, 22.5), 0.0)
	prova("la vasca si costruisce a pezzi in %.1f s, il pezzo più lungo %.0f ms" % [(Time.get_ticks_msec() - t0) / 1000.0, lento], z.vasca != null)
	await finche(func(): return ris.quinte.quinte != null, 60.0)
	prova("ci sono anche le quinte", ris.quinte.quinte != null)
	var v := z.vasca
	prova("lo show aspetta il giocatore", v.regia.scena == "" and v._da_cominciare == &"tribuna")
	p.teleport(Vector3(-48.0, 2.65, 22.5), 0.0)
	await fisica(10)
	prova("dal teatro si entra a piedi nella tribuna", await cammina([Vector3(-48.0, 0, 20.2)], 8.0))
	prova("in piedi sulla tribuna (%.2f)" % p.global_position.y, absf(p.global_position.y - 2.6) < 0.1)
	prova("e la lampada blu della vasca è accesa", (v.find_child("LuceGuardia", true, false) as OmniLight3D).visible)
	prova("checkpoint della tribuna", GameState.snapshot.get("checkpoint", "") == "show_tribuna" and int(GameState.snapshot.get("order", 0)) == 156)

	print("== ripartire dalla tribuna")
	await _riparti()
	z = ris.vasca_show
	prova("la vasca c'è già alla ripartenza", z.vasca != null)
	prova("in piedi in cima alla tribuna (%s)" % p.global_position, p.global_position.distance_to(Vector3(-48, 2.6, 20.2)) < 0.4)

	print("== show finito: galleria, corridoio, C3")
	v = z.vasca
	v.regia.ferma()
	v.vai_alla_tappa(&"palco")
	v.regia.ferma()
	GameState.capture_snapshot("show_palco", 159, v.punto_tappa(&"palco"))
	v.chiudi_gioco()
	p.teleport(v.to_global(Vector3(3.0, 0.35, -19.4)), 0.0)
	await fisica(50)
	prova("prima di uscire il corridoio è aperto", not z.uscita.chiusa)
	prova("botola, scala e galleria", await cammina([v.to_global(Vector3(10.8, 0, -19.4)), v.to_global(Vector3(10.8, 0, 8.6))], 14.0))
	prova("la quota della galleria (%.2f)" % p.global_position.y, absf(p.global_position.y + 3.2) < 0.1)
	prova("il pianerottolo e la scala", await cammina([Vector3(-37.0, 0, 4.8), Vector3(-35.95, 0, 5.0), Vector3(-35.95, 0, UscitaShow.SZ1 + 0.3)], 10.0))
	prova("in cima si è a quota 0 (%.2f)" % p.global_position.y, absf(p.global_position.y) < 0.1)
	# (sopra il pianerottolo, fra l'architrave e il fianco ovest, restava una fessura: di là si vedeva la vasca)
	var aperti: Array[Vector3] = []
	for lato: float in [-1.0, 1.0]:
		for i in 40:
			for y: float in [-0.6, 0.2, 1.0, 1.8, 2.5]:
				var da := Vector3(-35.95, y, UscitaShow.SZ0 + 0.02 + i * 0.03)
				var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3(lato * 1.2, 0, 0), Layers.WORLD))
				if h.is_empty() or absf((h["position"] as Vector3).x - da.x) > 0.78:
					aperti.append(da)
	var guardia := v.find_child("LuceGuardia", true, false) as OmniLight3D
	prova("la lampada blu della vasca è spenta mentre si sale (passava il muro)", guardia != null and not guardia.visible)
	prova("i fianchi della scala sono chiusi %s" % (str(aperti.slice(0, 3)) if aperti else ""), aperti.is_empty())
	prova("il corridoio verso sud", await cammina([Vector3(-35.95, 0, 20.0)], 10.0))
	prova("checkpoint d'uscita, saracinesca giù, vasca tolta", GameState.snapshot.get("checkpoint", "") == "show_uscita" and z.uscita.chiusa and z.vasca == null)
	prova("fino al vano di C3", await cammina([Vector3(-35.95, 0, 29.8), Vector3(-21.8, 0, 29.8), Vector3(-21.7, 0, 30.96), Vector3(-16.6, 0, 30.96), Vector3(-15.0, 0, 30.96)], 14.0))
	prova("e nel magazzino", await cammina([Vector3(-15.0, 0, 28.0)], 6.0))
	prova("i salvataggi di dopo passano (serranda 160 > %d)" % int(GameState.snapshot.get("order", 0)), int(GameState.snapshot.get("order", 0)) < 160)

	print("== ripartire dall'uscita")
	await _riparti()
	z = ris.vasca_show
	prova("nel corridoio (%s), la saracinesca è giù, la vasca non torna" % p.global_position, z.uscita.chiusa and z.vasca == null and p.global_position.distance_to(Vector3(-35.95, 0, UscitaShow.Z_SARACINESCA + 2.4)) < 0.4)
	await fisica(120)
	prova("e non torna nemmeno dopo", z.vasca == null and not z._nasce)
	print("RISULTATO: %d ok, %d falliti" % [ok, no])
	get_tree().quit(1 if no else 0)


func _riparti() -> void:
	var prima := p
	GameState.respawn()
	await finche(func(): return GameState.player != null and is_instance_valid(GameState.player) and GameState.player != prima, 120.0)
	await _giocatore()
	await finche(func(): return p.input_enabled, 20.0)
	await fisica(30)
