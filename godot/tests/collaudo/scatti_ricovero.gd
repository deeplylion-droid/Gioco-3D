extends Node
## Scatti di «Ti ricovera» dagli occhi del giocatore, dalla scena vera (RicoveroInfermeria), nell'infermeria con lo schermo
## acceso e il blackout. Uso (render.lock): ... res://tests/collaudo/scatti_ricovero.gd <cartella> [volta] [tempi,separati]
## Con volta 0: il fonendoscopio sull'agnello, sul coniglio e sul muro.

const Lei := preload("res://scripts/game/stato_lei.gd")
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	g.camera.cull_mask = 0xFFFFF
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(nome)
	print("SCATTO ", nome.get_file())
	g.camera.cull_mask = 0


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cart := a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var volta := int(a[2]) if a.size() > 2 else 1
	var tempi: Array = (a[3] if a.size() > 3 else ("0.9,1.9,2.4,3.2,3.6,4.1,5.3" if volta == 1 else "0.8,2.0")).split(",")
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	GameState.morti_totali = maxi(volta, 1)
	Lei.azzera()
	Lei.ricoveri = maxi(volta - 1, 0)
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
	g.teleport(Vector3(-2.0, 0.05, -2.2), 0.0, 0.0)
	(inf.get(&"interruttore") as WaterButton).powered = true
	for h in get_tree().root.find_children("HUD", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	for i in 90:
		await get_tree().process_frame
	if volta == 0:
		var o := inf.get(&"orecchio") as OrecchioInfermeria
		o.prendi()
		Input.action_press(&"interact")
		for d in [[&"agnello", Vector3(-1.04, 0.05, 0.12)], [&"coniglio", Vector3(-2.09, 0.05, -0.62)], [&"muro", Vector3(-1.25, 0.05, -2.5)]]:
			var p := o.punti[d[0]] as OrecchioInfermeria.Punto
			g.teleport(d[1], 0.0, 0.0)
			for i in 3:
				await get_tree().physics_frame
			g.look_at_point(p.global_position)
			for i in 3:
				await get_tree().physics_frame
			p.interact(g)
			for i in 40:
				await get_tree().process_frame
			await _scatta(cart.path_join("ascolta_%s.png" % d[0]))
			o.smetti()
			for i in 30:
				await get_tree().process_frame
		get_tree().quit()
		return
	var r := inf.get(&"ricovero") as RicoveroInfermeria
	var strato := CanvasLayer.new()
	add_child(strato)
	var palp := Palpebre.new()
	strato.add_child(palp)
	palp.chiudi()
	r.sveglia(palp)
	while not r.is_processing():
		await get_tree().process_frame
	for q in tempi:
		while r.in_corso and r.t < float(q):
			await get_tree().process_frame
		if not r.in_corso:
			break
		await _scatta(cart.path_join("ricovero%d_%.1f.png" % [volta, float(q)]))
	while not g.input_enabled or palp.visible:
		await get_tree().process_frame
	for i in 10:
		await get_tree().process_frame
	await _scatta(cart.path_join("ricovero%d_in_piedi.png" % volta))
	get_tree().quit()
