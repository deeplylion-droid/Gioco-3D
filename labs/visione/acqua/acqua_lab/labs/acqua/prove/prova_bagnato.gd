extends "res://prove/prova_acqua.gd"
## Il volume del bagnato: un getto d'acqua chiara e uno d'acqua sua sullo stesso muro, poi tre secondi a colare.
const VolBagnato := preload("res://addons/acqua2/volume_bagnato.gd")
func _prova() -> void:
	_nuova(true)
	lei_oggi.visible = false
	rimb.set_pixel(0, 0, Color(0.05, 0.07, 0.065, 2.0)); rimb_tex.update(rimb)
	_lei(0, 0, 1, 0, 0, 0)
	cam.position = Vector3(-0.2, 1.7, -0.1); cam.look_at(Vector3(0.05, 0.75, -3.4))
	var bianca := OmniLight3D.new(); bianca.light_color = Color(0.8, 0.95, 1.0); bianca.light_energy = 1.3; bianca.omni_range = 6.0; bianca.position = Vector3(-1.6, 2.6, -1.2); add_child(bianca)
	var src := RDShaderSource.new()
	src.source_compute = FileAccess.get_file_as_string("res://addons/acqua2/bagnato_volume.glsl").replace("#[compute]\n", "")
	var spv := RenderingServer.get_rendering_device().shader_compile_spirv_from_source(src)
	if spv.compile_error_compute != "":
		print("ERRORE compute: ", spv.compile_error_compute)
	var vb := VolBagnato.new(); vb.origine = Vector3(-6, -1.0, -9.0); vb.casa = Vector3(0.6, 0.0, -1.4)
	RenderingServer.global_shader_parameter_set("water_casa", Vector4(0.6, -1.4, 0.0, 0.0))
	RenderingServer.call_on_render_thread(vb.prepara.bind(spv))
	await get_tree().process_frame
	await get_tree().process_frame
	RenderingServer.global_shader_parameter_set("water_bagnato_tex", vb.texture)
	RenderingServer.global_shader_parameter_set("water_bagnato_box", Vector4(vb.origine.x, vb.origine.y, vb.origine.z, 1.0 / VolBagnato.CELLA))
	for i in 14:
		vb.colpo(Vector3(-1.15 + 0.03 * i, 1.75, -3.5), 0.42, 1.0, 0.0)
		vb.colpo(Vector3(0.75 + 0.05 * i, 1.85 - 0.01 * i, -3.5), 0.36, 0.9, 1.0)
		vb.passo()
		await get_tree().process_frame
	await _scatta("1_colpo", 2)
	for giro in [["2_cola", 36], ["3_torna", 50], ["4_casa", 80]]:
		for i in int(giro[1]):
			vb.passo()
			if i % 5 == 0:
				await get_tree().process_frame
		await _scatta(String(giro[0]), 2)
	get_tree().quit()
