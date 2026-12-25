extends Node
## Scatti della morte «La visita» nelle pozze, dal gioco vero: la mano prende il giocatore e la scena va da sola, un
## fotogramma del gioco per volta (--fixed-fps 60).
## Uso (render.lock): ... --script res://tests/run.gd -- res://tests/collaudo/scatti_visita.gd <cartella> [tempi,separati] [breve] [tolti]
## "tolti": turchese già tolto (il buco nella vetrata). Stampa dove sta l'iride (frazioni dello schermo) a 4,2 s.

var g: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cart := a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var tempi: Array = (a[2] if a.size() > 2 else "0.3,0.9,1.9,2.6,3.2,4.2,5.2,6.1").split(",")
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	await get_tree().process_frame
	var e := poz.get_node(^"EnigmaPozze") as EnigmaPozze
	if "tolti" in a:
		for t: WaterTank in e.pozze_del_colore(WaterMix.TURCHESE):
			t.fill = 0.0
			t.set_mix({})
		e.tolti.append(WaterMix.TURCHESE)
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	var acqua := e.lei.acqua
	acqua.prima_volta_dimostrativa = false
	e.lei.prima_attesa = 1000.0
	acqua.avviso = 1.6
	acqua.spegnimento = 0.2
	acqua.silenzio = 0.2
	g.teleport(e.to_global(Vector3(0, 0.05, 3.42)), 0.0, 0.0)
	for h in get_tree().root.find_children("HUD", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	await get_tree().physics_frame
	g.look_at_point(e.to_global(Vector3(0, 0.1, 2.6)))
	if "breve" in a:
		GameState.morti_al_checkpoint = 5
		GameState.set(&"_morti_dove", "%s|%s" % [GameState.snapshot.get("scene", GameState.call(&"_scene_path")), GameState.snapshot.get("checkpoint", "")])
	print("SCATTO chiamata: ", acqua.chiama(e.lei.uscita_di(e.get_node(^"Pozza_2_4") as WaterTank)))
	get_viewport().get_camera_3d().cull_mask = 0
	for i in 900:
		await get_tree().process_frame
		if GameState.is_dying:
			break
	g.camera.cull_mask = 0xFFFFF
	var seq: Node = GameState.get(&"_death_sequence")
	var v := seq.get(&"_visita") as MorteVisita
	print("SCATTO visita: ", v != null)
	for q in tempi:
		var tt := float(q)
		g.camera.cull_mask = 0
		while v.t < tt - 0.07:
			await get_tree().process_frame
		g.camera.cull_mask = 0xFFFFF
		while v.t < tt:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cart.path_join("t%.2f.png" % tt))
		var cam := get_viewport().get_camera_3d()
		var oc := AcquaDiLei._lei.get_eye_position()
		print("SCATTO %.2f iride a %s" % [tt, (cam.unproject_position(oc) / get_viewport().get_visible_rect().size).snapped(Vector2.ONE * 0.01) if not cam.is_position_behind(oc) else "dietro"])
	seq.free()
	get_tree().quit()
