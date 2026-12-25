extends SceneTree
# La bussola: calma -> giu'; lei a sinistra -> a sinistra; silenzio -> ferme; respinta -> di nuovo giu'; finale -> verso il centro.
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var tr := TextureRect.new(); tr.texture = ImageTexture.create_from_image(Image.load_from_file(a[0])); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(tr)
	var cl := CanvasLayer.new(); cl.layer = 46; root.add_child(cl)
	var g: GocceOcchi = load("res://gocce_occhi.gd").new(11); cl.add_child(g); g.bagna(20)
	await process_frame
	var t := 0.0; var ok := 0; var no := 0
	var sinistra := Vector2(-3.0, 0.35); var foto := {}
	while t < 5.0:
		t += 1.0 / 60.0
		var tiro := smoothstep(0.6, 1.1, t) * (1.0 - smoothstep(3.6, 3.9, t))
		var fermo := smoothstep(2.7, 3.0, t) * (1.0 - smoothstep(3.5, 3.6, t))
		g.passo(1.0 / 60.0, sinistra, tiro, fermo, t)
		var v := g.velocita_media(); var e := -1
		if absf(t - 0.55) < 0.009: e = 1 if v.y > 0.01 and absf(v.x) < 0.01 else 0; print("calma: ", v.snappedf(0.001))
		if absf(t - 2.2) < 0.009: e = 1 if v.x < -0.15 else 0; print("lei a sinistra: ", v.snappedf(0.001)); await _foto("gocce_lei_a_sinistra")
		if absf(t - 3.4) < 0.009: e = 1 if v.length() < 0.005 else 0; print("silenzio: ", v.snappedf(0.001))
		if absf(t - 4.9) < 0.009: e = 1 if v.y > 0.01 and v.x > -0.03 else 0; print("respinta: ", v.snappedf(0.001))
		if e == 1: ok += 1
		elif e == 0: no += 1
	g.bagna(16); var d0 := g.distanza_media(Vector2(0.5, 0.5))
	for k in 150:
		t += 1.0 / 60.0; g.passo(1.0 / 60.0, Vector2(0.5, 0.5), smoothstep(0.0, 40.0, float(k)), 0.0, t)
		if k == 90: await _foto("gocce_finale_verso_di_te")
	var d1 := g.distanza_media(Vector2(0.5, 0.5)); print("finale, distanza dal centro: %.3f -> %.3f" % [d0, d1])
	if d1 < d0 * 0.6: ok += 1
	else: no += 1
	print("RISULTATO: %d controlli ok, %d falliti" % [ok, no]); quit(0 if no == 0 else 1)
func _foto(nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://%s.png" % nome)
