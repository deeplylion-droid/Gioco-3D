extends Node
## Quanto costa ogni pezzo della finitura a 1920×1080, uno per volta, sul renderer che c'è. Sul renderer software contano i
## rapporti: l'unità è il passaggio finale della 0.6.1 (una lettura dello schermo, bordi e gamma).
## Uso: xvfb-run ... --resolution 1920x1080 --script res://tests/run.gd -- res://tests/squadre/post-camera/misura_costo.gd

var vp: RID


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.max_fps = 0
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var tr := TextureRect.new()
	tr.texture = NoiseTexture2D.new()
	(tr.texture as NoiseTexture2D).noise = FastNoiseLite.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(tr)
	await _f(20)
	Percezione.attiva.set_process(false)
	Grafica.post_processing_visibile(false)
	var niente := await _ms()
	Lente.accesa = false
	Grafica.post_processing_visibile(true)
	var unita := await _ms() - niente
	print("COSTO passaggio della 0.6.1: %.2f ms qui (= 1)" % unita)
	Lente.accesa = true
	Grafica.post_processing_visibile(true)
	var asciutta := await _ms() - niente
	print("COSTO lente asciutta: %.2f" % (asciutta / unita))
	var casi := {
		"condensa": func(): Lente.condensa(1.0, Vector2.DOWN, 0.0),
		"lati": func(): Lente.lati(1.0),
		"pelo a metà": func(): Lente.pelo(0.0),
		"torsione": func(): Lente.torsione(5.0, Vector2(0.25, 0.0)),
		"palpebre": func(): Lente.palpebre(0.5, 0.0),
		"abbaglio": func(): Lente.abbaglio(Vector2(0.5, 0.5), 1.0),
		"glitch": func(): Lente.glitch(1.0),
		"retina": func(): Lente.retina(1.0),
	}
	for k: String in casi:
		(casi[k] as Callable).call()
		await _f(2)
		print("COSTO lente con %s: %.2f" % [k, (await _ms() - niente) / unita])
		Lente.azzera()
		Lente.torsione(0.0)
	for n in [12, 24]:
		GocceOcchi.asciuga()
		GocceOcchi.attive.metti(n)
		print("COSTO %d gocce in più: %.2f" % [GocceOcchi.quante(), (await _ms() - niente - asciutta) / unita])
	GocceOcchi.asciuga()
	var l := LutViva.attiva
	var t0 := await _cpu_lut(false)
	print("COSTO la LUT mentre sfuma: %.2f" % ((await _cpu_lut(true) - t0) / unita))
	get_tree().quit()


## Il tempo di un fotogramma intero con la LUT ferma o ricalcolata ogni volta (il calcolo non sta nel tempo del viewport).
func _cpu_lut(cambia: bool) -> float:
	var t := Time.get_ticks_usec()
	for i in 20:
		if cambia:
			LutViva.attiva.gamma = 1.0 + 0.001 * (i + 1)
			LutViva.attiva.aggiorna()
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t) / 20000.0


func _ms() -> float:
	await _f(4)
	var t: Array[float] = []
	for i in 15:
		await RenderingServer.frame_post_draw
		t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	t.sort()
	return t[7]


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
