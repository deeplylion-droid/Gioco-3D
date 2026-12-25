extends Node
## Scatti veri della camera stagna: entrando, l'acqua che cala, l'oblò, asciutta, la porta che si apre. Uso: come scatti_lune.gd

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int, disegna := true) -> void:
	RenderingServer.render_loop_enabled = disegna
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _scatta(nome: String) -> void:
	await _frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("SCATTO ", nome)


## La stanza va avanti di [param s] secondi senza disegnare niente (llvmpipe è lento).
func _avanti(c: CameraStagna, s: float) -> void:
	for i in int(s * 60.0):
		c._physics_process(1.0 / 60.0)
		(c.get_node(^"Entrata") as PortaDiCamera)._physics_process(1.0 / 60.0)
	await _frames(3, false)


func _run() -> void:
	cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Preferenze.imposta(&"aiuti", 0)
	get_tree().change_scene_to_file("res://tests/scene/prova_vuota.tscn")
	await _frames(5)
	var piano := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	piano.add_child(forma)
	get_tree().current_scene.add_child(piano)
	var g := GameState.player
	if not is_instance_valid(g):
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		get_tree().current_scene.add_child(g)
		GameState.player = g
	var c := (load("res://scenes/passaggi/camera_stagna.tscn") as PackedScene).instantiate() as CameraStagna
	c.oblo = true
	c.rosa = true
	c.position = Vector3(0, 40, 0)
	get_tree().current_scene.add_child(c)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.4, 0.5, 0.55)
	we.environment.ambient_light_energy = 0.05
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	get_tree().current_scene.add_child(we)
	Grafica.aggiorna_environment()
	c.set_physics_process(false)
	g.teleport(c.to_global(Vector3(0, 0.03, 1.45)), 0.0)
	g.look_at_point(c.to_global(Vector3(0, 0.5, -1.6)))
	await _frames(20, false)
	g.teleport(c.to_global(Vector3(0, 0.03, 1.45)), 0.0)
	g.look_at_point(c.to_global(Vector3(0, 0.5, -1.6)))
	await _scatta("1_entrando")
	c.set_physics_process(true)
	g.teleport(c.to_global(Vector3(-0.35, CameraStagna.FONDO + 0.03, -0.3)), PI)
	await _avanti(c, 1.0)
	await _avanti(c, 1.8)
	g.look_at_point(c.to_global(Vector3(0.15, 0.25, 1.6)))
	await _scatta("2_cala")
	await _avanti(c, 4.6)
	g.look_at_point(c.to_global(Vector3(0.7, 1.2, 1.6)))
	await _scatta("3_oblo")
	await _avanti(c, 7.0)
	g.teleport(c.to_global(Vector3(0.2, CameraStagna.FONDO + 0.03, 0.75)), 0.0)
	g.look_at_point(c.to_global(Vector3(0, 0.75, -1.6)))
	await _scatta("4_asciutta")
	c.get_node(^"Uscita").call(&"apri")
	await _avanti(c, 0.0)
	for i in 130:
		c.get_node(^"Uscita").call(&"_physics_process", 1.0 / 60.0)
	await _scatta("5_aperta")
	print("SCATTI FINITI")
	get_tree().quit()
