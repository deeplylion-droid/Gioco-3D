extends Node
## (prova mia, non va nel repository) quanto costa un fotogramma nella scena dello squalo e subito dopo, in due versioni del gioco
const POSTO := Vector3(-9.7, 0.0, 40.9)
var p: Player
static var _spegni := Thread.new()

func _ready() -> void:
	_run.call_deferred()

func _medie(nome: String, quanti: int) -> void:
	var tempi: Array[float] = []
	var t := Time.get_ticks_usec()
	for i in quanti:
		await RenderingServer.frame_post_draw
		var o := Time.get_ticks_usec()
		tempi.append((o - t) / 1000.0)
		printerr("MISF %s %d: %.0f ms" % [nome, i, (o - t) / 1000.0])
		t = o
	tempi.sort()
	print("MIS %s: mediana %.0f ms, minimo %.0f, massimo %.0f (%d fotogrammi), disegni %d, primitive %d" % [nome, tempi[tempi.size() / 2], tempi[0], tempi[-1], quanti,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])

func _run() -> void:
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_window().size = Vector2i(640, 360)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "medio")
	RenderingServer.render_loop_enabled = false
	var radice := Node3D.new()
	radice.name = "InterniSoli"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(false, false)
	var n := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	n.position = POSTO
	n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	var posto := n.get_node(^"Gioco/Risveglio") as Node3D
	p.teleport(posto.global_position, posto.global_rotation.y)
	for i in 40:
		await get_tree().physics_frame
	Grafica.applica_tutto()
	Grafica.aggiorna_environment()
	n.call(&"fai_risveglio", p, true)
	var s := n.get_node(^"Gioco/RisveglioSqualo")
	_avanza(s, 5.3)
	get_tree().paused = false
	Engine.time_scale = 0.001        # (la scena resta ferma qui: lui davanti, la bocca aperta)
	RenderingServer.render_loop_enabled = true
	print("MIS al ruggito, t=%.2f" % float(s.get(&"_t")))
	await _medie("si prepara", 12)
	await _medie("squalo davanti", 25)
	var lui := s.get(&"squalo") as Node3D
	if lui:
		lui.visible = false
	await _medie("si prepara (senza)", 4)
	await _medie("senza squalo", 15)
	# dopo la scena: in piedi nel corridoio
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	_avanza(s, 60.0)
	RenderingServer.render_loop_enabled = true
	await _medie("si prepara (dopo)", 14)
	await _medie("in piedi nel corridoio", 25)
	_spegni.start(func() -> void:
		OS.delay_msec(15000)
		OS.kill(OS.get_process_id()))
	Game.esci()

func _avanza(s: Node, fino: float) -> void:
	while bool(s.call(&"in_attesa")) or bool(s.call(&"in_corso")) and float(s.get(&"_t")) < fino - 0.5 / 60.0:
		for n in [s] + s.find_children("*", "", true, false) + [s.get(&"luci")]:
			if is_instance_valid(n) and n.get_script() and n.is_processing() and n.has_method(&"_process"):
				n.call(&"_process", 1.0 / 60.0)
