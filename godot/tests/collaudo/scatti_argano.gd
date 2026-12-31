extends "res://tests/tecnici/scatti_deposito.gd"
## L'argano del deposito nella stanza vera, dagli occhi del giocatore: guardato, girato, bloccato. Uso: scatti_argano.gd <cartella>


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	await prepara_leggera(false)
	var s := DepositoPremi.new()
	get_tree().current_scene.add_child(s)
	var m := Montacarichi.new()
	get_tree().current_scene.add_child(m)
	var g := ArganoMontacarichi.new()
	g.montacarichi = m
	get_tree().current_scene.add_child(g)
	g.position = Vector3(-33.35, DepositoPremi.PIANO + 1.15, DepositoPremi.Z0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	RenderingServer.render_loop_enabled = false
	p.add_item(&"zaino_pompa", 1, "")
	p.water_pack.set_equipped(true, false)
	p.teleport(Vector3(-33.25, DepositoPremi.PIANO, 21.45))
	p.look_at_point(preload("res://tests/strada_passi.gd").centro_di(g))
	for i in 100:
		await get_tree().physics_frame
	p.look_at_point(preload("res://tests/strada_passi.gd").centro_di(g))
	for i in 48:
		await get_tree().physics_frame
	await _scatto(a[1], "guardato")
	Input.action_press(&"interact")
	for i in 60 * 5:
		await get_tree().physics_frame
	await _scatto(a[1], "girato")
	print("manca ", m.manca(), " gira ", g.gira())
	g.bloccato = true
	for i in 30:
		await get_tree().physics_frame
	await _scatto(a[1], "bloccato")
	Input.action_release(&"interact")
	get_tree().quit()


func _scatto(cartella: String, nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("salvato ", nome)
