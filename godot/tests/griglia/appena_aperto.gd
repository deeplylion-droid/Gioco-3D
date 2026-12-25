extends "res://tests/griglia/prova_come_si_gioca.gd"
## «Continua» dal titolo (col tasto) e rinascita dopo una morte: quando il nero si apre c'è già tutto? Lo stato di ogni nodo al primo
## fotogramma in cui si vede qualcosa e 2 s dopo, a confronto: quello che compare, sparisce, si sposta o cambia luce. E le Polaroid già
## prese, gli oggetti salvati. Con SCATTI=<cartella> anche i due scatti.
## Uso: ... -- res://tests/griglia/appena_aperto.gd sala_buio,rapide,torre,tunnel

var _prima := {}


func _run() -> void:
	Game.come_nel_gioco = true
	Regista.attivo = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	if OS.get_environment("LEGGERO") == "1":
		for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
			Engine.set_meta(m, true)
	if _scatti != "":
		DirAccess.make_dir_recursive_absolute(_scatti)
	CodaSala.anche_ripartenze = OS.get_environment("INTERA") != "1"
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	for c in OS.get_cmdline_user_args()[1].split(","):
		print("\n== ", c)
		var d := MenuProva.istantanea(c)
		var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))
		f.close()
		GameState.reset_progress()
		get_tree().change_scene_to_file(TITOLO)
		await _f(90)
		var b := get_tree().current_scene.call(&"voci")[0] as Button
		b.grab_focus()
		await _f(5)
		for giu: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = giu
			Input.parse_input_event(e)
			await _f(3)
		await _f(30)
		if is_instance_valid(b) and b.is_inside_tree() and _coperto()[0] < 0.05:
			print("  il tasto Invio non ha preso «%s» (fuoco: %s, scena %s): lo premo da codice" % [b.name, get_viewport().gui_get_focus_owner(), get_tree().current_scene.name])
			b.pressed.emit()
		await _giro(c + "_continua", d)
		if OS.get_environment("MORTE") != "0":
			GameState.kill_player(&"medusa")
			await _f(5)
			await _giro(c + "_rinascita", d)
	print("FINITO")
	OS.kill(OS.get_process_id())


func _giro(nome: String, d: Dictionary) -> void:
	var t := 0
	var c := []
	var coda_a := -1
	var sc_vecchia: Variant = get_tree().current_scene
	while t < 60 * 200:
		await get_tree().process_frame
		t += 1
		var sc := get_tree().current_scene
		var p := GameState.player
		if CodaSala.attiva or not CodaSala.anche_ripartenze and (sc_vecchia == null or not is_instance_valid(sc_vecchia)):
			coda_a = t if CodaSala.attiva else maxi(coda_a, 1)
		if t % 600 == 0:
			print("   ... %d s: scena %s, muore %s, coda %s, coperto %s" % [t / 60, sc.scene_file_path if sc else "nessuna", GameState.is_dying, CodaSala.attiva, _coperto()])
		if sc == null or sc.scene_file_path != GameState.SCENA_SALA or p == null or not is_instance_valid(p) or not p.is_inside_tree():
			continue
		if GameState.is_dying and nome.ends_with("continua"):
			continue
		c = _coperto()
		if c[0] < 0.9 and not CodaSala.attiva and coda_a > 0:
			break
		if c[0] < 0.9 and coda_a > 0:
			print("  ATTENZIONE %s: schermo aperto con la coda ancora in corso (%s)" % [nome, c])
			break
	if c.is_empty():
		print("%s: MAI arrivati: scena %s, muore %s, coda %d" % [nome, get_tree().current_scene.scene_file_path if get_tree().current_scene else "nessuna", GameState.is_dying, coda_a])
		return
	print("%s: si vede dopo %d fotogrammi (coda finita al %d), coperto %.2f %s, pausa %s, ripristino %s" % [nome, t, coda_a, c[0], c[1], get_tree().paused, GameState.is_restoring()])
	var a := _stato()
	await _scatto(nome + "_0")
	await _f(20)
	var a2 := _stato()
	await _f(100)
	var b := _stato()
	await _scatto(nome + "_2s")
	_confronta(nome + ", primi 0,3 s", a, a2)
	_confronta(nome + ", da 0,3 a 2 s", a2, b)
	# le cose salvate
	var prese: Dictionary = d.get("collectibles", {})
	for g: String in prese:
		for id in prese[g]:
			if not GameState.has_collectible(StringName(g), StringName(id)):
				print("  MANCA fra le raccolte: %s %s" % [g, id])
	var conta := [0, 0]
	for n: Node in get_tree().current_scene.find_children("*", "Area3D", true, false):
		if n is PolaroidPhoto:
			var presa := PolaroidPhoto.trovata(n.photo)
			conta[int(presa)] += 1
			if presa and (n as Node3D).is_visible_in_tree():
				print("  POLAROID %d già presa ma ancora lì: %s" % [n.photo, n.get_path()])
	print("  Polaroid in scena: %d da prendere, %d già prese; raccolte in tutto %d" % [conta[0], conta[1], GameState.get_collected_count(&"polaroid")])
	var pos: Array = (d["player"] as Dictionary)["position"]
	print("  giocatore a %.2f m dal checkpoint, litri %.1f, luci %d (salvate %d)" % [GameState.player.global_position.distance_to(Vector3(pos[0], pos[1], pos[2])), GameState.player.water_pack.tank_amount if GameState.player.water_pack else 0.0,
			GameState.luci, int(d["luci"])])
	await _f(120)


func _scatto(nome: String) -> void:
	if _scatti == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_scatti.path_join(nome + ".jpg"), 0.92)
	print("salvato ", nome)


func _stato() -> Dictionary:
	var f := {}
	var sala := get_tree().current_scene
	for n: Node in sala.find_children("*", "Node3D", true, false):
		var v := n as Node3D
		if GameState.player.is_ancestor_of(v):
			continue
		var l := -1.0
		if v is Light3D:
			l = (v as Light3D).light_energy if v.is_visible_in_tree() else 0.0
		f[v.get_instance_id()] = [String(sala.get_path_to(v)), v.is_visible_in_tree(), v.global_position, l, v.get_class()]
	return f


func _confronta(nome: String, a: Dictionary, b: Dictionary) -> void:
	var qui := GameState.player.global_position
	var g := {}
	for i in b:
		var x: Array = b[i]
		var m := ""
		if not a.has(i):
			m = "NATO" if x[1] else ""
		elif x[1] != a[i][1]:
			m = "COMPARE" if x[1] else "SPARISCE"
		elif x[1] and x[2].distance_to(a[i][2]) > 0.5:
			m = "SI SPOSTA di %.1f m" % x[2].distance_to(a[i][2])
		elif x[3] >= 0.0 and absf(x[3] - a[i][3]) > maxf(0.5, 0.4 * a[i][3]):
			m = "LUCE %.1f -> %.1f" % [a[i][3], x[3]]
		if m == "" or x[2].distance_to(qui) > 30.0 or x[4] in ["AudioStreamPlayer3D", "Marker3D"]:
			continue
		g["%s %s (a %.0f m)" % [m, "/".join((x[0] as String).split("/").slice(0, 5)), x[2].distance_to(qui)]] = true
	for i in a:
		if not b.has(i) and a[i][1] and a[i][2].distance_to(qui) < 30.0 and a[i][4] != "AudioStreamPlayer3D":
			g["TOLTO %s" % "/".join((a[i][0] as String).split("/").slice(0, 5))] = true
	print("  %s: %d cambiamenti entro 30 m" % [nome, g.size()])
	for k: String in g.keys().slice(0, 40):
		print("     ", k)
