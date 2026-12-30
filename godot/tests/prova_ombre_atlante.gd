extends Node
## Le ombre che il motore rifà a ogni fotogramma anche se non si muove niente: una stanza con più luci con l'ombra di quanti
## posti grandi ha l'atlante delle ombre. Conta i disegni delle ombre a fotogramma, e che cosa li fa smettere.
## Uso, col renderer vero: --rendering-driver vulkan ... --script res://tests/run.gd -- res://tests/prova_ombre_atlante.gd [cartella delle immagini]

const RIGHE := 4
const COLONNE := 6

var luci: Array[OmniLight3D] = []
var scatole: Array[MeshInstance3D] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Grafica.salva_su_disco = false
	LuciBianche.imposta(1.0)
	var vp := get_viewport()
	vp.positional_shadow_atlas_size = 4096
	print("atlante %d, quadranti %s" % [vp.positional_shadow_atlas_size, range(4).map(func(q: int) -> int: return vp.get_positional_shadow_atlas_quadrant_subdiv(q))])
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	var terra := MeshInstance3D.new()
	terra.mesh = PlaneMesh.new()
	(terra.mesh as PlaneMesh).size = Vector2(30, 30)
	radice.add_child(terra)
	for i in 30:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.position = Vector3(-12 + (i % 6) * 4.6, 0.5, 2 - (i / 6) * 4.0)
		radice.add_child(m)
		scatole.append(m)
	for r in RIGHE:
		for c in COLONNE:
			var l := OmniLight3D.new()
			l.omni_range = 5.0
			l.shadow_enabled = true
			l.light_energy = 0.4
			l.position = Vector3(-10 + c * 4.0, 2.5, 0 - r * 4.0)
			radice.add_child(l)
			luci.append(l)
	var cam := Camera3D.new()
	radice.add_child(cam)
	cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 3, 6))
	cam.make_current()
	await _conta("appena nate", 2, 4)
	await _conta("ferme", 20, 6)
	_svuota()
	await _conta("svuotati i quadranti piccoli", 6, 6)
	var a := await _foto("svuotati")
	OS.delay_msec(700)
	_svuota()
	await _conta("svuotati di nuovo", 6, 6)
	_diversa(a, await _foto("svuotati_2"), "stessa vista, dopo un altro svuotamento")
	OS.delay_msec(700)
	_scossa()
	await _conta("dopo una scossa a tutte le scatole", 10, 6)
	a = await _foto("incantate")
	_svuota()
	await _conta("svuotati", 6, 6)
	_diversa(a, await _foto("svuotati_3"), "incantate e svuotate")
	OS.delay_msec(700)
	scatole[8].position.y += 0.01
	await _conta("dopo una scossa a una scatola sola", 10, 6)
	_svuota()
	await _conta("svuotati", 6, 6)
	# la luce che rinasce nella scena, una a fotogramma
	OS.delay_msec(700)
	_scossa()
	await _conta("dopo una scossa a tutte", 10, 6)
	a = await _foto("prima_di_rinascere")
	for l in luci:
		RenderingServer.instance_set_base(l.get_instance(), RID())
		RenderingServer.instance_set_base(l.get_instance(), l.get_base())
		await get_tree().process_frame
	await _conta("ogni luce rinata, una a fotogramma", 6, 6)
	_diversa(a, await _foto("rinate"), "prima e dopo la rinascita")
	OS.delay_msec(700)
	_scossa()
	await _conta("dopo una scossa a tutte", 10, 6)
	OS.delay_msec(700)
	for m in scatole:
		m.position.y += 0.6
	await _conta("scatole alzate di 60 cm", 10, 6)
	a = await _foto("alzate")
	_svuota()
	await _conta("svuotati", 6, 6)
	_diversa(a, await _foto("alzate_svuotate"), "alzate: le ombre seguono?")
	get_tree().quit()


func _svuota() -> void:
	var v := get_viewport().get_viewport_rid()
	for q in [2, 3]:
		RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(v, q, 1)
	RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(v, 2, 16)
	RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(v, 3, 64)


func _foto(nome: String) -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var a := OS.get_cmdline_user_args()
	if a.size() > 1:
		DirAccess.make_dir_recursive_absolute(a[1])
		im.save_png(a[1].path_join(nome + ".png"))
	return im


func _diversa(a: Image, b: Image, che: String) -> void:
	var s := 0.0
	var peggio := 0.0
	var quanti := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			var d := maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) * 255.0
			s += d
			peggio = maxf(peggio, d)
			quanti += int(d > 2.0)
	var n := a.get_width() * a.get_height() / 4.0
	print("    immagini (%s): differenza media %.4f/255, la peggiore %.0f, punti cambiati %.2f%%" % [che, s / n, peggio, 100.0 * quanti / n])


func _scossa() -> void:
	for m in scatole:
		m.position.y += 0.01


func _conta(che: String, aspetta: int, media: int) -> void:
	for i in aspetta:
		await RenderingServer.frame_post_draw
	var s := PackedInt32Array()
	for i in media:
		await RenderingServer.frame_post_draw
		s.append(get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	print("%-52s %s" % [che, s])
