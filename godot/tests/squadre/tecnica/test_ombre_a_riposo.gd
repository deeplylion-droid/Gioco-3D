extends Node
## CI: {"nome": "Le ombre ferme non si rifanno (Vulkan software)", "vulkan": true}
## Una stanza con più luci con l'ombra dei posti grandi dell'atlante: dopo una scossa, col motore com'è, le loro ombre si rifanno a ogni
## fotogramma per sempre. Con OmbreARiposo (addons/grafica/ombre_a_riposo.gd) no, e l'immagine è la stessa al punto.
## Uso, col renderer vero: ... --script res://tests/run.gd -- res://tests/squadre/tecnica/test_ombre_a_riposo.gd [cartella delle immagini]

const RIGHE := 4
const COLONNE := 6
const CURA := preload("res://addons/grafica/ombre_a_riposo.gd")

var luci: Array[OmniLight3D] = []
var scatole: Array[MeshInstance3D] = []
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Grafica.salva_su_disco = false
	if DisplayServer.get_name() == "headless":
		print("senza schermo non c'è niente da provare")
		print("RISULTATO: 0 controlli ok, 0 falliti")
		get_tree().quit()
		return
	Grafica.applica_preset("alto")
	LuciBianche.imposta(1.0)
	_costruisci()
	CURA.attiva = false
	await _disegni(12)
	OS.delay_msec(700)      # (il motore ricomincia a cercare posti migliori dopo mezzo secondo)
	_scossa()
	var prima := await _ombre(12, 6)
	print("    senza la cura: %s disegni di ombre a fotogramma, con tutto fermo" % [prima])
	check(prima.min() > 0, "senza la cura il difetto c'è ancora (se no il motore l'ha corretto: si può togliere ombre_a_riposo.gd)")
	var a := await _foto("senza")
	CURA.attiva = true
	var dopo := await _ombre(40, 6)
	check(dopo.max() == 0, "con la cura le ombre ferme non si rifanno più (%s)" % [dopo])
	_uguale(a, await _foto("con"), "l'immagine è la stessa")
	OS.delay_msec(700)
	for i in 3:
		_scossa()
		await _disegni(20)
		OS.delay_msec(700)
	_scossa()
	dopo = await _ombre(90, 6)
	check(dopo.max() == 0, "anche dopo altre scosse (%s; servita %d volte, inutile %d)" % [dopo, Grafica.ombre_a_riposo.servite, Grafica.ombre_a_riposo.inutili])
	a = await _foto("scosse")
	OS.delay_msec(700)
	for m in scatole:
		m.position.y += 0.6
	await _disegni(90)
	var b := await _foto("alzate")
	check(_differenza(a, b) > 0.5, "le scatole alzate di 60 cm si vedono, e le ombre con loro")
	CURA.attiva = false
	_scossa(0.0001)
	await _disegni(10)
	_uguale(b, await _foto("alzate_senza"), "e sono quelle che farebbe il motore da solo")
	CURA.attiva = true
	# una che si muove davvero: si riprova di rado
	var prove: int = Grafica.ombre_a_riposo.servite + Grafica.ombre_a_riposo.inutili
	for i in 240:
		scatole[7].position.x += 0.002
		await RenderingServer.frame_post_draw
	prove = Grafica.ombre_a_riposo.servite + Grafica.ombre_a_riposo.inutili - prove
	check(prove <= 6, "con una scatola che si muove davvero ci prova %d volte in quattro secondi" % prove)
	var g := GPUParticles3D.new()
	get_tree().root.add_child(g)
	await _disegni(2)
	check(g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "le particelle non fanno ombra")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(0 if _no == 0 else 1)


func _costruisci() -> void:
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


func _scossa(quanto := 0.001) -> void:
	for m in scatole:
		m.position.y += quanto


func _disegni(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _ombre(aspetta: int, quanti: int) -> Array:
	await _disegni(aspetta)
	var s := []
	for i in quanti:
		await RenderingServer.frame_post_draw
		s.append(get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	return s


func _foto(nome: String) -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var a := OS.get_cmdline_user_args()
	if a.size() > 1:
		DirAccess.make_dir_recursive_absolute(a[1])
		im.save_png(a[1].path_join(nome + ".png"))
	return im


func _uguale(a: Image, b: Image, cosa: String) -> void:
	var d := _differenza(a, b)
	check(d < 0.01, "%s (differenza media %.4f su 255)" % [cosa, d])


func _differenza(a: Image, b: Image) -> float:
	var s := 0.0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			s += maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) * 255.0
	return s * 4.0 / (a.get_width() * a.get_height())
