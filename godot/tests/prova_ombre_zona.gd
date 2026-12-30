extends "res://tests/analisi_costo.gd"
## La cura delle ombre (OmbreARiposo) in una zona vera, spenta e accesa nello stesso processo e a tempo fermo: quanti disegni di ombre a
## fotogramma, e quanto cambia l'immagine. Prima due immagini a cura spenta, per sapere quanto cambiano da sole.
## Con «svelta» in fondo fanno ombra solo i pezzi leggeri e gli effetti dell'ambiente sono spenti: sul renderer software i fotogrammi scendono
## sotto i 400 ms, e la cura fa i suoi due passi come su una scheda vera (i posti nell'atlante dipendono solo dalle luci e dalla camera).
## Uso, col renderer vero: ... run.gd -- res://tests/prova_ombre_zona.gd <zona> <cartella> <vista,vista,...> [svelta]

const CURA := preload("res://addons/grafica/ombre_a_riposo.gd")


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	zona = a[1]
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	seed(1)
	Grafica.applica_preset("alto")
	(load("res://scripts/game/ombre_ferme.gd") as GDScript).set(&"attesa", 0.02)
	CURA.attiva = false
	var viste := await _monta()
	DirAccess.make_dir_recursive_absolute(a[2])
	if a.has("svelta"):
		_alleggerisci()
		get_window().size = Vector2i(480, 270)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	var t := 0
	for nome: String in a[3].split(","):
		var v: Array = viste[nome]
		_cam.fov = v[2] if v.size() > 2 else 62.0
		_cam.look_at_from_position(v[0], v[1])
		Engine.time_scale = 1.0
		for i in 14:
			await get_tree().process_frame
		Engine.time_scale = 0.0
		for i in 6:
			await get_tree().process_frame
		var ferma := await _scatta()
		var ancora := await _scatta()
		var prima := _ombre()
		CURA.attiva = true
		var fotogrammi := 0
		var t0 := Time.get_ticks_msec()
		for i in 60:
			await get_tree().process_frame
			fotogrammi += 1
			(Grafica.ombre_a_riposo as Node).set(&"_attesa", 0.0)      # (a tempo fermo non scende)
			if _ombre() == 0:
				break
		var ms := (Time.get_ticks_msec() - t0) / float(fotogrammi)
		for i in 6:
			await get_tree().process_frame
		var dopo := _ombre()
		var curata := await _scatta()
		CURA.attiva = false
		curata.save_jpg(a[2].path_join(nome + "_cura.jpg"), 0.95)
		ferma.save_jpg(a[2].path_join(nome + "_senza.jpg"), 0.95)
		var d := _diverse(ferma, curata)
		var r := _diverse(ferma, ancora)
		print("CURA %s %s: %d disegni di ombre a fotogramma -> %d (dopo %d fotogrammi da %.0f ms); immagine: media %.4f su 255, massima %d, il quadretto peggiore %.2f; da sola cambia %.4f" % [
				zona, nome, prima, dopo, fotogrammi, ms, d[0], d[1], d[2], r[0]])
		t += 1
	get_tree().quit()


func _alleggerisci() -> void:
	var pezzi: Array = []
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else null
		var n := 1 << 20
		if mesh:
			n = 0
			for i in mesh.get_surface_count():
				n += (mesh as ArrayMesh).surface_get_array_index_len(i) / 3 if mesh is ArrayMesh else 500
		pezzi.append([n, g])
	pezzi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var tot := 0
	for e: Array in pezzi:
		tot += int(e[0])
		if tot > 60000:
			(e[1] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env := w.environment
		if env:
			env.ssao_enabled = false
			env.ssil_enabled = false
			env.ssr_enabled = false
			env.volumetric_fog_enabled = false


func _ombre() -> int:
	return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)


func _scatta() -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## [differenza media, massima, la media del quadretto 16x16 peggiore], su 255.
static func _diverse(x: Image, y: Image) -> Array:
	var p := x.get_data()
	var q := y.get_data()
	var l := x.get_width()
	var somma := 0
	var peggio := 0
	var quadri := {}
	for i in p.size():
		var d := absi(p[i] - q[i])
		if d == 0:
			continue
		somma += d
		peggio = maxi(peggio, d)
		var k := Vector2i((i / 3) % l / 16, (i / 3) / l / 16)
		quadri[k] = int(quadri.get(k, 0)) + d
	return [float(somma) / p.size(), peggio, (quadri.values().max() if not quadri.is_empty() else 0) / 768.0]
