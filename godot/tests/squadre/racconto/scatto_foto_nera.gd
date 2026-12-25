extends Node
## La foto nera nelle schermate, ai suoi stadi, e il retro. Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_foto_nera.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.03, 0.035)
	fondo.size = Vector2(1280, 720)
	add_child(fondo)
	var x := 30.0
	for k: float in [0.0, 0.14, 0.40, 0.62, 1.0, -1.0]:
		FotoNera._valore = maxf(k, 0.0)
		var r := FotoNera.riquadro(238.0, k < 0.0)
		r.position = Vector2(x, 240)
		fondo.add_child(r)
		x += 205.0
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[1] + "/foto2d.jpg", 0.92)
	get_tree().quit()
