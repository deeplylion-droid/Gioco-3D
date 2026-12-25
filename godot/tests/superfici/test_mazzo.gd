extends SceneTree
## Il mazzo di mattonelle: nessun disegno si ripete e niente scacchiera. Fotografa dall'alto 6 m di pavimento senza luci, prende il
## chiaro di ogni mattonella e guarda: scarto fra le mattonelle (sotto l'8%) e autocorrelazione a ogni passo (sotto 0,3).
##   flock ... xvfb-run -a godot --path godot --rendering-driver vulkan --resolution 768x768 --script res://tests/superfici/test_mazzo.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for c in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var p := MeshInstance3D.new()
	p.mesh = Superfici.scatola(Vector3(8, 0.1, 8))
	p.position = Vector3(3, -0.05, 3)
	root.add_child(p)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.look_at_from_position(Vector3(3, 4, 3), Vector3(3, 0, 3), Vector3(0, 0, -1))
	cam.make_current()
	root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	var errori := 0
	for q in [["mattonelle_25", 0.25], ["mattonelle_12", 0.125]]:
		var n := 24
		cam.size = q[1] * n
		cam.position = Vector3(q[1] * n / 2.0, 4, q[1] * n / 2.0)
		p.material_override = Superfici.materiale(q[0], "prova", {"rotte": 0.0, "forza_polvere": 0.0})
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		var lato := im.get_width() / n
		var v := PackedFloat32Array()
		for y in n:
			for x in n:
				var c := im.get_region(Rect2i(x * lato + lato / 4, y * lato + lato / 4, lato / 2, lato / 2))
				c.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
				v.append(c.get_pixel(0, 0).srgb_to_linear().get_luminance())
		var media := 0.0
		for a in v:
			media += a / v.size()
		# via le macchie larghe (quelle non sono una ripetizione): si confronta ogni mattonella con le sue otto vicine
		var d := PackedFloat32Array()
		for y in n:
			for x in n:
				var s := 0.0
				var k := 0
				for j in range(maxi(y - 1, 0), mini(y + 2, n)):
					for i in range(maxi(x - 1, 0), mini(x + 2, n)):
						s += v[j * n + i]
						k += 1
				d.append(v[y * n + x] - s / k)
		var var0 := 0.0
		for a in d:
			var0 += a * a / d.size()
		var peggio := 0.0
		var dove := Vector2i.ZERO
		for j in range(0, 13):
			for i in range(0, 13):
				if i + j < 3:
					continue
				var s := 0.0
				var k := 0
				for y in n - j:
					for x in n - i:
						s += d[y * n + x] * d[(y + j) * n + x + i]
						k += 1
				if s / k / var0 > peggio:
					peggio = s / k / var0
					dove = Vector2i(i, j)
		var scarto := 0.0
		for a in d:
			scarto = maxf(scarto, absf(a) / media)
		var ok := peggio < 0.3 and scarto < 0.08
		errori += int(not ok)
		print("%s %s: ripetizione piu' forte %.2f al passo %s, scarto massimo fra vicine %.1f%%" % ["ok " if ok else "NO ", q[0], peggio, dove, scarto * 100.0])
	quit(errori)
