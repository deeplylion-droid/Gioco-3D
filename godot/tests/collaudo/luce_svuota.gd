extends Node
## Collaudo 0.5.0 (unione d7bad508): la luce rosa che gira sotto le pozze mentre si comincia a svuotare un colore, col
## renderer vero, nella stanza delle pozze vera costruita a pezzi (come luce_pozze.gd). LS:. Lei sveglia, non letale;
## tolto il turchese (la luce gira), il giocatore in piedi sulla passerella; quando la luce passa sotto una pozza viola si
## comincia a svuotare il viola (EnigmaPozze._comincia, come l'aspirazione). Per 3 s di gioco, ogni 6 fotogrammi: dove sta la
## luce, quanto è accesa, sotto che pozza (colore, piena, si svuota); scatto dagli occhi quando è accesa sotto una pozza
## che si svuota o vuota, e uno ogni 30 fotogrammi.
## Criterio del coordinatore (candidata finale): dal comando l'energia non cresce mai, a zero entro 1,0 s di gioco, nessuna
## riaccensione prima del tratto nuovo, il tratto nuovo da una pozza piena e mai sotto pozze tolte, che si svuotano o non
## piene. Modo "gira" (la luce che passa sotto il viola) o "ferma" (la luce ferma sotto una pozza viola fra due tratti).
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/luce_svuota.gd <cartella> [gira|ferma]

var cart := ""
var e: EnigmaPozze
var g: Player
var _f0 := 0


func _ready() -> void:
	_run.call_deferred()


func _tg() -> float:
	return (Engine.get_physics_frames() - _f0) / 60.0


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	print("LS: scatto %s" % nome)


