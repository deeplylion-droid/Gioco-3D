extends "res://tests/griglia/scatti_griglia.gd"
## Quanti fotogrammi passano prima che i riflessi delle ReflectionProbe siano buoni (prima si vedono macchie bianche, blu e nere).
## Due giri nella stessa partita: con le sonde nascoste, poi accese adesso (come in una sala appena caricata); poi il cambio di preset.
##   PRESET=basso tools/scatto_sicuro.sh res://tests/griglia/sonde_primi_fotogrammi.gd <parte> <cartella>

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	var preset := OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso"
	Grafica.applica_preset(preset)
	get_tree().root.disable_3d = true
	await _carica(a[1])
	var sonde := radice.find_children("*", "ReflectionProbe", true, false)
	for s in sonde:
		(s as ReflectionProbe).visible = false
	get_tree().root.disable_3d = false
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	cam.fov = float(Grafica.valore("fov"))
	_vai({"pos": [0, 1.6, 18.6], "yaw": 0.0, "pitch": -3.0})
	print("sonde: ", sonde.map(func(s): return "%s %s modo %d" % [s.name, s.size, s.update_mode]))
	await _serie(out, "1_senza_sonde", [2, 8, 16, 30])
	for s in sonde:
		(s as ReflectionProbe).visible = true
	await _serie(out, "2_sonde_accese", [1, 4, 8, 12, 16, 20, 24, 28, 32, 40, 50, 60])
	Grafica.applica_preset("medio" if preset == "basso" else "basso")
	Grafica.applica_preset(preset)
	await _serie(out, "3_cambio_preset", [1, 4, 8, 16])
	print("SONDE: finito")
	get_tree().quit()


func _serie(out: String, nome: String, quando: Array) -> void:
	var n := 0
	for q: int in quando:
		while n < q:
			await get_tree().process_frame
			n += 1
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.save_jpg(out.path_join("%s_%02d.jpg" % [nome, q]), 0.9)
		var strani := 0
		var tot := 0
		for y in range(0, im.get_height(), 3):
			for x in range(0, im.get_width(), 3):
				var c := im.get_pixel(x, y)
				tot += 1
				# bianco bruciato, o blu e verde pieni senza gli altri: nella sala al buio non ci sono mai
				if (c.r > 0.92 and c.g > 0.92) or (c.b > 0.55 and c.r < 0.08) or (c.g > 0.35 and c.r < 0.08 and c.b < 0.15):
					strani += 1
		print("salvato %s fotogramma %d: strani %.2f%%" % [nome, q, strani * 100.0 / tot])
