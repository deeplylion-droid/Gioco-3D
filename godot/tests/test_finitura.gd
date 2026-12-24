extends Node
## La finitura (post_camera): i gradi della LUT viva, la Lente, le gocce.
## - Senza schermo: ogni grado tiene il nero e il rosso nel buio, non scende mai, e le transizioni non fanno salti; la
##   Lente fa vedere al massimo due cose insieme; le gocce dicono la verità.
## - Con lo schermo: la LUT sulla scheda è uguale alla formula in GDScript, e la Lente a zero non cambia l'immagine (±1).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_finitura.gd [cartella scatti]

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Grafica.salva_su_disco = false
	await get_tree().process_frame
	await get_tree().process_frame
	_gradi()
	_transizione()
	await _lente()
	_gocce()
	_pupilla()
	if DisplayServer.get_name() != "headless":
		await _sulla_scheda()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(0 if _no == 0 else 1)


func _gradi() -> void:
	var l := LutViva.attiva
	for n: StringName in l.nomi():
		var g := l.parametri(n)
		# dopo AgX (contrasto 1,15) il grigio a -5 EV entra a circa 8, il rosso d'emergenza a -4 EV a circa 22-2-2
		var nero := LutViva.colora(Color.BLACK, g)
		var somma := nero.r + nero.g + nero.b
		var cala := false
		var prima := -1.0
		for i in 256:
			var c := LutViva.colora(Color(i / 255.0, i / 255.0, i / 255.0), g)
			var y := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			cala = cala or y < prima - 0.0001
			prima = y
		var alto := maxf(nero.r, maxf(nero.g, nero.b)) * 255.0
		_controlla(somma > 0.0 and alto <= 5.01 and not cala and prima > 0.85,
				"%s: nero %d·%d·%d, bianco %d, la curva non scende" % [n, roundi(nero.r * 255), roundi(nero.g * 255), roundi(nero.b * 255), roundi(prima * 255)])


func _transizione() -> void:
	var posti := {"Tecnici/Logica/Checkpoint/CheckpointPozzo": &"tecnici", "Risalita/Fiume/Checkpoint/CheckpointApprodo": &"fiume",
			"Risalita/Infermeria/Checkpoint/CheckpointIngresso": &"infermeria", "Risalita/StanzaPozze/Checkpoint/CheckpointIngresso": &"pozze",
			"Gioco/CheckpointTorre": &"torre", "Gioco/CheckpointIngresso": &""}
	_controlla(posti.keys().all(func(k): return LutViva.di_checkpoint(k) == posti[k]), "ogni checkpoint ha il grado della sua zona")
	var l := LutViva.attiva
	LutViva.grado(&"tunnel", 0.0)
	LutViva.grado(&"pozze", 1.0)
	var salto := 0.0
	var prima := LutViva.colora(Color(0.1, 0.1, 0.1), l._zona())
	for i in 90:
		if i == 30:
			LutViva.grado(&"fiume", 1.0)        # cambia idea a metà
		l._process(1.0 / 60.0)
		var c := LutViva.colora(Color(0.1, 0.1, 0.1), l._zona())
		salto = maxf(salto, absf(c.r - prima.r) + absf(c.g - prima.g) + absf(c.b - prima.b))
		prima = c
	_controlla(salto * 255.0 < 1.5 and l.nome == &"fiume", "la transizione cambia idea a metà senza scatti (%.2f livelli al fotogramma)" % (salto * 255.0))
	var p := l._pesi()
	LutViva.viola(1.0)
	LutViva.lei(1.0)
	p = l._pesi()
	_controlla(is_equal_approx(p.x + p.y + p.z, 1.0) and p.x > 0.0, "i pesi fanno sempre uno e la zona resta (%.2f %.2f %.2f)" % [p.x, p.y, p.z])
	LutViva.viola(0.0)
	LutViva.lei(0.0)


func _lente() -> void:
	Lente.condensa(1.0, Vector2.DOWN, 0.0)
	Lente.palpebre(0.5, 0.0)
	Lente.pelo(0.0)
	for i in 40:
		Lente.attiva._process(1.0 / 60.0)
	_controlla(Lente.quanto(&"condensa") == 0.0 and Lente.quanto(&"palpebre") > 0.4 and Lente.quanto(&"pelo") == 1.0, "tre effetti insieme: la condensa cede il posto")
	Lente.pelo_via(0.0)
	for i in 40:
		Lente.attiva._process(1.0 / 60.0)
	_controlla(Lente.quanto(&"condensa") > 0.9, "e lo riprende quando si libera")
	Lente.azzera()
	Lente.attiva._process(1.0 / 60.0)
	_controlla(Lente.attiva._rett.material == Lente.attiva._asciutta, "azzerata, torna la lente asciutta")
	await get_tree().process_frame


