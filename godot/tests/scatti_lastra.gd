extends Node
## Un foglio della lastra del teatro d'ombre (solo i cartoni, 2D: veloce). Uso: come scatti_show_quinte; <cartella> <secondi
## separati da virgole>.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var tempi: PackedStringArray = a[2].split(",")
	var sv := SubViewport.new()
	sv.size = Vector2i(1680, 620)
	sv.msaa_2d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var l := LastraOmbre.new()
	l.rollio = 0.03
	l.ritorni = 2
	sv.add_child(l)
	var g := Image.create_empty(840 * 2, 310 * int(ceilf(tempi.size() / 2.0)), false, Image.FORMAT_RGB8)
	for i in tempi.size():
		l.modo = &"spettacolo"
		l.t = float(tempi[i])
		if l.t < 0.0:
			l.modo = &"presi_per_mano"
			l.k = 1.0
			l.giu = -l.t - 1.0
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(840, 310)
		g.blit_rect(im, Rect2i(0, 0, 838, 308), Vector2i(i % 2 * 840, i / 2 * 310))
	g.save_jpg(a[1].path_join("lastra.jpg"), 0.9)
	print("scatto lastra")
	get_tree().quit()
