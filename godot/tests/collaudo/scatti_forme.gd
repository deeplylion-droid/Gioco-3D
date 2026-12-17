extends Node
## Scatti dagli occhi del giocatore delle forme sui colori (build 0.6.0, «Le finiture», FormeColori), con l'opzione
## accesa e spenta dagli stessi punti: una pozza della stanza delle pozze vista dalla passerella e il cartello delle
## pozze nel corridoio del personale. La Risalita da sola (come scatti_storia_fiume, modo df_vano) sotto l'ambiente
## della sala, con le stanze pronte; ogni scatto dopo 12 fotogrammi disegnati.
## Uso (renderer vero, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_forme.gd <cartella>

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO %s" % nome)
	RenderingServer.render_loop_enabled = false


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var radice := Node3D.new()
	radice.name = "Radice"
	add_child(radice)
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	RenderingServer.render_loop_enabled = false
	var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(ris)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	GameState.player = p
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	# (le stanze sempre, come nelle scene di prova: col giocatore lontano la Risalita le toglierebbe)
	ris.set(&"a_richiesta", false)
	await _fisica(10)
	ris.call(&"carica_subito")
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().physics_frame
	await _fisica(60)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var stanza := ris.get(&"pozze") as Node3D
	var cartello := ris.find_child("CartelloPozzeColorate", true, false) as Node3D
	print("  (stanza %s, cartello %s, forme %d)" % [stanza != null, cartello != null, get_tree().get_nodes_in_group(FormeColori.GRUPPO).size()])
	for acceso in [true, false]:
		Grafica.imposta(FormeColori.OPZIONE, acceso)
		var nome := "accese" if acceso else "spente"
		# una pozza dalla passerella sud: la pozza di fuori in mezzo (colonna 2, riga 4) e quella accanto
		if stanza:
			p.teleport(stanza.to_global(Vector3(0.7, 0.0, 3.8)), 0.0, 0.0)
			await _fisica(4)
			p.look_at_point(stanza.to_global(Vector3(-0.1, -0.35, 2.55)))
			await _fisica(2)
			await _scatta("pozza_forme_%s" % nome)
		# il cartello delle pozze, da 1,2 m davanti
		if cartello:
			var davanti := cartello.global_transform * Vector3(0.0, 0.0, 1.2)
			p.teleport(Vector3(davanti.x, cartello.global_position.y - 1.5, davanti.z), 0.0, 0.0)
			await _fisica(4)
			p.look_at_point(cartello.global_position + Vector3.DOWN * 0.05)
			await _fisica(2)
			await _scatta("cartello_forme_%s" % nome)
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("SCATTI FINITI")
	get_tree().quit()
