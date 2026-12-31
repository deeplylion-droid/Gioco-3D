extends "res://tests/squadre/tunnel/giro_mare.gd"
## Gli scatti della stazione, dagli occhi del giocatore.
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_stazione.gd cartella=/tmp/st viste=tutte|entra,quadro...

## [occhi, verso dove, campo, stato]
const POSTI := {
	"da_lontano": [Vector3(-1.4, -28.4, 79.0), Vector3(-7.5, -28.0, 60.0), 60.0, "calma"],
	"bocca": [Vector3(2.2, -28.4, 70.5), Vector3(0.4, -29.2, 65.6), 75.0, "aperta"],
	"bocca_vicina": [Vector3(1.75, -28.4, 69.0), Vector3(0.35, -29.3, 65.6), 75.0, "aperta"],
	"carponi": [Vector3(0.5, -29.1, 65.7), Vector3(-3.0, -29.2, 64.6), 75.0, "aperta"],
	"entra": [Vector3(-1.7, -28.4, 65.2), Vector3(-5.2, -29.2, 60.6), 75.0, "calma"],
	"panca": [Vector3(-2.6, -28.4, 61.6), Vector3(-7.6, -29.2, 60.2), 70.0, "calma"],
	"davanzale": [Vector3(-5.0, -28.5, 63.6), Vector3(-6.6, -29.2, 65.2), 60.0, "calma"],
	"vasca": [Vector3(-2.5, -28.4, 60.9), Vector3(-4.0, -29.6, 60.4), 60.0, "calma"],
	"scatole": [Vector3(-5.6, -28.8, 58.6), Vector3(-6.5, -29.8, 59.4), 55.0, "calma"],
	"quadro": [Vector3(-2.9, -28.4, 60.4), Vector3(-1.0, -28.42, 60.35), 70.0, "calma"],
	"quadro_acceso": [Vector3(-2.3, -28.4, 60.4), Vector3(-1.0, -28.42, 60.35), 65.0, "luci"],
	"vetro_prima": [Vector3(-2.6, -28.4, 58.0), Vector3(-5.6, -28.5, 56.0), 70.0, "calma"],
	"disegno_mezzo": [Vector3(-2.6, -28.4, 58.0), Vector3(-5.6, -28.5, 56.0), 70.0, "disegna"],
	"disegno_tutto": [Vector3(-2.6, -28.4, 58.0), Vector3(-5.6, -28.5, 56.0), 70.0, "guarda"],
	"soglia": [Vector3(-1.5, -28.4, 55.6), Vector3(-5.4, -28.6, 56.0), 75.0, "guarda"],
	"cancellato": [Vector3(-1.5, -28.4, 55.6), Vector3(-5.4, -28.6, 56.0), 75.0, "cancella"],
	"indietro": [Vector3(-5.6, -28.4, 58.6), Vector3(-1.0, -28.6, 62.0), 80.0, "calma"],
	"uscita": [Vector3(3.3, -28.4, 55.3), Vector3(3.9, -28.7, 48.0), 80.0, "finita"],
	"fuori": [Vector3(3.4, -28.4, 51.6), Vector3(2.6, -28.7, 55.4), 80.0, "aperta"],
	"lanterna": [Vector3(-3.4, -28.6, 60.9), Vector3(-4.0, -27.5, 60.4), 60.0, "calma"],
	"lampada_morta": [Vector3(-1.75, -28.3, 58.1), Vector3(-1.05, -27.9, 57.45), 55.0, "calma"],
	"paratia": [Vector3(5.0, -28.4, 72.0), Vector3(7.0, -28.2, 62.6), 75.0, "calma"],
}


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/stazione")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	await _carica(["v2_verso_stazione", "v3_soglia"], false)
	Nave.attiva = true
	Nave.ferma(float(o.get("tempo", "7")))
	sala.mare.cose_affondano = false
	var st := sala.stazione
	st.set_process(false)
	var viste := String(o.get("viste", "tutte")).split(",")
	for nome: String in POSTI:
		if not ("tutte" in viste or nome in viste):
			continue
		var v: Array = POSTI[nome]
		st.riparti_da(160.0)
		sala.lei_tunnel.via()
		st.mostra(&"entrata" if v[3] == "aperta" else (&"finita" if v[3] == "finita" else &"dentro"))
		match v[3]:
			"luci":
				st._rosse.emission_energy_multiplier = 1.3
				st._verde.emission_energy_multiplier = 1.5
				if st._appello:
					for m: StandardMaterial3D in st._appello._luci:
						m.emission_energy_multiplier = 0.9
			"disegna", "guarda", "cancella":
				st.fase = &"guarda"
				sala.lei_tunnel.fuori(st._posa(1.0), &"commiato")
				sala.lei_tunnel.quanta_luce(0.75)
				st._alghe.set_shader_parameter(&"quanto", 0.55 if v[3] == "disegna" else 1.0)
				if v[3] == "cancella":
					st._alghe.set_shader_parameter(&"cancella", 1.0)
				if v[3] != "disegna":
					st._porta_ora = 1.0
					st._metti_porta(1.0)
		cam.fov = v[2]
		cam.look_at_from_position(v[0], v[1])
		giocatore.global_position = (v[0] as Vector3) - Vector3(0, 1.6, 0)
		sala._s_bersaglio = sala.proietta(v[0])[0]
		if v[3] in ["guarda", "cancella"]:
			sala.lei_tunnel.lei.guarda(v[0])
		sala.scene._luce_nel_mare()
		for zn: ZonaNebbiaViola in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
			zn.controlla_subito()
		Grafica.nebbia_viola.quanto = 1.0 if Grafica.nebbia_viola.in_zona() else 0.0
		st._alone.visible = nome == "da_lontano"
		Engine.time_scale = 6.0
		for i in 9:
			await get_tree().process_frame
		Engine.time_scale = 1.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
		var vp := get_viewport().get_viewport_rid()
		print("PESO %-14s visibile %d disegni %dk, ombre %d disegni %dk" % [nome, RenderingServer.viewport_get_render_info(vp, 0, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, 0, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.viewport_get_render_info(vp, 1, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, 1, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())
