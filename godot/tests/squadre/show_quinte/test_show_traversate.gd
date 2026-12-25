extends "res://tests/squadre/show_quinte/test_show_fossa.gd"
## Traversate del teatro d'ombre a semi diversi: ogni volta un giocatore un po' diverso (quanto ci mette a capire, passo o
## corsa, si ferma un attimo a metà). Chi arriva al segno entro il tempo dell'avviso non è mai preso, mai.
## Uso: come test_show_fossa; dopo il percorso, quante (30 di serie) e il seme da cui partire (0).

func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	var quante := int(OS.get_environment("QUANTE")) if OS.get_environment("QUANTE") != "" else 30
	var primo := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 0
	assert(a.size() > 0)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate()
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	# (l'ombra rubata ha la sua prova: test_show_paure.gd)
	zona.regola.ruba = false
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	# (la ripartenza vera ricaricherebbe la scena: qui il giocatore resta)
	GameState._ripartenza_in_corso = true
	GameState.player_died.connect(func(_c): morto += 1)
	zona.stato_recita = 2
	await fisica(5)
	var g := zona.regola
	var arrivati := 0
	var peggio := 0.0
	for k in quante:
		var caso := RandomNumberGenerator.new()
		caso.seed = primo + k
		await ricomincia(1, TeatroOmbre.passerella(OmbraEsca.SEGNI[1]))
		await fisica(20)
		g._t = OmbraEsca.ACCESO - 0.1          # (la luce ferma non serve rivederla ogni volta)
		await stato_fino(OmbraEsca.Stato.BUIO, 5.0)
		var f0 := Engine.get_physics_frames()
		await fisica(int(caso.randf_range(0.0, 2.6) * 60.0))
		var corri := caso.randf() < 0.3
		var meta := caso.randf_range(5.4, 7.4)
		await cammina(meta, corri)
		await fisica(int(caso.randf_range(0.0, 1.4) * 60.0))
		await cammina(OmbraEsca.SEGNI[2], corri)
		var t := (Engine.get_physics_frames() - f0) / 60.0
		peggio = maxf(peggio, t)
		# (la luce torna dopo almeno 3,2 s di buio: chi arriva prima aspetta sul segno)
		await fisica(maxi(50, int((OmbraEsca.BUIO_MINIMO + 0.4 - t) * 60.0)))
		if g.segno == 2 and not GameState.is_dying and g.faro.acceso:
			arrivati += 1
		else:
			print("  seme %d: segno %d, tempo %.1f, fase %s" % [primo + k, g.segno, t, AcquaDiLei.Fase.keys()[g.acqua.fase]])
		if GameState.is_dying or morto > 0:
			rinasci()
	check(arrivati == quante and morto == 0, "%d traversate su %d arrivano nella luce, la più lenta in %.1f s" % [arrivati, quante, peggio])
	print("RISULTATO: %d ok, %d no" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
