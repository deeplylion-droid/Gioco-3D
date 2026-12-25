extends "res://tests/squadre/tunnel/giro_mare.gd"
## L'àncora e il mare che entra, dagli occhi di chi corre, un caricamento solo.
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_ancora.gd cartella=/tmp/an [viste=nome,nome]

## [s, di lato, alto, s guardata, di lato, alto, campo, stato]. Stato: m d'oscillazione | "colpo" | secondi dal mare che entra ("e4")
const POSTI := {
	"lontana": [470.0, -4.6, 1.62, 492.0, 9.0, 4.0, 70.0, "-3"],
	"arriva": [489.0, -4.6, 1.62, 496.0, 9.0, 4.2, 75.0, "-8"],
	"spalla": [505.0, -4.4, 1.62, 499.5, 9.0, 3.4, 75.0, "-12"],
	"colpo": [506.0, -4.4, 1.62, 499.5, 5.0, 2.8, 75.0, "colpo"],
	"entra_03": [506.3, -4.4, 1.62, 499.5, 2.0, 1.8, 75.0, "e0.3"],
	"entra_2": [508.0, -4.4, 1.62, 499.5, 1.0, 1.4, 75.0, "e2"],
	"entra_lato": [504.0, 4.8, 1.62, 499.5, -3.4, 0.4, 70.0, "e3"],
	"entra_sotto": [501.5, 1.2, 0.9, 499.5, -2.5, 1.9, 75.0, "e3"],
	"entra_sotto_sx": [501.5, -2.2, 0.9, 499.5, 2.5, 2.4, 75.0, "e3"],
	"entra_vicino": [502.8, -5.2, 1.62, 499.6, -3.0, 0.3, 75.0, "e12"],
	"fine": [543.0, -4.6, 1.62, 551.0, 0.5, 0.6, 75.0, "e14"],
	"entra_5": [514.0, -4.6, 1.62, 497.0, 0.0, 1.0, 70.0, "e5"],
	"avanti_8": [522.0, -4.6, 1.62, 545.0, 0.0, 1.4, 75.0, "e8"],
}


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/ancora")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	MareEntra.ancora_c_e = true
	MareEntra.mare_entra = true
	await _carica(["v5_ancora", "p5_approdo"], false)
	Nave.attiva = true
	Nave.ferma(7.0)
	sala.mare.cose_affondano = false
	sala.attivo = true
	var e := sala.entra
	e.set_process(false)
	var viste := String(o.get("viste", "tutte")).split(",")
	for nome: String in POSTI:
		if not ("tutte" in viste or nome in viste):
			continue
		var v: Array = POSTI[nome]
		_vai(v)
		e.azzera(400.0)
		sala._s_bersaglio = v[0]
		e._process(0.001)
		var st: String = v[7]
		if st == "colpo":
			e._ang = asin(-(absf(e._punto().x + MareEntra.SPORGE - MareEntra.PERNO.x)) / MareEntra.FUNE)
			e._colpo_ang = e._ang
			e._ancora.rotation.z = e._ang
			e._stella.visible = true
			(e._stella.material_override as ShaderMaterial).set_shader_parameter(&"apre", 1.0)
		elif st.begins_with("e"):
			e._colpo_ang = asin(-12.0 / MareEntra.FUNE)
			e._rompi()
			for k in int(float(st.substr(1)) * 30.0):
				e._process(1.0 / 30.0)
		else:
			e._ancora.rotation.z = asin(float(st) / MareEntra.FUNE)
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
		print("salvato ", nome)
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())
