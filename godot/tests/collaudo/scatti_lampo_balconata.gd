extends Node
## Il lampo della balconata nella torre, dagli occhi di chi ha appena fatto il primo salto (visione «bambini e squalo»,
## intervento 2): primo colpo, buio, secondo colpo coi bambini aperti. Solo la struttura della torre e la balconata: dura
## circa un minuto (scatti_lampo_torre.gd, con la torre intera, sul renderer software non finisce in dieci).
## Uso: ... --script res://tests/run.gd -- res://tests/collaudo/scatti_lampo_balconata.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var out: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var scena := Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 75.0
	scena.add_child(cam)
	var torre := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as SalaTorre
	torre.costruzione_a_pezzi = true
	scena.add_child(torre)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	torre._modello(0)
	for i in 400:
		if torre._coda.is_empty():
			break
		(torre._coda.pop_front() as Callable).call()
	torre._prepara_dati()
	torre._balconata()
	cam.current = true
	var c := torre.b(torre.dati["balconata"]["centro"])
	var s := torre.b(torre.dati["balconata"]["primo_salto"])
	var viste := [[s + Vector3.UP * 1.62, c + Vector3.UP * 0.7, 75.0], [c + Vector3(0, 1.3, 0) + (s - c).normalized() * Vector3(1, 0, 1) * 3.2, c + Vector3.UP * 0.75, 60.0]]
	var luce := torre.get_node(^"LuceLampo") as OmniLight3D
	for i in 2:
		cam.fov = viste[i][2]
		cam.look_at_from_position(viste[i][0], viste[i][1], Vector3.UP)
		for aperti in 2:
			for bimbo: Bambino in torre._bambini:
				bimbo.visible = true
				bimbo.process_mode = Node.PROCESS_MODE_INHERIT
				bimbo.fissa(viste[i][0])
				bimbo._mostra(aperti == 1)
			luce.light_energy = 14.0 + 2.0 * aperti
			await _frames(10)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out.path_join("lampo_%d_%d.jpg" % [i, aperti]), 0.93)
			print("scatto ", i, aperti)
	get_tree().quit(0)