func _gocce() -> void:
	var g := GocceOcchi.new(11)
	GocceOcchi.attive = g
	Grafica._strato_gocce.add_child(g)
	g.set_process(false)
	g.metti(20)
	var fai := func(secondi: float, punto: Vector2, tiro: float, fermo: float) -> Vector2:
		g.punto = punto
		g.tiro = tiro
		g.fermo = fermo
		for i in int(secondi * 60.0):
			g.passo(1.0 / 60.0)
		return g.velocita_media()
	var v: Vector2 = fai.call(0.55, Vector2(0.5, 0.5), 0.0, 0.0)
	_controlla(v.y > 0.01 and absf(v.x) < 0.01, "gocce, calma: giù %s" % v.snappedf(0.001))
	v = fai.call(0.7, Vector2(-3.0, 0.35), 1.0, 0.0)
	_controlla(v.x < -0.1, "gocce, lei a sinistra: a sinistra %s" % v.snappedf(0.001))
	v = fai.call(0.5, Vector2(-3.0, 0.35), 1.0, 1.0)
	_controlla(v.length() < 0.005, "gocce, silenzio: ferme %s" % v.snappedf(0.001))
	GocceOcchi.asciuga()
	g.metti(16)
	var d0 := g.distanza_media(Vector2(0.5, 0.5))
	fai.call(2.5, Vector2(0.5, 0.5), 1.0, 0.0)
	var d1 := g.distanza_media(Vector2(0.5, 0.5))
	_controlla(d1 < d0 * 0.6, "gocce, finale: verso il centro (%.2f -> %.2f)" % [d0, d1])
	g.free()
	GocceOcchi.attive = Grafica._gocce


## La pupilla toglie e restituisce, ma non regala mai: il fattore non passa mai uno.
func _pupilla() -> void:
	Pupilla.azzera()
	Pupilla.ferisci(1.1)
	var minimo := 1.0
	var massimo := 0.0
	for i in 600:
		Pupilla.passo(0.1)
		var f := Pupilla.fattore()
		minimo = minf(minimo, f)
		massimo = maxf(massimo, f)
	_controlla(minimo < 0.5 and massimo <= 1.0 and is_equal_approx(Pupilla.fattore(), 1.0), "la pupilla: da %.2f torna a uno e non lo passa mai in 60 s" % minimo)
	Grafica.valori["riduci_lampi"] = true
	Pupilla.ferisci(1.1)
	_controlla(is_equal_approx(Pupilla.fattore(), 1.0), "con «Riduci i lampi» niente pupilla")
	Grafica.valori["riduci_lampi"] = false
	Pupilla.azzera()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var davanti := Percezione.sullo_schermo(Vector3(0, 0, -5), cam)
	var sinistra := Percezione.sullo_schermo(Vector3(-5, 0, 0), cam)
	var dietro := Percezione.sullo_schermo(Vector3(0.5, 0, 5), cam)
	_controlla(davanti.is_equal_approx(Vector2(0.5, 0.5)) and sinistra.x < 0.0 and dietro.x > 1.0, "dove sta lei sullo schermo: davanti %s, a sinistra %s, dietro a destra %s" % [davanti, sinistra.snappedf(0.01), dietro.snappedf(0.01)])
	cam.free()


