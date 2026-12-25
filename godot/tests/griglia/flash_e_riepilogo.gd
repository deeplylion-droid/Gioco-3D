extends Node
## Il giro vero della foto: si scivola nel tubo fino al flash, la partita scatta la foto, l'istantanea del checkpoint la tiene, si perde la
## memoria (gioco chiuso), si riprende dall'istantanea e il riepilogo la mostra. Poi una partita nuova: il posto è vuoto.
## Uso (col renderer): ... -- res://tests/griglia/flash_e_riepilogo.gd <cartella>

var _ko := 0


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	_ko += int(not c)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vai.call_deferred()


func _vai() -> void:
	var dove := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(dove)
	# (solo lo schermo grande senza 3D: a disegno fermo del tutto le cose da disegnare si accumulavano, 13,6 GB)
	get_viewport().disable_3d = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	GameState.save_to_disk = false
	GameState.reset_progress()
	ok(not FotoSpeciali.ha(&"scivoli"), "partita nuova: la foto non c'è")
	get_tree().change_scene_to_file("res://scenes/test/inseguimento_prova.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 10:
		await get_tree().physics_frame
	var p := GameState.player
	var sala: SalaInseguimento = get_tree().current_scene.get_node("SalaInseguimento")
	sala.comparsa = PackedFloat32Array([999.0, 999.0, 999.0])
	var serp := sala.serp
	var quale := ""
	var a := 0.0
	for t: String in serp.tubi:
		var b := serp._binario_di(serp.tubi[t])
		for tr in b.tratti:
			if String(tr.get("evento", "")) == "flash":
				quale = t
				a = float(tr["s0"])
	print("flash nel tubo %s a %.1f m" % [quale, a])
	var visto := [false]
	serp.evento.connect(func(n: String, _t: Dictionary):
		if n == "flash":
			visto[0] = true)
	p.teleport(serp.tubi[quale]["prima"][3])
	serp.entra(p, quale, maxf(a - 30.0, 1.0), 12.0)
	for i in 1200:
		if visto[0]:
			break
		serp.corda.distanza = maxf(serp.corda.distanza, 14.0)
		await get_tree().physics_frame
	ok(visto[0], "scivolando si passa dal flash")
	# (il giocatore si ferma qui: sul renderer software la foto ci mette qualche fotogramma lungo)
	serp.set_physics_process(false)
	p.set_physics_process(false)
	for m: GeometryInstance3D in get_tree().current_scene.find_children("*", "GeometryInstance3D", true, false):
		if not serp.foto or not serp.foto.is_ancestor_of(m):
			m.visible = false
	for i in 60:
		await get_tree().process_frame
		if serp.foto and serp.foto.texture:
			break
	ok(serp.foto != null and serp.foto.texture != null, "il flash ha scattato la foto")
	ok(FotoSpeciali.ha(&"scivoli"), "la partita la tiene")
	# il checkpoint dopo: l'istantanea vera
	var i_nodo := get_node(^"/root/Game/Interfaccia")
	ok(i_nodo.is_in_group(&"persist"), "Interfaccia sta fra gli oggetti che si salvano")
	var chiave: String = GameState.persist_key(i_nodo)
	var salvato: Dictionary = JSON.parse_string(JSON.stringify(i_nodo.save_state()))
	print("salvato: %s = %s" % [chiave, salvato])
	Interfaccia.memoria.clear()
	FotoSpeciali._cache.clear()
	ok(not FotoSpeciali.ha(&"scivoli"), "gioco chiuso: niente in memoria")
	i_nodo.load_state(salvato)
	ok(FotoSpeciali.ha(&"scivoli"), "Continua: la foto torna")
	await _pagina(dove + "/riepilogo_vero.png", true)
	GameState.reset_progress()
	await _pagina(dove + "/riepilogo_nuova.png", false)
	print("RISULTATO: %d falliti" % _ko)
	OS.kill(OS.get_process_id())


func _pagina(file: String, piena: bool) -> void:
	var r := RiepilogoCapitolo.mostra(self)
	var t := 0.0
	while t < 8.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	ok(r.posti[1].has_node(^"Foto") == piena, "riepilogo: il posto di stanotte %s" % ("ha la foto" if piena else "è vuoto"))
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
	print("salvato ", file)
	r.free()
