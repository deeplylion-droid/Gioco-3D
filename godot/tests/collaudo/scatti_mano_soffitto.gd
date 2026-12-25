extends Node
## Scatti della mano di lei sul soffitto delle pozze (ManoSoffitto): mentre nuota (dal basso, tutto il soffitto), e quando ti
## cerca, guardando in su. Uso (render.lock): ... res://tests/collaudo/scatti_mano_soffitto.gd <cartella> [preset]

var g: Player
var e: EnigmaPozze
var cart := ""


func _ready() -> void:
	_run.call_deferred()


func _secondi(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _scatta(nome: String, da: Vector3, a: Vector3) -> void:
	g.teleport(e.to_global(da) + Vector3(0, 0.05, 0), 0.0, 0.0)
	await get_tree().physics_frame
	g.look_at_point(e.to_global(a))
	await _secondi(0.05)
	g.camera.cull_mask = 0xFFFFF
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	g.camera.cull_mask = 0
	print("SCATTO ", nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	if a.size() > 2:
		Grafica.applica_preset(a[2])
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	preload("res://scripts/game/stato_storia.gd").agnellino_pozze = true
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	await get_tree().process_frame
	e = poz.get_node(^"EnigmaPozze") as EnigmaPozze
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
	e.lei.prima_attesa = 100000.0
	var acqua := e.lei.acqua
	acqua.prima_volta_dimostrativa = false
	for t: WaterTank in e.pozze_del_colore(WaterMix.VIOLA):
		t.drain_time = 0.2
		t.fill = e.pieno - 0.03
	g.teleport(e.to_global(Vector3(0, 0.05, 3.5)), 0.0, 0.0)
	await _secondi(4.0)
	await _scatta("1_nuota", Vector3(0, 0, 3.5), Vector3(0, 3.1, -0.6))
	await _secondi(1.2)
	await _scatta("2_nuota", Vector3(0, 0, 3.5), Vector3(0, 3.1, -0.6))
	acqua.pausa_dopo = 0.1
	g.teleport(e.to_global(Vector3(0, 0.05, 3.6)), 0.0, 0.0)
	acqua.chiama(e.lei.uscita_di(e.get_node(^"Pozza_2_4") as WaterTank))
	for i in 900:
		if acqua.fase == AcquaDiLei.Fase.SU:
			break
		await get_tree().physics_frame
	await _secondi(0.9)
	await _scatta("3_ti_cerca", Vector3(0, 0, 3.6), Vector3(0.25, 3.5, 0.9))
	print("SCATTO mano polso %s punta %s verso %.2f forza %.2f" % [e.get_node(^"../Vetrata").mano.polso, e.get_node(^"../Vetrata").mano.punta, e.get_node(^"../Vetrata").mano.verso, e.get_node(^"../Vetrata").mano.forza])
	get_tree().quit()