func _sulla_scheda() -> void:
	var args := OS.get_cmdline_user_args()
	var cartella := args[1] if args.size() > 1 else ""
	get_window().size = Vector2i(960, 540)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled;\nvoid vertex() { POSITION = vec4(VERTEX.xy, 0.5, 1.0); }\nvoid fragment() { float k = SCREEN_UV.x; float s = k * k; vec3 t = SCREEN_UV.y < 0.33 ? vec3(1.0) : (SCREEN_UV.y < 0.66 ? vec3(1.0, 0.15, 0.1) : vec3(1.0, 0.5, 0.7)); vec3 c = t * s; ALBEDO = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045))); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.material_override = m
	q.extra_cull_margin = 16384.0
	add_child(q)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	cam.environment = env
	get_viewport().use_debanding = false
	Grafica.imposta("color_grading", 1)
	Grafica.imposta("vignetta", false)
	Grafica.aggiorna_environment()
	var l := LutViva.attiva
	for i in 6:
		await get_tree().process_frame
	_controlla(l.usata() and env.adjustment_color_correction == l.texture, "la LUT viva è nell'Environment")
	var peggio_tutti := 0
	for n: StringName in [&"interni", &"tunnel", &"pozze", &"viola"]:
		LutViva.grado(n, 0.0)
		Grafica.post_processing_visibile(false)
		var img := await _scatto()
		var peggio := 0
		for x in range(20, img.get_width(), 47):
			for r: Array in [[0.16, Vector3.ONE], [0.5, Vector3(1.0, 0.15, 0.1)], [0.84, Vector3(1.0, 0.5, 0.7)]]:
				var k := (x + 0.5) / img.get_width()
				var t: Vector3 = r[1] * k * k
				var vuole := LutViva.colora(Color(t.x, t.y, t.z), l.parametri(n))
				var y := img.get_pixel(x, int(float(r[0]) * img.get_height()))
				for ch in 3:
					peggio = maxi(peggio, absi(roundi(y[ch] * 255) - roundi(vuole[ch] * 255)))
		peggio_tutti = maxi(peggio_tutti, peggio)
		print("  %s: differenza massima fra scheda e formula %d" % [n, peggio])
	_controlla(peggio_tutti <= 3, "la LUT sulla scheda è la formula (differenza massima %d su 255)" % peggio_tutti)
	# la Lente a zero
	var nuda := await _scatto()
	Grafica.post_processing_visibile(true)
	for bagnata in [false, true]:
		Lente.attiva.imposta(0.0, 0.0, 1.0, 0.0, 0.0)
		Lente.attiva.set_process(not bagnata)
		if bagnata:
			Lente.attiva._scrivi()
			Lente.attiva._rett.material = Lente.attiva._bagnata
		var con := await _scatto()
		var d := 0
		for x in range(3, nuda.get_width(), 31):
			for y in range(3, nuda.get_height(), 29):
				# (non sulla riga fra una fascia e l'altra: lì lavora l'antialiasing, non la Lente)
				if absf(y - nuda.get_height() * 0.33) < 4.0 or absf(y - nuda.get_height() * 0.66) < 4.0:
					continue
				var a := nuda.get_pixel(x, y)
				var b := con.get_pixel(x, y)
				var q0 := d
				d = maxi(d, roundi(maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) * 255))
				if d > q0 and d > 1:
					print("   differenza a %d,%d: %s contro %s" % [x, y, a * 255.0, b * 255.0])
		_controlla(d <= 1, "la Lente %s a zero non cambia l'immagine (differenza massima %d)" % ["bagnata" if bagnata else "asciutta", d])
	Lente.attiva.set_process(true)
	if cartella != "":
		await _foglio(q, cartella)


func _scatto() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## Il foglio degli effetti sopra uno scatto vero del gioco (docs/), per guardarli.
func _foglio(q: Node3D, cartella: String) -> void:
	q.visible = false
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(Image.load_from_file(cartella.path_join("base.jpg")))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tr)
	Grafica.imposta("vignetta", true)
	Grafica._applica_post()
	var prove := {
		"0_asciutta": func(): pass,
		"1_torsione": func(): Lente.torsione(12.0, Vector2(0.4, 0.2)),
		"2_condensa": func(): Lente.condensa(0.8, Vector2.DOWN, 0.0, Color(1.0, 0.45, 0.7)),
		"3_palpebre": func(): Lente.palpebre(0.6, 0.0),
		"4_pelo_a_meta": func(): Lente.pelo(-0.15),
		"5_pelo_di_lato": func(): Lente.pelo(0.0, Vector2.RIGHT.rotated(0.2)),
		"6_lati": func(): Lente.lati(1.0),
		"7_retina": func(): Lente.retina(1.0),
		"8_abbaglio": func(): Lente.abbaglio(Vector2(0.6, 0.4), 0.8),
		"9_glitch": func(): Lente.glitch(1.0),
		"a_gocce": func():
			GocceOcchi.bagna(20)
			await get_tree().create_timer(1.0).timeout,
	}
	for n: String in prove:
		await (prove[n] as Callable).call()
		if n.begins_with("7"):
			await get_tree().process_frame
			tr.modulate = Color(0.25, 0.25, 0.3)
			await get_tree().create_timer(0.3).timeout
		(await _scatto()).save_png(cartella.path_join(n + ".png"))
		tr.modulate = Color.WHITE
		Lente.azzera()
		Lente.torsione(0.0)
		await get_tree().process_frame


func _controlla(vero: bool, testo: String) -> void:
	if vero:
		_ok += 1
	else:
		_no += 1
	print(("  ok   " if vero else "  NO   ") + testo)