func _pozza(q: Vector3) -> Array:
	for t: WaterTank in e.pozze():
		var l := t.to_local(q)
		if absf(l.x) <= t.inner_size.x * 0.5 and absf(l.z) <= t.inner_size.z * 0.5:
			var c := String(t.get_meta(&"colore_pozza", ""))
			var st := "piena"
			if c in e.svuotando:
				st = "si svuota"
			elif c in e.tolti or t.fill < e.pieno - 0.05:
				st = "vuota" if t.fill < 0.05 else "non piena"
			return [t, c, st]
	return [null, "", "sotto il grigliato"]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	poz.name = "StanzaPozze"
	poz.set(&"costruzione_a_pezzi", true)
	add_child(poz)
	await poz.call(&"costruisci_a_pezzi")
	e = poz.find_child("EnigmaPozze", true, false) as EnigmaPozze
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var lei := e.lei
	lei.letale = false
	lei.acqua.letale = false
	lei.acqua.prima_volta_dimostrativa = false
	lei.prima_attesa = 0.5
	# in piedi sulla passerella sud, guardando le pozze (20 gradi in giù)
	g.teleport(e.to_global(Vector3(0, 0.05, 3.35)), 0.0, 0.0)
	await get_tree().physics_frame
	g.look_at_point(g.camera.global_position + (e.global_position - g.global_position).normalized() * 2.0 + Vector3.DOWN * 0.73)
	# tolto il turchese: lei si sveglia
	e.call(&"_comincia", "turchese")
	for i in 60 * 15:
		await get_tree().physics_frame
		if "turchese" in e.tolti:
			break
	print("LS: tolto il turchese %s; LeiPozze %s" % ["turchese" in e.tolti, lei.nome_fase()])
	var modo := OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else "gira"
	print("LS: modo %s" % modo)
	RenderingServer.render_loop_enabled = false
	var partito := false
	var ferma_n := 0
	var ultima := Vector3.INF
	var colore := "viola"
	var passerella := g.global_position
	var guardo := g.camera.global_transform
	var fuori := false
	var t_fuori := 0
	# (ferma: la luce resta accesa e ferma all'ultima pozza del tratto quando lei non può ripartire. Col giocatore fuori
	# dalla zona se ne va (AcquaDiLei.lascia); resta invece se lei è «altrove»: una lei in scena da un'altra parte, il
	# gruppo LEI_IN_SCENA, come quando un altro specchio o una scena la usa. Si mette una lei finta in quel gruppo mentre la
	# luce è in un tratto, e la si toglie subito dopo il comando. L'agnellino spento: non c'entra.)
	var finta: Node3D = null
	if modo == "ferma":
		for ag in e.find_children("*", "AgnellinoPozze", true, false):
			ag.set(&"attivo", false)
	for i in 60 * 240:
		await get_tree().physics_frame
		if modo == "ferma":
			t_fuori += 1
			if finta == null and t_fuori > 120 and lei.acqua.in_giro():
				finta = Node3D.new()
				finta.name = "LeiFintaAltrove"
				add_child(finta)
				finta.global_position = passerella + Vector3(0, 0, 30.0)
				finta.add_to_group(AcquaDiLei.LEI_IN_SCENA)
				fuori = true
				t_fuori = 0
			elif finta != null and t_fuori > 60 * 20:
				finta.queue_free()
				finta = null
				fuori = false
				t_fuori = 0
		var l := AcquaDiLei._luce
		if l == null or not l.is_visible_in_tree() or l.light_energy < 0.3:
			ferma_n = 0
			ultima = Vector3.INF
			continue
		var pz := _pozza(l.global_position)
		var mosso := l.global_position.distance_to(ultima) if ultima != Vector3.INF else 1.0
		ultima = l.global_position
		ferma_n = ferma_n + 1 if mosso < 0.002 else 0
		if modo == "gira" and pz[1] == "viola" and lei.acqua.fase == AcquaDiLei.Fase.LONTANA and mosso > 0.002:
			partito = true
			break
		if modo == "ferma" and fuori and ferma_n >= 30 and (pz[1] == "viola" or pz[1] == "arancione") and pz[2] == "piena" \
				and lei.acqua.fase == AcquaDiLei.Fase.LONTANA:
			colore = pz[1]
			partito = true
			break
	if not partito:
		print("LS: la luce non passa (o non si ferma) sotto il viola o l'arancione in 240 s")
		get_tree().quit()
		return
	if modo == "ferma":
		print("LS: la luce è ferma da %d fotogrammi (in giro %s, lei altrove %s) sotto la pozza %s" % [ferma_n, lei.acqua.in_giro(), lei.acqua.lei_altrove(), colore])
	RenderingServer.render_loop_enabled = true
	_f0 = Engine.get_physics_frames()
	var l0 := AcquaDiLei._luce
	print("LS: la luce è sotto %s (%s, %s), energia %.2f: comincia a svuotarsi il %s" % [_pozza(l0.global_position)[0].name, colore, "ferma" if modo == "ferma" else "in giro", l0.light_energy, colore])
	await _scatta("%s_0_luce_sotto_il_%s_prima" % [modo, colore])
	e.call(&"_comincia", colore)
	# (la lei finta se ne va subito dopo il comando: se la luce restasse lì, lei ripartirebbe da quella pozza)
	if finta:
		finta.free()
		finta = null
	var n := 0
	var prima := l0.light_energy
	var salite := 0
	var t_zero := -1.0
	var riaccese_presto := 0
	var t_nuovo := -1.0
	var nuovo_da := ""
	var male_dopo := 0
	var guizzo_max := 0.0
	while _tg() < 4.0:
		await get_tree().physics_frame
		n += 1
		var l := AcquaDiLei._luce
		var acc := l != null and l.is_visible_in_tree() and l.light_energy > 0.01
		var en := l.light_energy if acc else 0.0
		var pz := _pozza(l.global_position)
		var nota := ""
		if t_zero < 0:
			# dal comando allo zero: mai in salita
			if en > prima + 0.001:
				salite += 1
				guizzo_max = maxf(guizzo_max, en - prima)
				nota = " SALITA"
			if en <= 0.01:
				t_zero = _tg()
				nota += " ZERO"
		elif t_nuovo < 0 and acc:
			# riaccesa: il tratto nuovo. Da una pozza piena, e lontano dall'inizio
			t_nuovo = _tg()
			nuovo_da = "%s %s %s" % [pz[0].name if pz[0] else "-", pz[1], pz[2]]
			nota = " TRATTO NUOVO"
			if pz[2] != "piena":
				riaccese_presto += 1
				nota += " DA UNA POZZA NON PIENA"
		elif t_nuovo >= 0 and acc and pz[2] != "piena" and pz[2] != "sotto il grigliato":
			male_dopo += 1
			nota = " SOTTO UNA POZZA NON PIENA"
		prima = en
		if n % 6 == 0 or nota != "":
			print("LS: +%.2f s luce %s, energia %.3f, sotto %s %s %s, motore %s, LeiPozze %s%s" % [_tg(), "accesa" if acc else "spenta", en,
					pz[0].name if pz[0] else "-", pz[1], pz[2], AcquaDiLei.Fase.keys()[lei.acqua.fase], lei.nome_fase(), nota])
		if nota != "" or n % 15 == 0:
			await _scatta("%s_%03d_%s%s" % [modo, n, pz[0].name if pz[0] else "grigliato", nota.replace(" ", "_").to_lower()])
	var esito := []
	if salite > 0:
		esito.append("energia in salita in %d fotogrammi (guizzo massimo %.3f)" % [salite, guizzo_max])
	if t_zero < 0 or t_zero > 1.0:
		esito.append("a zero a %s (oltre 1,0 s)" % ("%.2f s" % t_zero if t_zero >= 0 else "mai"))
	if riaccese_presto > 0:
		esito.append("il tratto nuovo parte da una pozza non piena (%s)" % nuovo_da)
	if male_dopo > 0:
		esito.append("%d fotogrammi del tratto nuovo sotto pozze non piene" % male_dopo)
	print("LS: %s: energia mai in salita %s, a zero a %s, tratto nuovo a %s da %s, fotogrammi del tratto nuovo sotto pozze non piene %d" % [modo,
			salite == 0, "%.2f s" % t_zero if t_zero >= 0 else "mai", "%.2f s" % t_nuovo if t_nuovo >= 0 else "mai", nuovo_da, male_dopo])
	print("LS: %s" % ("DIFETTO " + "; ".join(PackedStringArray(esito)) if not esito.is_empty() else "nessun difetto"))
	print("LS: finito")
	get_tree().quit()
