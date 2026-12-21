extends Node
## Scatti dagli occhi del giocatore del serbatoio sulla lancia (ReservoirGauge, build 0.6.0 «Le finiture», voce 16 A:
## l'acqua rimasta si legge sulla lancia, niente barra): col serbatoio pieno, a metà, a un quarto e vuoto, fermo e
## mentre spruzza, con l'acqua chiara e con quella rosa; in una zona chiara e in una buia del fiume lento (il tratto
## davanti alla paratia 1 e quello dopo, col blackout della sala, come scatti_storia_fiume.gd) e nel tunnel
## dell'inseguimento (SalaSottomarino, sulla banchina). Non schiariti. Per ogni scatto anche il ritaglio 2x della lancia.
## Uso (sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_serbatoio.gd <cartella> fiume|tunnel [ravvicinati]

const PLAYER := "res://scenes/player/player.tscn"
const LIVELLI := [["pieno", 1.0], ["meta", 0.5], ["quarto", 0.25], ["vuoto", 0.0]]
const COLORI := [["chiara", {}], ["rosa", {"rosa": 1.0}]]

var cartella := ""
## Quarto argomento «ravvicinati»: acqua chiara, a un quarto e a vuoto da fermo nel fiume chiaro e in quello buio,
## 1,5 s dopo il cambio di livello; nel chiaro anche il vuoto con la fascia nascosta.
var solo_ravvicinati := false
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("fov", 75.0)
	var dove := a[2] if a.size() > 2 else "fiume"
	solo_ravvicinati = a.size() > 3 and a[3] == "ravvicinati"
	if dove == "tunnel":
		await _tunnel()
	else:
		await _fiume()
	print("SCATTI FINITI")
	get_tree().quit()


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	# (il ritaglio della lancia, in basso a destra, ingrandito 2 volte)
	var r := img.get_region(Rect2i(Vector2i(int(img.get_width() * 0.55), int(img.get_height() * 0.5)),
			Vector2i(int(img.get_width() * 0.45), int(img.get_height() * 0.5))))
	r.resize(r.get_width() * 2, r.get_height() * 2, Image.INTERPOLATE_NEAREST)
	r.save_jpg(cartella.path_join(nome + "_lancia.jpg"), 0.92)
	print("SCATTO %s" % nome)


## In un posto: per ogni colore e livello, fermo; a metà e a un quarto anche mentre spruzza.
func _giro(posto: String, guarda: Vector3) -> void:
	var pack := p.water_pack
	if solo_ravvicinati:
		pack.set_water_mix({})
		for l in [["quarto", 0.25], ["vuoto", 0.0]]:
			pack.set_tank_amount(0.0)
			pack.set_tank_amount(pack.tank_capacity * float(l[1]))
			p.look_at_point(guarda)
			# (1,5 s fermi: il livello segue il serbatoio con exp(-8 t) e l'ondeggio della lancia si spegne)
			for i in 90:
				await get_tree().physics_frame
			await _scatta("%s_chiara_%s_fermo" % [posto, l[0]])
		if posto != "chiaro":
			return
		for g in p.find_children("*", "ReservoirGauge", true, false):
			var tm: Material = g.get(&"_tacca_mat")
			for mi in g.get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).material_override == tm:
					mi.visible = false
		await _scatta("%s_chiara_vuoto_senza_fascia" % posto)
		for g in p.find_children("*", "ReservoirGauge", true, false):
			for mi in g.get_children():
				if mi is MeshInstance3D:
					mi.visible = true
		# (e con la fascia ma senza i riflessi in spazio schermo, per la sporgenza accanto alla fascia)
		var spenti: Array[Environment] = []
		for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			var e := (we as WorldEnvironment).environment
			if e and e.ssr_enabled:
				e.ssr_enabled = false
				spenti.append(e)
				print("SSR spento in ", we.get_path())
		for i in 30:
			await get_tree().physics_frame
		await _scatta("%s_chiara_vuoto_senza_ssr" % posto)
		for e in spenti:
			e.ssr_enabled = true
		return
	for c in COLORI:
		for l in LIVELLI:
			pack.set_tank_amount(0.0)
			pack.set_tank_amount(pack.tank_capacity * float(l[1]))
			pack.set_water_mix(c[1])
			p.look_at_point(guarda)
			await _scatta("%s_%s_%s_fermo" % [posto, c[0], l[0]])
			if float(l[1]) in [0.5, 0.25]:
				p.look_at_point(guarda)
				Input.action_press(&"spray")
				for i in 20:
					await get_tree().physics_frame
				# (il getto ha consumato un po': si rimette il livello, il getto continua)
				pack.set_tank_amount(pack.tank_capacity * float(l[1]))
				pack.set_water_mix(c[1])
				await _scatta("%s_%s_%s_spruzza" % [posto, c[0], l[0]])
				Input.action_release(&"spray")
				for i in 20:
					await get_tree().physics_frame


func _fiume() -> void:
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			p = GameState.player
			break
	for i in 10:
		await get_tree().physics_frame
	var level := get_tree().current_scene
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	level.add_child(we)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var fiume := level.get_node(^"Fiume/FiumeLento") as FiumeLento
	var squalo := fiume.squalo as SqualoFiume
	if squalo:
		squalo.abilitato = false
		squalo.process_mode = Node.PROCESS_MODE_DISABLED
		squalo.visible = false
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.camera.make_current()
	p.teleport((level.get_node(^"Fiume/Marker/Imbarco") as Node3D).global_position, 0.0, 0.0)
	await get_tree().physics_frame
	fiume.sali(p)
	RenderingServer.render_loop_enabled = false
	# il tratto più illuminato: gli ultimi metri prima della paratia 1
	for i in 60 * 120:
		await get_tree().physics_frame
		if fiume.tratto != fiume.imbarco and fiume.tratto.paratia != null and fiume.s > fiume.tratto.lunghezza() - 12.0:
			break
	fiume.set_physics_process(false)
	await _giro("chiaro", fiume.avanti(6.0) + Vector3.UP * 0.6)
	fiume.set_physics_process(true)
	var prima := fiume.tratto
	RenderingServer.render_loop_enabled = false
	for i in 60 * 120:
		await get_tree().physics_frame
		if fiume.tratto != prima and fiume.s > fiume.tratto.lunghezza() * 0.5:
			break
	fiume.set_physics_process(false)
	await _giro("buio", fiume.avanti(6.0) + Vector3.UP * 0.6)


func _tunnel() -> void:
	var env := WorldEnvironment.new()
	env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	add_child(env)
	p = (load(PLAYER) as PackedScene).instantiate()
	add_child(p)
	GameState.player = p
	p.teleport(Vector3(0, 50, 0), 0.0, 1.2)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var sala := SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	add_child(sala)
	await sala.costruisci_a_pezzi()
	for i in 60:
		await get_tree().process_frame
	p.set_physics_process(false)
	sala.attiva_tunnel()
	var s := 100.0
	var q := sala.punto(s) - sala.destra(s) * (sala.canale + sala.banchina * 0.5)
	p.teleport(Vector3(q.x, sala.piano + 0.05, q.z), 0.0, 0.0)
	var avanti := sala.punto(s + 8.0) - sala.destra(s + 8.0) * (sala.canale + sala.banchina * 0.5)
	await _giro("tunnel", Vector3(avanti.x, sala.piano + 1.5, avanti.z))
