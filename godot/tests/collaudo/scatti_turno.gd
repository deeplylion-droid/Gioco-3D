extends Node
## Scatti di «Il tuo turno» (TurnoInfermeria) dagli occhi del giocatore: il quadretto che chiama, la sedia vuota col
## biglietto, da seduto, la bambola sulle ginocchia. Uso (render.lock): ... res://tests/collaudo/scatti_turno.gd <cartella>

var g: Player
var cart := ""


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	g.camera.cull_mask = 0xFFFFF
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	print("SCATTO ", nome)
	g.camera.cull_mask = 0


func _secondi(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _run() -> void:
	cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var inf := (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	add_child(inf)
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	g.camera.cull_mask = 0
	for h in get_tree().root.find_children("HUD", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	var tu := inf.get(&"turno") as TurnoInfermeria
	var sala := inf.get(&"sala_attesa") as SalaAttesa
	(inf.get(&"interruttore") as WaterButton).powered = true
	g.teleport(Vector3(1.25, 0.05, 1.7), 0.0, 0.0)
	await _secondi(3.2)
	g.look_at_point(Vector3(-0.2, 1.5, -3.2))
	await _scatta("1_chiama_loro")
	inf.call(&"_su_keycard", null)
	await sala.colpo()
	while tu.quale != TurnoInfermeria.TU:
		await get_tree().process_frame
	g.look_at_point(Vector3(-0.75, 1.35, -1.6))
	await _secondi(0.6)
	await _scatta("2_tocca_a_te")
	g.teleport(Vector3(-0.95, 0.05, -0.55), 0.0, 0.0)
	await _secondi(0.2)
	g.look_at_point(Vector3(-1.04, 0.35, 0.9))
	await _scatta("3_biglietto")
	tu.siediti(g)
	await _secondi(TurnoInfermeria.SIEDI + 0.6)
	await _scatta("4_seduto")
	while not tu.visitato or float(inf.get(&"corrente")) < 0.99:
		await get_tree().process_frame
	await _secondi(0.2)
	await _scatta("5_la_visita")
	g.look_at_point(tu._bambola.global_position + Vector3.UP * 0.34)
	await _secondi(0.1)
	await _scatta("6_la_guardi")
	get_tree().quit()
