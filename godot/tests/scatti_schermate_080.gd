extends Node
## Scatti veri delle schermate della 0.8.0: la discesa del caricamento, la foto nera sul mazzo e nell'album, i tasti
## PlayStation nei comandi. Uso: ... -- res://tests/scatti_schermate_080.gd <cartella> [discesa|nera]

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("SCATTO ", nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	var cosa := a[2] if a.size() > 2 else ""
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.post_processing_visibile(false)
	Preferenze.imposta(&"aiuti", 0)
	if cosa in ["", "discesa"]:
		var strato := CanvasLayer.new()
		strato.layer = 90
		add_child(strato)
		var v := VideoStreamPlayer.new()
		v.stream = load("res://assets/ui/caricamento/jilly_caricamento.ogv")
		v.expand = true
		v.size = Vector2(1280, 720)
		strato.add_child(v)
		v.play()
		var d := Discesa.nuova(v)
		strato.add_child(d)
		d.set_process(false)
		for f: float in [0.0, 0.12, 0.27, 0.41, 0.52, 0.66, 0.80, 0.88, 0.94, 1.0]:
			d.fondo = f
			d._t = 3.0 + f * 9.0
			d._scrivi()
			await get_tree().process_frame
			await _scatta("discesa_%03d" % int(f * 100))
		strato.free()
	if cosa in ["", "nera"]:
		FotoNera._metti(0.45)
		for p in [&"p01", &"p03", &"p05", &"p06", &"p12"]:
			GameState.collect(&"polaroid", p)
		var vis: CanvasLayer = PolaroidPhoto.VIEWER.new()
		vis.set(&"texture", PolaroidPhoto.texture_di(3))
		add_child(vis)
		vis.set_process(false)
		for t: float in [0.8, 1.48, 1.9]:
			vis.set(&"_t", t)
			vis.call(&"_scrivi")
			await _scatta("mazzo_%d" % int(t * 100))
		vis.free()
		var album := (load("res://scenes/ui/album_polaroid.tscn") as PackedScene).instantiate()
		add_child(album)
		await get_tree().process_frame
		await get_tree().process_frame
		(album.find_child("LaFotoNera", true, false) as Button).grab_focus()
		await _scatta("album")
		(album.find_child("LaFotoNera", true, false) as Button).pressed.emit()
		await get_tree().process_frame
		var g: Node = album.get_node(^"Album").get(&"_visore")
		g.call(&"posa", Vector2(0.2, -0.1), false)
		await _scatta("nera_davanti")
		g.call(&"posa", Vector2(-0.3, 0.1), true)
		await _scatta("nera_dietro")
		g.free()
		album.free()
		Tasti._cambia_marca(Tasti.Marca.PLAYSTATION)
		Tasti._joypad = true
		add_child((load("res://scenes/ui/comandi.tscn") as PackedScene).instantiate())
		await get_tree().process_frame
		await _scatta("comandi_playstation")
	print("SCATTI FINITI")
	get_tree().quit()
