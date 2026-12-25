extends "res://tests/griglia/scatti_griglia.gd"
## Quale luce (e quale sua proprietà) rovina una vista: la stessa inquadratura rifatta spegnendo una luce alla volta.
##   PRESET=basso tools/scatto_sicuro.sh res://tests/griglia/isola_luce.gd <parte> <cartella>

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	get_tree().root.disable_3d = true
	await _carica(a[1])
	get_tree().root.disable_3d = false
	cam = Camera3D.new()
	cam.near = 0.05
	radice.add_child(cam)
	cam.make_current()
	cam.fov = float(Grafica.valore("fov"))
	_vai({"pos": [0, 1.6, 18.6], "yaw": 0.0, "pitch": -3.0})
	for i in 14:
		await get_tree().process_frame
	_fermi("viva")
	await _foto(out, "00_base")
	var luci := {}
	for nome in ["luce_lampione", "luce_faro_0", "luce_faro_1", "ControluceStatua", "ControluceLei", "LuceLampo"]:
		luci[nome] = radice.find_child(nome, true, false) as Light3D
	for nome in luci:
		var l: Light3D = luci[nome]
		if l == null:
			print("manca ", nome)
			continue
		var m := l.light_cull_mask
		l.light_cull_mask = 0
		await _foto(out, "10_senza_" + nome)
		l.light_cull_mask = m
	for nome in ["luce_lampione", "luce_faro_0", "luce_faro_1"]:
		var l: Light3D = luci[nome]
		if l:
			print("%s size %.3f blur %.2f bias %.3f specular %.2f prior %s" % [nome, l.light_size, l.shadow_blur, l.shadow_bias, l.light_specular, l.get_meta("grafica_priorita_ombra", "-")])
			l.light_size = 0.0
	await _foto(out, "20_senza_grandezza")
	for nome in luci:
		if luci[nome]:
			(luci[nome] as Light3D).shadow_enabled = false
	await _foto(out, "30_senza_ombre")
	Grafica.imposta("ombre", 1)
	await _foto(out, "40_ombre_basse")
	Grafica.imposta("ombre", 0)
	Grafica.imposta("scala_rendering", 1.0)
	Grafica.imposta("upscaler", 0)
	await _foto(out, "50_senza_fsr")
	print("ISOLA: finito")
	get_tree().quit()


func _foto(out: String, nome: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(out.path_join(nome + ".jpg"), 0.9)
	var bianchi := 0
	for y in range(0, im.get_height(), 4):
		for x in range(0, im.get_width(), 4):
			var c := im.get_pixel(x, y)
			if c.r > 0.93 and c.g > 0.93 and c.b > 0.93:
				bianchi += 1
	print("salvato %s bianchi %.1f%%" % [nome, bianchi * 1600.0 / (im.get_width() * im.get_height())])
