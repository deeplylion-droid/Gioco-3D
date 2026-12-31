extends Node
## Il giro intero delle quinte a piedi, nella sala vera, coi minuti: dalla porta degli artisti alla tribuna della vasca, e poi (a
## show finito) dalla botola alla galleria, al corridoio e al magazzino. Cammina e aspetta come un giocatore che sa la strada;
## lo spettacolo delle quattro in mezzo ha le sue prove (test_show_vasca.gd) e qui si salta.
## CI: {"nome": "Lo show a piedi, dalla porta degli artisti al magazzino", "limite_minuti": 20}
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_giro_show.gd

var _ok := 0
var _no := 0
var p: Player
var ris: RisalitaGioco
var _f0 := 0
var _prima := 0


func check(v: bool, cosa: String) -> void:
	_ok += int(v)
	_no += int(not v)
	print("  %s %s" % ["OK " if v else "NO ", cosa])


func tappa(nome: String) -> void:
	var f := Engine.get_physics_frames()
	print("  [%s] %s  (+%.0f s)" % [_minuti(f - _f0), nome, (f - _prima) / 60.0])
	_prima = f


func _minuti(f: int) -> String:
	return "%d:%02d" % [f / 3600, (f / 60) % 60]


func _ready() -> void:
	_run.call_deferred()


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func finche(f: Callable, s: float) -> bool:
	for i in int(s * 60):
		if f.call():
			return true
		await get_tree().physics_frame
	return f.call()


func cammina(punti: Array, s := 14.0) -> bool:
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


## Lungo la passerella fino a [param s1] metri.
func passerella(q: QuinteShow, s1: float) -> void:
	for i in 60 * 20:
		var s: float = TeatroOmbre.dove(q.to_local(p.global_position))[0]
		if s >= s1 - 0.15:
			break
		var d := q.to_global(TeatroOmbre.passerella(minf(s + 0.9, TeatroOmbre.LUNGA))) - p.global_position
		p.set_look(atan2(-d.x, -d.z), 0.0)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")


