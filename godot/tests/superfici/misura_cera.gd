extends SceneTree
## Il pastello bianco in cifre, col renderer, sul muro scuro e su quello chiaro: di fronte e da asciutto lo scarto col muro nudo
## dev'essere sotto 3 livelli su 255; da bagnato il disegno deve staccare di almeno 25.
##   flock ... xvfb-run -a godot --path godot --rendering-driver vulkan --resolution 512x512 --script res://tests/superfici/misura_cera.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for c in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var r := Node3D.new()
	root.add_child(r)
	var muro := MeshInstance3D.new()
	muro.mesh = Superfici.scatola(Vector3(6, 4, 0.2))
	muro.position = Vector3(0, 1, -0.1)
	r.add_child(muro)
	var o := OmniLight3D.new()
	o.position = Vector3(1.6, 2.4, 2.2)
	o.light_energy = 1.5
	o.omni_range = 8.0
	r.add_child(o)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.0, 1.7)
	r.add_child(cam)
	cam.make_current()
	var p := PastelloBianco.metti(r, &"mano_per_mano", Vector3(0, 1, 0), Vector3(0, 0, 1))
	var errori := 0
	for nome in ["piastrelle_verdi", "lamiera_crema"]:
		muro.material_override = Superfici.materiale(nome)
		p.visible = false
		var nudo := await _scatta()
		p.visible = true
		var asciutto := await _scatta()
		for y in [0.3, 0.0, -0.3]:
			for x in [-0.45, -0.15, 0.15, 0.45]:
				p.bagna(p.to_global(Vector3(x, y, 0)))
		var bagnato := await _scatta()
		p._process(100.0)
		var dopo := await _scatta()
		var a := _scarto(nudo, asciutto)
		var d := _scarto(nudo, dopo)
		var b := _scarto(nudo, bagnato)
		var ok := a < 3.0 and d < 3.0 and b > 25.0
		errori += int(not ok)
		print("%s %s: asciutto %.1f, bagnato %.1f, di nuovo asciutto %.1f" % ["ok " if ok else "NO ", nome, a, b, d])
	quit(errori)


func _scatta() -> Image:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## Il 99,9o percentile dello scarto di chiaro (0-255).
func _scarto(a: Image, b: Image) -> float:
	var v := PackedFloat32Array()
	for y in range(100, 412, 2):
		for x in range(60, 452, 2):
			v.append(absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()) * 255.0)
	v.sort()
	return v[int(v.size() * 0.999)]
