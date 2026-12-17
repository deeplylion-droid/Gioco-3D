extends Node
## Scatto per il coordinatore (build 3 «Le finiture», voce 16): il disegnino di «prendere» col suo tasto e il mirino
## allargato, nel gioco vero, non schiarito. Negli interni davanti allo zaino-pompa: con la luce del risveglio (chiaro) e
## al blackout (buio).
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/schermo/scatto_prendere.gd <cartella>

const LEVEL := "res://scenes/interni/interni.tscn"


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var cartella := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "/tmp"
	get_tree().change_scene_to_file(LEVEL)
	await _frames(10)
	var p := GameState.player
	for i in 600:
		if p.input_enabled:
			break
		await get_tree().process_frame
	var zaino: Node3D = null
	for n in get_tree().current_scene.find_children("*", "Interactable", true, false):
		if String(n.get(&"prompt")) == "Prendi lo zaino-pompa":
			zaino = n
	if zaino == null:
		print("SCATTO: niente zaino")
		get_tree().quit(1)
		return
	# lo zaino sta sulla panca dello spogliatoio: il giocatore in piedi davanti, a 1,2 m, sul pavimento (y 0)
	var dove := zaino.global_position + Vector3(0, 0.35, 0)
	var piedi := Vector3(dove.x - 1.2, 0.0, dove.z)
	if OS.has_environment("SCATTO_DA"):
		var v := OS.get_environment("SCATTO_DA").split(",")
		piedi = Vector3(float(v[0]), float(v[1]), float(v[2]))
	p.teleport(piedi, 0.0, 0.0)
	p.look_at_point(dove)
	await _frames(60)
	print("SCATTO: giocatore a %s, muore %s, zaino a %s" % [p.global_position, GameState.is_dying, dove])
	var hud := p.get_node(^"HUD")
	print("SCATTO: disegno %s, tasto %s" % [hud.get(&"disegno_mostrato"), hud.call(&"tasto_mostrato")])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cartella + "/prendere_chiaro.png")
	# la parete chiara: lo stesso disegno (il bersaglio resta lo zaino) guardando nelle quattro direzioni
	for i in 4:
		var dir: Vector3 = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][i]
		p.look_at_point(p.global_position + Vector3(0, 1.6, 0) + dir * 3.0)
		await _frames(30)
		hud.call(&"_on_target_changed", zaino)
		await _frames(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cartella + "/parete_%d.png" % i)
	p.look_at_point(dove)
	await _frames(30)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _frames(90)
	print("SCATTO: al buio disegno %s" % hud.get(&"disegno_mostrato"))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cartella + "/prendere_buio.png")
	print("SCATTO: fatti")
	get_tree().quit()

