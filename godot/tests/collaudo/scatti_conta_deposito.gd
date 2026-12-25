extends "res://tests/tecnici/scatti_deposito.gd"
## La conta nel deposito vero, dagli occhi del giocatore. Uso: scatti_conta_deposito.gd <cartella> [secondi separati da /]



func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	await prepara_leggera(false)
	var s := DepositoPremi.new()
	get_tree().current_scene.add_child(s)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var t := TesseraRubata.new()
	t.stato = TesseraRubata.Stato.RIPRESA
	# (quando, piedi, dove guarda)
	var momenti := [[8.0, Vector3(-36.1, F, 21.6), Vector3(-32.9, F + 0.8, 25.3)], [13.0, Vector3(-34.6, F, 21.6), Vector3(-32.9, F + 0.8, 25.3)],
			[19.5, Vector3(-35.7, F, 21.5), Vector3(-32.9, F + 0.8, 25.3)]]
	p.teleport(momenti[0][1])
	var c := ContaDeposito.monta(s, t)
	var fatti := 0.0
	RenderingServer.render_loop_enabled = false
	for m: Array in momenti:
		while fatti < m[0] - 0.4:
			await get_tree().physics_frame
			fatti += 1.0 / 60.0
		p.teleport(m[1])
		var g: Vector3 = (m[2] as Vector3) - ((m[1] as Vector3) + Vector3.UP * p.stand_eye_height)
		p.set_look(atan2(-g.x, -g.z), atan2(g.y, Vector2(g.x, g.z).length()))
		while fatti < m[0]:
			await get_tree().physics_frame
			fatti += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join("conta_%04.1f.jpg" % m[0]), 0.92)
		print("salvato ", m[0], " fase ", c.conta.fase, " volte ", c.conta.volte)
	t.free()
	get_tree().quit()
