extends Node
## La scena dello squalo dagli occhi del giocatore, fotogramma per fotogramma, col motore vero: ogni fotogramma del video è un'immagine, e il
## video si monta dopo. Un tratto per volta (da, a), così sulle macchine di GitHub tanti tratti vanno insieme. Il posto, l'aria e il giocatore
## sono quelli di scatti_inizio.gd. I fotogrammi che non servono non si disegnano: la scena arriva al punto giusto in un attimo.
## Uso: ... --fixed-fps 60 --resolution 1280x720 --script res://tests/run.gd -- res://tests/video_risveglio.gd <cartella> [da=0] [a=17.4] [fps=30] [preset=alto] [scalda=8]
## I file: f_<numero del fotogramma, dall'inizio della scena>.jpg
## Il suono: lo stesso test con suono=1 e, prima di --script, --resolution 64x36 --write-movie <file>.avi: non disegna niente, il motore scrive
## la traccia dell'intera corsa, e qui si stampa a quale secondo comincia la scena. Poi: ffmpeg -ss <secondo> -i <file>.avi -vn suono.wav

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
	var fps := int(o.get("fps", "30"))
	var passo := roundi(60.0 / fps)
	var da := float(o.get("da", "0"))
	var a_ := float(o.get("a", "17.4"))
	var scalda := int(o.get("scalda", "8"))
	var suono: bool = o.get("suono", "0") == "1"
	var t := 0.0
	var k := 0
	var fatti := 0
	var inizio := Time.get_ticks_msec()
	var comincia := -1
	while t < a_ - 0.001:
		await get_tree().process_frame          # (fra un attimo tutto avanza di un sessantesimo, poi si disegna)
		if not bool(s.call(&"in_attesa")):
			k += 1
			if comincia < 0:
				comincia = Engine.get_process_frames()
		var f := k / passo
		var serve := not suono and k % passo == 0 and f >= roundi(da * fps) - scalda
		RenderingServer.render_loop_enabled = serve
		if serve:
			await RenderingServer.frame_post_draw
			if f >= roundi(da * fps):
				get_viewport().get_texture().get_image().save_jpg(cartella.path_join("f_%04d.jpg" % f), 0.9)
				fatti += 1
				if fatti % 10 == 0:
					printerr("fotogramma %d, scena %.3f s, %.1f s a fotogramma" % [f, float(s.get(&"_t")), (Time.get_ticks_msec() - inizio) / 1000.0 / fatti])
		t = k / 60.0
	print("VIDEO RISVEGLIO: %d fotogrammi in %s; la scena comincia a %.4f s dall'avvio" % [fatti, cartella, comincia / 60.0])
	get_tree().quit()