func _run() -> void:
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	await finche(func(): return GameState.player != null and is_instance_valid(GameState.player), 60.0)
	p = GameState.player
	ris = get_tree().current_scene.get_node(^"Risalita") as RisalitaGioco
	await finche(func(): return p.input_enabled, 20.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var morti := [0]
	GameState.player_died.connect(func(_c): morti[0] += 1)
	GameState.capture_snapshot("prova", 150, Transform3D(Basis(), ZonaQuinte.PORTA + Vector3(0, 0.05, -1.6)))
	p.teleport(ZonaQuinte.PORTA + Vector3(0, 0.05, -1.6), PI)
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"show_quinte") and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
	check(AttesaZone.e_pronta(&"show_quinte"), "la porta degli artisti è pronta")
	var q := ris.quinte.quinte
	_f0 = Engine.get_physics_frames()
	_prima = _f0
	await fisica(60)
	check(await cammina([Vector3(-18.6, 0, 40.5), Vector3(-19.2, 0, 42.1), Vector3(-32.4, 0, 42.1)]), "la porta e il corridoio")
	tappa("corridoio delle porte basse")
	check(await cammina([Vector3(-37.0, 0, 41.2)]), "nel camerino")
	q.camerini.specchio.accendi()
	p.look_at_point(Vector3(-36.6, 1.5, 39.0))
	await fisica(60 * 7)
	p.look_at_point(Vector3(-36.6, 1.5, 45.0))
	await fisica(50)
	p.look_at_point(Vector3(-36.6, 1.5, 39.0))
	check(await finche(func(): return q.camerini.specchio._giacca.fase == GemellaGiacca.Fase.ANDATA, 30.0), "il riflesso alza la mano e se ne va dai costumi")
	tappa("specchio")
	check(await cammina([Vector3(-34.0, 0, 42.6), Vector3(-34.0, 0, 44.75), Vector3(-34.0, 0, 46.3), Vector3(-40.3, 0, 46.4), Vector3(-40.8, 0, 47.0), Vector3(-42.6, 0, 47.0)]), "attraverso i costumi, nella tana")
	check(q.camerini.specchio._giacca.fase == GemellaGiacca.Fase.DI_SPALLE, "chi torna indietro lo trova di spalle")
	await fisica(60 * 8)
	tappa("costumi e tana")
	check(await cammina([Vector3(-44.6, 0, 46.55), Vector3(-46.9, 0, 46.5), Vector3(-46.9, -0.36, 44.8), Vector3(-46.0, -0.36, 41.6)]), "nella platea")
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	p.teleport(q.to_global(Vector3(0, TeatroOmbre.PLATEA + 0.03, 11.6)))
	check(await finche(func(): return q.stato_recita == 1, 10.0), "comincia lo spettacolo d'ombre")
	await fisica(90)
	check(LanciaRiposta.via(p), "davanti al telo la lancia non sta in mezzo")
	check(await finche(func(): return q.stato_recita == 2, 140.0), "e finisce")
	await fisica(60)
	check(p.water_pack.view_model.visible and not LanciaRiposta.via(p), "e poi torna in mano")
	tappa("spettacolo")
	p.teleport(Vector3(-46.0, -0.3, 41.6))
	var g := q.regola
	check(await cammina([Vector3(-45.8, -0.36, 39.0), Vector3(-45.8, 0, 31.2), Vector3(-48.3, 0, 30.75)]), "la corsia fino al segno A")
	for s: int in [0, 1]:
		check(await finche(func(): return g.stato == OmbraEsca.Stato.BUIO and g.segno == s, 60.0), "la luce si spegne sul segno %s" % ["A", "B"][s])
		await passerella(q, OmbraEsca.SEGNI[s + 1])
	check(Regista.visto(RubaOmbra.NOME), "lei ti ha rubato l'ombra")
	tappa("segni A e B, l'ombra rubata")
	check(await finche(func(): return g.stato == OmbraEsca.Stato.SFILATA, 30.0), "comincia la sfilata")
	while g.stato == OmbraEsca.Stato.SFILATA:
		await passerella(q, g.passo_faro + 0.3)
		await fisica(4)
	await passerella(q, TeatroOmbre.LUNGA)
	await cammina([q.to_global(Vector3(-4.6, 0, -1.1)), q.to_global(SiparioBagnato.POSTO)])
	check(g.stato == OmbraEsca.Stato.PALCO or q.sipario.fase > SiparioBagnato.Fase.ASPETTA, "sul palco, vivo")
	tappa("sfilata e tradimento")
	var sp := q.sipario
	check(await finche(func(): return sp.fase == SiparioBagnato.Fase.PRONTO, 40.0), "i cartoni scendono, la boa aspetta (%s)" % SiparioBagnato.Fase.keys()[sp.fase])
	p.look_at_point(sp.boa.global_position)
	for i in 60 * 12:
		if sp.fase >= SiparioBagnato.Fase.CEDE:
			break
		sp.bersaglio.receive_water(0.03, sp.boa.global_position, Vector3.FORWARD)
		await get_tree().physics_frame
	check(await finche(func(): return sp.fase == SiparioBagnato.Fase.FINITO, 12.0), "il sipario si apre")
	tappa("sipario bagnato")
	check(not await cammina([q.to_global(Vector3(0, 0, -4.0))], 3.0) and p.global_position.y > -0.2, "andando dritti non si cade nel canale (%s)" % q.to_local(p.global_position).snapped(Vector3.ONE * 0.01))
	check(await cammina([q.to_global(Vector3(-7.2, 0, -1.6)), q.to_global(Vector3(-7.2, 0, -6.4)), q.to_global(Vector3(-0.3, 0, -7.5)), q.to_global(Vector3(5.2, 0, -7.6))]), "dietro il telo, su per la scala")
	# (qui i secondi corrono più del vero: la vasca, che si carica in un thread, è rimasta indietro e la quinta deve tenere)
	check(await cammina([q.to_global(Vector3(5.5, 0, -7.6))]), "sul pianerottolo")
	await fisica(90)
	check(p.global_position.y > 2.4, "senza la vasca la quinta resta giù, e non si cade")
	t0 = Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"vasca_show") and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	await fisica(120)
	check(await cammina([Vector3(-48.0, 0, 20.2)]), "dallo sbocco alla tribuna, a piedi")
	check(absf(p.global_position.y - 2.6) < 0.15, "in piedi sulla tribuna (%.2f)" % p.global_position.y)
	tappa("scala e tribuna")
	check(morti[0] == 0, "mai preso")
	t0 = Time.get_ticks_msec()
	while ris.vasca_show.vasca == null and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	var v := ris.vasca_show.vasca
	check(v != null, "la vasca dello show c'è")
	if v:
		print("  (lo spettacolo delle quattro si salta: ha le sue prove)")
		v.regia.ferma()
		v.vai_alla_tappa(&"palco")
		v.regia.ferma()
		GameState.capture_snapshot("show_palco", 159, v.punto_tappa(&"palco"))
		v.chiudi_gioco()
		p.teleport(v.to_global(Vector3(3.0, 0.35, -19.4)), 0.0)
		await fisica(50)
		_prima = Engine.get_physics_frames()
		check(await cammina([v.to_global(Vector3(10.8, 0, -19.4)), v.to_global(Vector3(10.8, 0, 8.6)), Vector3(-37.0, 0, 4.8), Vector3(-35.95, 0, 5.0), Vector3(-35.95, 0, UscitaShow.SZ1 + 0.3), Vector3(-35.95, 0, 20.0)]), "botola, galleria, scala, corridoio")
		check(await cammina([Vector3(-35.95, 0, 29.8), Vector3(-21.8, 0, 29.8), Vector3(-21.7, 0, 30.96), Vector3(-15.0, 0, 30.96), Vector3(-15.0, 0, 28.0)]), "oltre la grata di C3, nel magazzino")
		tappa("galleria, corridoio, magazzino")
	print("RISULTATO: %d ok, %d no" % [_ok, _no])
	get_tree().quit(1 if _no else 0)
