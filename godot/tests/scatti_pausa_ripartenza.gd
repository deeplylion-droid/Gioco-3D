extends Node
## Anteprima di pausa e ripartenza nel gioco vero: l'infermeria dopo il blackout, dagli occhi del giocatore. Prima il gioco,
## poi la pausa a 0,2 · 1 · 27 · 60 · 80 secondi, poi una morte vera (la caduta e la presa di lei) fino agli occhi aperti.
## Uso: come scatti_interfaccia.gd, con la cartella e la scena (di base infermeria_gioco_prova).

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int, disegna := true) -> void:
	RenderingServer.render_loop_enabled = disegna
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _scatta(nome: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("SCATTO ", nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Nave.ferma_a(0.7)
	get_tree().change_scene_to_file(a[2] if a.size() > 2 and a[2] != "" else "res://tests/scene/infermeria_gioco_prova.tscn")
	for i in 900:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _frames(90, false)
	await _frames(12)
	await _scatta("gioco")
	var p := Game.get_node(^"PauseOverlay") as Pausa
	Game.set_paused(true)
	p.set_process(false)
	await _frames(2)
	for t in [0.0, 1.0, 27.2, 60.0, 80.0]:
		p.fermo = 0.0
		p.gradino = 0
		p.set(&"_passaggio", -1.0)
		p.set(&"_lei", Vector2(1.12, 0.3))
		p.set(&"_rosa", 0.0)
		p.set(&"_occhio", 0.0)
		p.dopo(t)
		if t == 0.0:
			p.set(&"_livello", 0.5)
			p.call(&"_scrivi_shader")
		await _frames(2)
		await _scatta("pausa_%04.1f" % t)
	p.set_process(true)
	Game.set_paused(false)
	await _frames(4)
	# (Dissolvenza.palpebre non c'è più: le palpebre adesso sono quelle del regista, sempre)
	GameState.kill_player(&"medusa")
	var t := 0.0
	var d: Dissolvenza = null
	var visti := {}
	while t < 14.0:
		await _frames(1, false)
		t += 1.0 / 60.0
		if d == null:
			d = get_tree().root.get_node_or_null(^"Dissolvenza") as Dissolvenza
			continue
		if not is_instance_valid(d) or d.is_queued_for_deletion():
			break
		var l := float(d.get(&"_luce_t"))
		var ap := float(d.get(&"_apertura"))
		for x in [["riparte_1", l > 0.7], ["riparte_2", l > 1.35], ["riparte_3", ap > 0.10], ["riparte_4", ap > 0.27], ["riparte_5", ap > 0.75]]:
			if x[1] and not visti.has(x[0]):
				visti[x[0]] = true
				await _frames(1)
				await _scatta(x[0])
				break
	await _frames(20)
	await _scatta("riparte_6")
	print("SCATTI FINITI")
	get_tree().quit()
