extends Node
## La scena dello squalo dagli occhi del giocatore, fotogramma per fotogramma, col motore vero: ogni fotogramma del video è un'immagine, e il
## video si monta dopo. Un tratto per volta (da, a), così sulle macchine di GitHub tanti tratti vanno insieme. Il posto, l'aria e il giocatore
## sono quelli di scatti_inizio.gd. Ogni fotogramma del motore vale un fotogramma del video (il tempo del gioco va a passi di 1/fps); fino al
## tratto che serve la scena avanza a mano, senza fotogrammi.
## Uso: ... --fixed-fps 60 --resolution 1280x720 --script res://tests/run.gd -- res://tests/video_risveglio.gd <cartella> [da=0] [a=17.4] [fps=30] [preset=alto] [scalda=10]
## I file: f_<numero del fotogramma, dall'inizio della scena>.jpg
## Il suono: suono=si. Il motore scrive la traccia solo se parte con --write-movie, quindi qui se ne avvia un altro, che non disegna niente: <cartella>/corsa.avi
## (30 fotogrammi al secondo), e nel registro a quale fotogramma comincia la scena. Poi: ffmpeg -ss <fotogramma/30> -i corsa.avi -vn suono.wav

const POSTO := Vector3(-9.7, 0.0, 40.9)

var o := {}
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "user://video_risveglio")
	DirAccess.make_dir_recursive_absolute(cartella)
	if o.get("suono", "no") == "si":
		var detto := []
		var esce := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "vulkan", "--resolution", "64x36", "--fixed-fps", "30",
			"--write-movie", cartella.path_join("corsa.avi"), "--script", "res://tests/run.gd", "--", "res://tests/video_risveglio.gd", cartella, "suono=figlio", "preset=basso"], detto, true)
		print("".join(detto).right(3000))
		get_tree().quit(esce)
		return
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(o.get("preset", "alto"))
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
	# (la mano e il corpo del giocatore non si vedono)
	var corpo := p.get_node_or_null(^"Head/Camera3D/Corpo") as Node3D
	if corpo:
		corpo.process_mode = Node.PROCESS_MODE_DISABLED
		corpo.visible = false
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
	if o.get("suono", "no") == "figlio":
		await _solo_suono(s)
		return
	var fps := int(o.get("fps", "30"))
	var primo := roundi(float(o.get("da", "0")) * fps)
	var ultimo := roundi(float(o.get("a", "17.4")) * fps)
	var inizio := Time.get_ticks_msec()
	_avanza(s, maxi(primo - int(o.get("scalda", "10")), 1) / float(fps))
	Engine.time_scale = 60.0 / fps
	RenderingServer.render_loop_enabled = true
	printerr("al tratto in %.0f s" % ((Time.get_ticks_msec() - inizio) / 1000.0))
	inizio = Time.get_ticks_msec()
	var fatti := 0
	var disegnati := 0
	while bool(s.call(&"in_corso")):
		await RenderingServer.frame_post_draw
		disegnati += 1
		var f := roundi(float(s.get(&"_t")) * fps)
		if f >= ultimo:
			break
		if f >= primo:
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("f_%04d.jpg" % f), 0.9)
			fatti += 1
			if fatti % 10 == 0:
				printerr("fotogramma %d, %.1f s a fotogramma" % [f, (Time.get_ticks_msec() - inizio) / 1000.0 / disegnati])
	print("VIDEO RISVEGLIO: %d fotogrammi in %s, %.1f s a fotogramma" % [fatti, cartella, (Time.get_ticks_msec() - inizio) / 1000.0 / maxi(disegnati, 1)])
	get_tree().quit()


## La scena e quello che c'è sotto (l'atmosfera, la bava, le luci) vanno avanti a passi di un sessantesimo fino al secondo dato, senza fotogrammi: sul renderer
## software ognuno costa un secondo e mezzo anche se non si disegna.
func _avanza(s: Node, fino: float) -> void:
	while bool(s.call(&"in_attesa")) or bool(s.call(&"in_corso")) and float(s.get(&"_t")) < fino - 0.5 / 60.0:
		for n in [s] + s.find_children("*", "", true, false) + [s.get(&"luci")]:
			if is_instance_valid(n) and n.get_script() and n.is_processing() and n.has_method(&"_process"):
				n.call(&"_process", 1.0 / 60.0)


func _solo_suono(s: Node) -> void:
	_avanza(s, 0.0)
	var comincia := Engine.get_process_frames()
	while bool(s.call(&"in_corso")):
		await get_tree().process_frame
	print("SUONO: la scena va dal fotogramma %d al %d" % [comincia, Engine.get_process_frames()])
	get_tree().quit()
