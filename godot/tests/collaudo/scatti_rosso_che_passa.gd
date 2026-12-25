extends Node
## Il rosso che passa (risalita_fiume.md, 12): sei fotogrammi di un giro nel corridoio verso il fiume, dagli occhi del
## giocatore in fondo alla scala, con le luci e l'ambiente della sala (senza le stanze: solo la Risalita coi corridoi).
## Uso (sotto il render.lock): xvfb-run ... godot --path godot --rendering-driver vulkan --resolution 960x540 \
##   --script res://tests/run.gd -- res://tests/collaudo/scatti_rosso_che_passa.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cartella := a[1] if a.size() > 1 else "/tmp/rosso"
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.luci = GameState.Luci.BLACKOUT
	Grafica.applica_preset("alto")
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.ssil_enabled = false
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	var ris: Node3D = (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate()
	ris.set(&"a_richiesta", true)
	ris.set_process(false)
	radice.add_child(ris)
	ris.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	var m := ris.get_node(^"Marker")
	var fondo := (m.get_node(^"FondoScalaFiume") as Node3D).global_position
	var porta := (m.get_node(^"PortaFiume") as Node3D).global_position
	var giri := ris.find_children("*", "RossoChePassa", true, false)
	print("lampade che girano: ", giri.size())
	cam.look_at_from_position(fondo + Vector3(0, 1.6, 1.2), porta + Vector3(0, 1.2, 1.0))
	for k in 6:
		for g: RossoChePassa in giri:
			g.set_process(false)
			g.metti(fposmod(k / 6.0 + 0.04 + g.fase, 1.0))
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%d.jpg" % k), 0.9)
		print("scatto nero ", k, " ", Time.get_ticks_msec())
	get_tree().quit()
