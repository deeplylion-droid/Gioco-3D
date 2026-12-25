extends SceneTree
# Il costo di una maschera lavabile sulla CPU: 256x192 in R8, un colpo di pennello e l'aggiornamento della texture.
func _initialize() -> void:
	_corri.call_deferred()

func _corri() -> void:
	var w := 256
	var h := 192
	var img := Image.create_empty(w, h, false, Image.FORMAT_R8)
	img.fill(Color.BLACK)
	var pen := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x - 23.5, y - 23.5).length() / 24.0
			pen.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) * 0.35))
	var rgba := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	rgba.fill(Color(0, 0, 0, 1))
	var tex := ImageTexture.create_from_image(rgba)
	var a := Time.get_ticks_usec()
	var n := 300
	for i in n:
		var c := Vector2i(randi() % (w - 48), randi() % (h - 48))
		rgba.blend_rect(pen, Rect2i(0, 0, 48, 48), c)
		tex.update(rgba)
	print("pennello + texture: %.3f ms a colpo" % ((Time.get_ticks_usec() - a) / float(n) / 1000.0))
	a = Time.get_ticks_usec()
	var piccola: Image
	for i in 50:
		piccola = rgba.duplicate() as Image
		piccola.resize(32, 24, Image.INTERPOLATE_BILINEAR)
		var s := 0.0
		for y in 24:
			for x in 32:
				s += piccola.get_pixel(x, y).r
		if i == 49:
			print("percentuale lavata %.2f" % (s / 768.0))
	print("conto della percentuale: %.3f ms" % ((Time.get_ticks_usec() - a) / 50.0 / 1000.0))
	# il registro dei gesti: 12 s a 30 Hz per 7 numeri
	var r := PackedFloat32Array()
	r.resize(12 * 30 * 7)
	for i in r.size():
		r[i] = randf()
	print("registro: %d byte grezzi, %d in base64 compresso" % [r.to_byte_array().size(), Marshalls.raw_to_base64(r.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)).length()])
	# la funzione scritta nel documento, su una griglia di distanze e inclinazioni
	var peggio := 0.0
	for z in [1.5, 3.0, 5.0, 8.0, 10.0, 12.0, 13.5, 15.0, 18.0, 20.0]:
		for b in [-80.0, -60.0, -30.0, 0.0, 30.0, 60.0]:
			for v in [20.0, 27.0, 34.0]:
				var occhio := Vector3(0, 1.6, 0)
				var base := Basis(Vector3.RIGHT, deg_to_rad(b))
				var bersaglio: Vector3 = occhio - base.z * z
				var punta: Vector3 = occhio + base * Vector3(0.24, -0.3, -1.15)
				var d := mira_balistica(punta, bersaglio, v, 9.8)
				peggio = maxf(peggio, errore(punta, d * v, bersaglio, 9.8))
	print("errore massimo della funzione del documento (1,5-20 m, da -80 a +60 gradi, 20-34 m/s): %.4f m" % peggio)
	quit()

static func mira_balistica(punta: Vector3, punto: Vector3, v: float, g: float) -> Vector3:
	var d := punto - punta
	var x := Vector2(d.x, d.z).length()
	var disc := v * v * v * v - g * (g * x * x + 2.0 * d.y * v * v)
	if x < 0.05 or disc < 0.0:
		return d.normalized()
	return (Vector3(d.x, 0.0, d.z) / x + Vector3.UP * (v * v - sqrt(disc)) / (g * x)).normalized()


static func errore(p: Vector3, v: Vector3, b: Vector3, g: float) -> float:
	var meglio := INF
	var q := p
	var w := v
	var dt := 1.0 / 2000.0
	for i in 2600:
		var q2 := q + w * dt
		w += Vector3.DOWN * g * dt
		meglio = minf(meglio, Geometry3D.get_closest_point_to_segment(b, q, q2).distance_to(b))
		q = q2
	return meglio
