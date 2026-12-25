extends Node
## Scatti delle rapide da sole, col renderer vero. Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 \
##     --script res://tests/run.gd -- res://tests/scatti_rapide.gd <cartella> [viste, con la virgola] [preset]
const VISTE := {   # occhio, mira, quota del sole, campo
	"cart1": [Vector3(10.6, 2.2, -1.2), Vector3(30.0, 1.9, 4.6), 4.2, 75.0],
	"galleria": [Vector3(6.4, 2.0, 3.2), Vector3(30.0, 3.2, 6.6), 5.0, 75.0],
	"pozza_a": [Vector3(14.7, 1.65, 0.2), Vector3(17.6, -0.9, -4.0), 3.2, 75.0],
	"bivio": [Vector3(31.4, 1.1, -0.2), Vector3(41.0, 0.4, 7.4), 1.8, 75.0],
	"cengia": [Vector3(32.1, 2.6, 9.4), Vector3(39.5, -0.6, 10.6), 1.3, 75.0],
	"gola": [Vector3(30.6, -0.1, 24.0), Vector3(36.5, 0.0, 17.0), 0.6, 75.0],
	"lez_4": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 4.6], "lez_7": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 7.1],
	"lez_9": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 9.4], "lez_3": [Vector3(12.2, 1.7, -0.9), Vector3(14.25, -0.55, -0.75), 4.2, 2.8],
	"tra_3": [Vector3(21.6, 1.4, -3.6), Vector3(26.0, -1.2, -2.0), 3.2, 3.0], "tra_4": [Vector3(21.6, 1.4, -3.6), Vector3(24.8, -1.0, -2.4), 3.2, 1.5], "tra_5": [Vector3.ZERO, Vector3.ZERO, 3.2, 3.2],
	"fen": [Vector3(32.1, 2.6, 9.4), Vector3(38.9, -0.9, 11.2), 1.3, 0.0], "agn": [Vector3(31.0, 1.1, -0.3), Vector3(40.8, 0.2, 7.0), 1.8, 0.0],
	"not_0": [Vector3(24.0, -0.8, 25.6), Vector3(17.0, 0.4, 19.0), 0.1, 0.35], "not_1": [Vector3(24.0, -0.8, 25.6), Vector3(17.0, 0.4, 19.0), 0.1, 5.1], "not_2": [Vector3(17.4, -1.4, 25.2), Vector3(26.0, -1.6, 26.6), 0.1, 7.6],
	"giro_2": [Vector3.ZERO, Vector3.ZERO, 0.0, 2.4], "giro_7": [Vector3.ZERO, Vector3.ZERO, 0.0, 8.0], "giro_12": [Vector3.ZERO, Vector3.ZERO, 0.0, 16.9], "giro_14": [Vector3.ZERO, Vector3.ZERO, 0.0, 18.2], "giro_15": [Vector3.ZERO, Vector3.ZERO, 0.0, 19.35],
	"giro_19": [Vector3.ZERO, Vector3.ZERO, 0.0, 22.5], "giro_30": [Vector3.ZERO, Vector3.ZERO, 0.0, 34.0], "balcone": [Vector3(4.6, 5.2, -3.2), Vector3(22.0, 0.0, 6.0), 0.0, 60.0],
	"orma_3": [Vector3(14.73, 1.65, 0.1), Vector3(17.0, -0.4, -0.75), 4.2, 3.1], "orma_6": [Vector3(14.73, 1.65, 0.1), Vector3(17.0, -0.4, -0.75), 4.2, 6.2], "orma_v": [Vector3(16.2, 0.7, 0.3), Vector3(17.0, -0.5, -0.85), 4.2, 6.8], "orma_s": [Vector3(16.6, 1.0, 0.0), Vector3(17.0, -0.55, -0.8), 4.2, -1.0],
	"agn_2": [Vector3(31.0, 1.1, -0.3), Vector3(38.5, -0.7, 5.4), 0.95, 0.0], "agn_a": [Vector3(31.4, 4.2, -0.6), Vector3(35.6, -0.8, 3.2), 0.95, 0.0],
	"vacanza": [Vector3(9.4, 2.2, 1.6), Vector3(30.0, 1.9, 4.6), 4.2, 75.0], "orme_in": [Vector3(0.7, 1.6, 0.0), Vector3(2.2, 0.0, 1.5), 5.0, 75.0],
	"imbarco": [Vector3(21.6, -1.1, 27.0), Vector3(17.4, -2.0, 25.2), 0.1, 0.0], "arenato": [Vector3(36.6, 1.0, 12.4), Vector3(40.0, -0.6, 14.5), 1.3, 0.0], "arenato_b": [Vector3(39.4, 1.6, 9.2), Vector3(39.9, -0.6, 14.0), 1.3, 0.0],
	"giro_13": [Vector3.ZERO, Vector3.ZERO, 0.0, 15.6], "giro_14b": [Vector3.ZERO, Vector3.ZERO, 0.0, 17.75], "terr": [Vector3(4.2, 5.2, -9.2), Vector3(0.0, 4.4, -7.0), 0.0, 60.0], "terr_su": [Vector3(1.2, 5.2, -7.2), Vector3(12.0, 7.4, -9.0), 0.0, 60.0], "agn_v": [Vector3(35.6, 0.6, 3.2), Vector3(37.6, -0.4, 4.7), 0.95, 0.0],
	"giallo": [Vector3(11.0, 2.2, -1.4), Vector3(14.3, -0.8, -3.9), 4.2, 0.0],
	"lam_1": [Vector3(19.3, 1.5, -1.7), Vector3(43.0, 2.0, 9.0), 3.2, 0.6], "lam_2": [Vector3(32.1, 2.6, 9.4), Vector3(43.0, 0.5, 9.0), 1.3, 1.0], "lam_3": [Vector3(21.6, -1.1, 27.0), Vector3(43.0, 1.5, 9.0), 0.0, 2.0],
	"bello": [Vector3(25.3, -0.8, 26.7), Vector3(38.0, 1.8, 10.0), 0.1, 2.9], "bello_b": [Vector3(31.4, 1.1, -0.2), Vector3(41.0, 1.6, 7.4), 0.1, 2.9],
	"foglio_u": [Vector3(1.6, 5.1, -6.2), Vector3(0.05, 4.7, -6.0), 1.3, 0.0], "sca": [Vector3(34.5, 1.5, 9.0), Vector3(38.0, -0.9, 11.5), 1.8, 0.0], "tubo": [Vector3(34.6, 0.1, 19.6), Vector3(31.5, 0.3, 24.5), 0.6, 0.0], "lap": [Vector3(24.0, -0.8, 25.6), Vector3(21.0, 3.4, 12.0), 0.1, 7.6],
	"tubo_b": [Vector3(27.0, -0.6, 26.0), Vector3(20.0, 0.0, 27.8), 0.6, 0.0],
	"alto": [Vector3(2.0, 24.0, 34.0), Vector3(23.0, -2.0, 9.0), 4.2, 70.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	var cart := a[0]
	var quali: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray(["cart1"])
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	if z.sole == null:
		await z.pronta
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.make_current()
	if "alto" in quali:
		z.guscio.get_node("Soffitto").visible = false
	for n in quali:
		var v: Array = VISTE[n]
		z.sole.metti(v[2])
		cam.fov = float(Grafica.valore("fov"))
		if v[0] != v[1]:
			cam.look_at_from_position(v[0], v[1])
		z.lei.mostra(false)
		z.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
		if n.begins_with("lez"):
			z.lezione.a(v[3])
		var g := z.giro
		z.traghetto.set_physics_process(false)
		z.guscio.accendi_lucine(RapideGioco.LUCINE_DI_GIORNO if n in ["vacanza", "orme_in"] else 0.0)
		if v[2] > 0.0 and not n.begins_with("not") and z.giro.luce_lava.visible:
			g.luce_lava.visible = false
			g.luce_bocca.visible = false
			g.luce_gola.visible = false
			z.guscio.m_roccia.set_shader_parameter(&"lava", 0.0)
			z.guscio.fuoco(1.0)
			for f in z.guscio.fiamme:
				f.set_instance_shader_parameter(&"aria", 1.0)
			RegiaLuce.imposta_stato(&"rapide", &"viva", 0.0)
		cam.fov = 26.0 if n == "fen" else cam.fov
		z.agnellino.set_process(false)
		z.fenicotteri.set_process(n != "fen")
		if n.begins_with("tra"):
			z.traghetto.fase = [0, 0, 0, TraghettoRapide.Fase.SPINGE, TraghettoRapide.Fase.OFFRE, TraghettoRapide.Fase.VIAGGIO][int(n.get_slice("_", 1))]
			z.traghetto._t = v[3]
			z.traghetto._k = {"tra_3": 0.45, "tra_4": 0.0, "tra_5": 0.4}[n]
			z.traghetto._metti()
		if n.begins_with("orma") and v[3] >= 0.0:
			z.lezione.fatta = true
			z.orma.set_process(false)
			z.orma.a(v[3])
		if n.begins_with("lam"):
			if n == "lam_3":
				z.sole.metti(-3.4, 1.0)
				z.sole.forza = 0.06
				RegiaLuce.imposta_stato(&"rapide", &"nera", 0.0)
			z.sole.lampo(1.0, v[3])
		else:
			z.sole.lampo(0.0)
		if n.begins_with("bello"):
			z.giro._fatti[&"lampadina"] = true
			z.giro._bello(v[3])
		if n == "fen":
			z.fenicotteri._t = 1.0
			z.fenicotteri._yaw = z.fenicotteri._verso(v[0])
		if n.begins_with("agn"):
			z.agnellino.bambino.visible = true
			z.agnellino.controluce()
		if n.begins_with("not") or n == "lap" or n.begins_with("giro") or n == "balcone" or n.begins_with("terr"):
			z.sole.metti(-3.4, 1.0)
			z.sole.forza = 0.06
			if n == "not_0":
				z.sole.metti(0.1)
				z.sole.quota = -1.2
			RegiaLuce.imposta_stato(&"rapide", &"morta", 0.0)
			if n.begins_with("terr") or n == "balcone":
				g.metti(GiroRapide.SU)
				z.sole.metti(1.3, 0.55)
				z.sole.forza = 0.35
			g._notte(v[3] if n.begins_with("not") or n == "lap" else 30.0)
			RegiaLuce.imposta_stato(&"rapide", &"morta", 0.0)      # (senza la sfumata: se no la misura è a metà)
		for i in (45 if n in ["balcone", "not_1"] or n.begins_with("giro_1") else 10):
			if n.begins_with("tra"):
				z.traghetto._scena(1.0)
				if n == "tra_5":
					var c := z.traghetto.gommone.global_position
					z.traghetto.gommone.dito = Vector3(0.12, 0.2, 1.0)
					cam.look_at_from_position(c + Vector3(-0.3, 1.8, 0.1), c + Vector3(0.12, 0.1, 0.0))
			if n == "fen":
				z.fenicotteri.a_braccio(v[0], 0.0)
			if n.begins_with("giro"):
				g.metti(v[3])
				z.guscio.accendi_lucine(1.0 if v[3] > 21.6 and v[3] < 27.9 else 0.0)
				var e := g.posto() + Vector3.UP * 1.6
				var m := g.gommone.global_transform * Vector3(0, 0.95, 2.2)
				if v[3] > 21.6 or v[3] < 3.0:
					m = e + (g.gommone.global_basis * Vector3(0, -0.12, 1.0))
				if v[3] > 27.9:
					m = g.gommone.global_transform * Vector3(1.2, 0.7, 1.5)
				cam.look_at_from_position(e, m)
				# (qui non c'è un giocatore: l'occhio restava girato verso il bersaglio di partenza, col retro del globo in vista)
				z.lei.modello._guarda_qui = e
				z.lei.modello._bersaglio.global_position = e
			if n.begins_with("lez"):
				z.lezione.a(v[3])
			if n.begins_with("orma") and v[3] >= 0.0:
				z.orma.a(v[3])
			await get_tree().process_frame
			z._process(1.0)
		if n == "lap":
			g._lapilli.preprocess = 2.0
			g._lapilli.restart()
			for i in 4:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cart.path_join(n + ".jpg"), 0.92)
		print("salvato ", n, " chiamate ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangoli ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " texture MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576)
	get_tree().quit()
