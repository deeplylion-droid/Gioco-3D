extends Node
## Lo spot nel lettore vero, col filtro VHS, ai secondi chiesti. Uso: xvfb-run ... --fixed-fps 30 --script res://tests/run.gd -- \
##   res://tests/apertura/scatti_spot.gd <cartella> <t,t,...> [un altro video .ogv, percorso assoluto]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var l := (load("res://scenes/spot/lettore_spot.tscn") as PackedScene).instantiate()
	if a.size() > 3:
		var v := VideoStreamTheora.new()
		v.file = a[3]
		l.set(&"video", v)
	add_child(l)
	var chi := l.get_node(^"Video") as VideoStreamPlayer
	for x in a[2].split(","):
		var i := 0
		while chi.stream_position < float(x) and i < 4000:
			await get_tree().process_frame
			i += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[1].path_join("s%05.2f.png" % float(x)))
		print("salvato %.3f %s" % [chi.stream_position, (chi.stream as VideoStream).file])
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())
