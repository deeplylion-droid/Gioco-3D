extends Node
## La LUT dei colori non si mangia il nero: una LUT neutra deve restituire quello che riceve. Fino alla 0.6.1 era riempita
## con r / (N - 1), il motore la legge al centro del texel, e 4 livelli di nero sparivano in tutto il gioco.
## Resta in CI per sempre (docs/visione/reparti/post_camera.md, 3.1).
## - Senza schermo: rilegge la LUT come fa la scheda (trilineare, centro del texel) e confronta.
## - Con lo schermo (xvfb-run, vulkan): la passa anche per il motore vero, con la rampa 2..48.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_lut_neutra.gd

const LIVELLI := [2, 4, 6, 8, 12, 16, 24, 32, 48, 96, 160, 224, 252]

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var lut: ImageTexture3D = Grafica.crea_lut(0)
	print("LUT costruita in %d ms" % (Time.get_ticks_msec() - t0))
	var fette := lut.get_data()
	var peggio := 0.0
	for v in LIVELLI:
		var c := _leggi(fette, v / 255.0) * 255.0
		peggio = maxf(peggio, absf(c - v))
	_controlla(peggio <= 0.6, "LUT neutra riletta al centro del texel: errore massimo %.2f livelli" % peggio)
	_controlla(_leggi(fette, 0.0) * 255.0 <= 2.1, "il nero puro resta nero (%.1f su 255)" % (_leggi(fette, 0.0) * 255.0))
	for g in range(1, Grafica.GRADING.size()):
		var f: Array[Image] = (Grafica.crea_lut(g) as ImageTexture3D).get_data()
		var prima := -1.0
		var cala := false
		for v in range(0, 256):
			var y := _leggi(f, v / 255.0, 1)
			cala = cala or y < prima - 0.0005
			prima = y
		_controlla(not cala, "%s: la curva dei grigi non scende mai" % Grafica.GRADING[g])
	if DisplayServer.get_name() != "headless":
		await _nel_motore(lut)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(0 if _no == 0 else 1)


## Il canale [param ch] della LUT per il grigio [param v], come lo legge la scheda.
func _leggi(fette: Array[Image], v: float, ch := 0) -> float:
	var n := fette.size()
	var x := clampf(v * n - 0.5, 0.0, n - 1.0)
	var a := int(x)
	var b := mini(a + 1, n - 1)
	var k := x - a
	var y := 0.0
	for i in 8:
		var q := Vector3i(b if i & 1 else a, b if i & 2 else a, b if i & 4 else a)
		var p := (k if i & 1 else 1.0 - k) * (k if i & 2 else 1.0 - k) * (k if i & 4 else 1.0 - k)
		if p > 0.0:
			y += fette[q.z].get_pixel(q.x, q.y)[ch] * p
	return y


func _nel_motore(lut: Texture3D) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 64)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var cam := Camera3D.new()
	sv.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.adjustment_enabled = true
	cam.environment = env
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled;\nvoid vertex() { POSITION = vec4(VERTEX.xy, 0.5, 1.0); }\nvoid fragment() { float s = SCREEN_UV.x * 64.0 / 255.0; ALBEDO = vec3(s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.material_override = m
	q.extra_cull_margin = 16384.0
	sv.add_child(q)
	for caso in [["senza LUT", null], ["LUT neutra", lut]]:
		env.adjustment_color_correction = caso[1]
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var riga := ""
		var peggio := 0
		for v in [2, 4, 6, 8, 12, 16, 24, 32, 48]:
			var y := roundi(img.get_pixel(int(v / 64.0 * 640), 30).r * 255)
			peggio = maxi(peggio, absi(y - v))
			riga += "  %d>%d" % [v, y]
		_controlla(peggio <= 1, "nel motore, %s:%s" % [caso[0], riga])
	sv.queue_free()


func _controlla(vero: bool, testo: String) -> void:
	if vero:
		_ok += 1
	else:
		_no += 1
	print(("  ok   " if vero else "  NO   ") + testo)
