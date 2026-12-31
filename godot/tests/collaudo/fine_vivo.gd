extends Node
## Il tunnel vivo coi materiali veri, la zona da sola e il giocatore vero: il film del finale, e lei che insegue guardata voltandosi. Si
## disegna solo quando si scatta, a gioco fermo; fra uno scatto e l'altro va solo la logica (scatti_finale.gd disegna tutto: su GitHub non
## finisce in un'ora).
## Uso: fine_vivo.gd <cartella> modo=finale [ogni=0.6] [a=33] [disegni=8]
##      fine_vivo.gd <cartella> modo=lei viste="30,12,-1;80,6,1;…" [assesta=4]
##        ogni vista: i metri lungo il tunnel, lei quanti metri dietro (negativi: davanti), la banchina (-1 o 1; 0 in mezzo al canale)
##      fine_vivo.gd <cartella> modo=presa viste="120,5,-1;300,5,1": lei prende davvero (la scena della morte, fino al nero)

var o := {}
var sala: SalaSottomarino
var p: Player
var cartella := ""
var _n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _passano(secondi: float) -> void:
	for i in int(secondi * 60.0):
		await get_tree().process_frame


func _scatta(nome: String) -> void:
	_n += 1
	var cam := get_viewport().get_camera_3d()
	print("SCATTO %02d_%s  occhi %s  %.0f s" % [_n, nome, cam.global_position.snappedf(0.01) if cam else Vector3.ZERO, Time.get_ticks_msec() / 1000.0])
	if DisplayServer.get_name() == "headless":
		return
	var fermo := get_tree().paused
	get_tree().paused = true
	Grafica.aggiorna_environment()
	_disegna(true)
	for i in int(o.get("disegni", "8")):
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%02d_%s.jpg" % [_n, nome]), 0.92)
	_disegna(false)
	get_tree().paused = fermo


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o.get("cartella", "user://fine_vivo")
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset("alto")
	_disegna(false)
	var radice := Node3D.new()
	radice.name = "ZonaSola"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	GameState.luci = GameState.Luci.BLACKOUT
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.water_pack.set_equipped(true, false)
	p.camera.make_current()
	sala = SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	radice.add_child(sala)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	_metti(sala.punto(sala.lunghezza()) + Vector3.UP * 1.0, 0.0, 0.0)
	sala.costruisci()
	await _passano(2.0)
	Grafica.applica_tutto()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for t: Tempesta in get_tree().root.find_children("*", "Tempesta", true, false):
		t.automatica = false
	await _passano(2.0)
	if o.get("modo", "finale") == "lei":
		await _lei()
	elif o["modo"] == "presa":
		await _presa()
	else:
		await _finale()
	print("FINE VIVO: %d scatti" % _n)
	print("RISULTATO: 1 controlli ok, 0 falliti")
	get_tree().quit()


func _metti(piedi: Vector3, yaw: float, pitch: float) -> void:
	p.teleport(piedi, yaw, pitch)
	p.camera.global_transform = p.get_aim_transform()


func _guarda(occhi: Vector3, mira: Vector3) -> void:
	var d := mira - occhi
	_metti(occhi - Vector3.UP * p.stand_eye_height, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


# --- il finale -----------------------------------------------------------------------------------------------------------------

func _finale() -> void:
	var L := sala.lunghezza()
	var d := sala.direzione(L)
	var sg := sala.piano + SalaSottomarino.SOGLIA
	var dentro := sala.punto(L) + d * 1.2
	dentro.y = sg + 0.05
	_metti(dentro, atan2(-d.x, -d.z), 0.0)
	p.process_mode = Node.PROCESS_MODE_INHERIT
	await _passano(1.0)
	await _scatta("stanza_vuota")
	p.teleport(dentro, atan2(d.x, d.z), 0.0)
	await _passano(0.7)
	await _scatta("verso_il_portello")
	var fase := ["chiude"]
	sala.fase_finale_cambiata.connect(func(f: String) -> void: fase[0] = f)
	sala.chiudi_portello()
	var ogni := float(o.get("ogni", "0.6"))
	var t := 0.0
	while t < float(o.get("a", "33")):
		await _passano(ogni)
		t += ogni
		await _scatta("%04.1f_%s" % [t, fase[0]])


# --- lei che insegue ------------------------------------------------------------------------------------------------------------

func _lei() -> void:
	sala.vantaggio = 0.0
	sala.carica_attiva = false
	sala.distanza_presa = 0.0
	sala.velocita_lei = 0.0
	sala.velocita_rincorsa = 0.0
	sala.mosse = null
	for r in String(o.get("viste", "30,12,-1;80,8,-1;160,5,1")).split(";", false):
		var c := r.split_floats(",")
		var s := c[0]
		var u := c[2] * (sala.canale + sala.banchina * 0.5)
		var piedi := sala.punto(s) + sala.destra(s) * u
		piedi.y = sala.piano if absf(c[2]) > 0.5 else sala.acqua - 0.3
		_metti(piedi, 0.0, 0.0)
		sala._s_bersaglio = s
		sala.lei_tunnel.via()
		sala.lei_stato = SalaSottomarino.Lei.VIA
		sala.insegui_da(s - c[1])
		await _passano(float(o.get("assesta", "4")))
		var occhio := sala.lei_tunnel.find_child("Medusa_Occhio", true, false) as Node3D
		var lei := sala.lei_tunnel.global_position
		var alta := lei + Vector3.UP * 2.2
		if occhio is MeshInstance3D and occhio.is_visible_in_tree():
			alta = lei.lerp((occhio.global_transform * (occhio as MeshInstance3D).get_aabb()).get_center(), 0.6)
		_guarda(piedi + Vector3.UP * p.stand_eye_height, alta)
		print("  a %.0f m, lei a %.1f m (in %s, visibile %s)" % [s, sala._s_bersaglio - sala.lei_s, lei.snappedf(0.1), sala.lei_tunnel.lei.visible])
		await _scatta("s%03d_a%.0f_%s" % [int(s), c[1], "sinistra" if c[2] < -0.5 else ("destra" if c[2] > 0.5 else "canale")])


# --- la presa -------------------------------------------------------------------------------------------------------------------

func _presa() -> void:
	for r in String(o.get("viste", "120,5,-1;300,5,1")).split(";", false):
		var c := r.split_floats(",")
		var s := c[0]
		var piedi := sala.punto(s) + sala.destra(s) * c[2] * (sala.canale + sala.banchina * 0.5)
		piedi.y = sala.piano + 0.02
		var d := sala.direzione(s)
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.input_enabled = true
		p.teleport(piedi, atan2(-d.x, -d.z), 0.0)
		await _passano(0.3)
		sala.mosse = null
		sala.carica_attiva = false
		sala._s_bersaglio = s
		sala.lei_tunnel.via()
		sala.lei_stato = SalaSottomarino.Lei.VIA
		sala.insegui_da(s - c[1])
		var t := 0.0
		while not GameState.is_dying and t < 12.0:
			await _passano(0.1)
			t += 0.1
		print("  a %.0f m: presa dopo %.1f s (%s)" % [s, t, GameState.last_death_cause])
		if not GameState.is_dying:
			await _scatta("s%03d_non_prende" % int(s))
			continue
		var q := 0.0
		while q < 2.5:
			await _scatta("s%03d_presa_%.2f" % [int(s), q])
			await _passano(0.2)
			q += 0.2
		var seq := GameState.get(&"_death_sequence") as Node
		if seq:
			seq.queue_free()
		GameState.is_dying = false
		await _passano(0.5)
