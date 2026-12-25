extends Node
## Prima e dopo della finitura (post_camera): la stessa inquadratura, nello stesso processo, con le stesse luci. «Prima» è
## la finitura della 0.6.1 (LUT letta fuori centro, sfocatura lontana a 14 m, nebbia viola e bordi sullo schermo).
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --fixed-fps 60 \
##     --resolution 1280x720 --script res://tests/run.gd -- res://tests/scatti_finitura.gd <cartella> <zona> [preset] [attesa]
## La prima volta compila gli shader (minuti, col renderer software); dalla seconda va molto più svelto.
## Zone: interni, tecnici, tunnel.

const VISTE := {
	"interni": {"scena": "res://scenes/interni/interni.tscn", "grado": &"interni", "viste": [
		["corridoio", Vector3(21.2, 0.0, -1.35), Vector3(9.0, 1.25, -1.05)],
		["spogliatoi", Vector3(6.8, 0.0, -3.25), Vector3(6.3, 1.15, -12.0)]]},
	"tecnici": {"scena": "res://scenes/tecnici/tecnici.tscn", "grado": &"tecnici", "viste": [
		["camera", Vector3(1.4, 0.0, 0.9), Vector3(20.0, 1.9, -0.4)],
		["pompe", Vector3(40.5, 0.0, 3.2), Vector3(34.0, 1.0, -4.2)]]},
	"tunnel": {"scena": "", "grado": &"tunnel", "viste": []},
}

var cartella := ""
var attesa := 12


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.set_meta(&"precarica_torre_spento", true)
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	var zona := a[2]
	attesa = int(a[4]) if a.size() > 4 else 12
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	seed(4)
	var v: Dictionary = VISTE[zona]
	if zona == "tunnel":
		await _tunnel()
	else:
		get_tree().change_scene_to_file(v["scena"])
		await _frames(10)
		get_tree().paused = false
		var p := GameState.player
		var hud := p.get_node_or_null(^"HUD")
		if hud:
			hud.visible = false
		for x: Array in v["viste"]:
			p.teleport(x[1], 0.0, 0.0)
			p.look_at_point(x[2])
			await _coppia(zona + "_" + String(x[0]), v["grado"])
	get_tree().quit()


func _coppia(nome: String, grado: StringName) -> void:
	_dopo(grado)
	await _frames(attesa)
	# (il gioco fermo fra i due scatti: le lampade che sfarfallano restano uguali. Alla fine si rifà il primo: deve tornare
	# identico, se no la differenza non è della finitura)
	get_tree().paused = true
	await _frames(2)
	await _salva(nome + "_dopo")
	if OS.get_environment("COSTO") != "":
		await _costo(nome, grado)
	var a := get_viewport().get_texture().get_image()
	_prima()
	await _frames(3)
	await _salva(nome + "_prima")
	_dopo(grado)
	await _frames(3)
	await RenderingServer.frame_post_draw
	print("CONTROLLO %s: rifatto uguale entro %.2f livelli (media)" % [nome, _differenza(a, get_viewport().get_texture().get_image())])
	get_tree().paused = false


## I millisecondi della scheda (qui il renderer software: conta il rapporto, non il numero), mediana di 9 fotogrammi.
func _costo(nome: String, grado: StringName) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for modo in ["nuova", "nuova bagnata", "0.6.1", "nuova"]:
		if modo == "0.6.1":
			_prima()
		else:
			_dopo(grado)
		Lente.attiva._rett.material = Lente.attiva._bagnata if modo.ends_with("bagnata") else Lente.attiva._asciutta
		await _frames(3)
		var t: Array[float] = []
		for i in 9:
			await RenderingServer.frame_post_draw
			t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		t.sort()
		print("COSTO %s, %s: %.0f ms" % [nome, modo, t[4]])
	_dopo(grado)
	Lente.attiva._rett.material = Lente.attiva._asciutta
	await _frames(2)


func _differenza(a: Image, b: Image) -> float:
	var somma := 0.0
	var n := 0
	for y in range(0, a.get_height(), 9):
		for x in range(0, a.get_width(), 9):
			somma += absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance())
			n += 1
	return somma / n * 255.0


func _dopo(grado: StringName) -> void:
	Lente.accesa = true
	Grafica.imposta("profondita_campo", 1)
	Grafica.imposta("color_grading", Grafica.GRADING_VIVA)
	LutViva.grado(grado, 0.0)
	Grafica.aggiorna_environment()


func _prima() -> void:
	Lente.accesa = false
	Grafica.imposta("profondita_campo", 2)
	Grafica.imposta("color_grading", 4)
	Grafica.aggiorna_environment()
	Grafica._trova_environment().adjustment_color_correction = _lut_061()


## La LUT della 0.6.1: 32 lati a 8 bit, riempita con r / 31 e letta al centro del texel.
func _lut_061() -> ImageTexture3D:
	var fette: Array[Image] = []
	for b in 32:
		var img := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
		for g in 32:
			for r in 32:
				img.set_pixel(r, g, Grafica._grading(4, Color(r / 31.0, g / 31.0, b / 31.0)))
		fette.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, 32, 32, 32, false, fette)
	return t


func _tunnel() -> void:
	var env := WorldEnvironment.new()
	env.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	env.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	add_child(env)
	var sala := SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	add_child(sala)
	sala.costruisci()
	sala.vantaggio = 0.0
	var b := Node3D.new()
	add_child(b)
	sala.bersaglio = b
	var cam := Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.current = true
	await _frames(30)
	for s: float in [80.0, 140.0]:
		var q := sala.punto(s) - sala.destra(s) * (sala.canale + sala.banchina * 0.5)
		b.global_position = Vector3(q.x, sala.piano, q.z)
		sala._s_bersaglio = s
		sala.lei_tunnel.via()
		sala.lei_stato = SalaSottomarino.Lei.VIA
		sala.insegui_da(s - 9.0)
		sala.velocita_lei = 0.0
		sala.velocita_rincorsa = 0.0
		var occhio := b.global_position + Vector3.UP * 1.6
		var avanti := sala.punto(s + 10.0) - sala.destra(s + 10.0) * (sala.canale + sala.banchina * 0.5)
		cam.look_at_from_position(occhio, Vector3(avanti.x, sala.piano + 1.2, avanti.z))
		await _coppia("tunnel_%03d" % int(s), &"tunnel")


func _salva(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cartella.path_join(nome + ".png"))
	print("salvato ", nome)


func _frames(n: int) -> void:
	var t := Time.get_ticks_msec()
	for i in n:
		await get_tree().process_frame
	print("%d fotogrammi in %.1f s (dall'avvio %.0f s)" % [n, (Time.get_ticks_msec() - t) / 1000.0, Time.get_ticks_msec() / 1000.0])
