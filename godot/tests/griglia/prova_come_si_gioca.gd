extends Node
## Il gioco com'è per chi gioca (Game.come_nel_gioco: Regista, «Ti cerca», gesti delle mani, risveglio col prologo, soglia d'apertura
## accesi), e che cosa si vede: ogni secondo di gioco scrive quanto è coperto lo schermo e se i comandi rispondono. Le prove di prima
## guardavano solo i comandi: un «Continua» rimasto nero per sempre risultava verde (25 dicembre).
##   XDG_DATA_HOME=<cartella vuota> godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- \
##      res://tests/griglia/prova_come_si_gioca.gd [nuova,morti,<partenza>[+notti],...]
## Con uno schermo e SCATTI=<cartella>: anche uno scatto ogni secondo di gioco dalla ripresa in poi (PRESET=basso di serie).
## Riuscita: schermo libero e comandi in mano insieme, per almeno 3 secondi di fila.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const TITOLO_FERMO := 240.0        # secondi di gioco, dopo il caricamento, oltre i quali è bloccato
var _ok := 0
var _ko := 0
var _n := 0
var _scatti := OS.get_environment("SCATTI")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	Game.come_nel_gioco = true
	Regista.attivo = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	# LEGGERO=1: senza preparare torre ed effetti dietro la schermata di caricamento (col renderer software non ci stava in memoria)
	if OS.get_environment("LEGGERO") == "1":
		for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
			Engine.set_meta(m, true)
	if _scatti != "":
		DirAccess.make_dir_recursive_absolute(_scatti)
		Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "basso")
	var a := OS.get_cmdline_user_args()
	var casi: PackedStringArray = (a[1] if a.size() > 1 else "nuova,morti,risalita,torre+3,tunnel").split(",")
	for c in casi:
		print("\n== ", c)
		match c:
			"nuova":
				await _nuova()
			"morti":
				for causa: StringName in [&"generico", &"medusa", &"caduta"]:
					await _morte(causa)
			_:
				await _continua(c.get_slice("+", 0), int(c.get_slice("+", 1)) if c.contains("+") else 0)
	print("RISULTATO: %d ok, %d falliti" % [_ok, _ko])
	Game.come_nel_gioco = false
	Game.esci(1 if _ko > 0 else 0)


func _nuova() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	await _f(60)
	get_tree().current_scene.call(&"_avvia_nuova_partita")
	await _aspetta("partita nuova dal titolo")


func _continua(id: String, notti: int) -> void:
	var d := MenuProva.istantanea(id)
	if notti > 0:
		d["visto"] = float(Time.get_unix_time_from_system()) - notti * 86400
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	await _f(60)
	var v: Array = get_tree().current_scene.call(&"voci")
	if String((v[0] as Button).name) != "Continua":
		_esito(false, "%s: nel titolo c'è Continua" % id)
		return
	(v[0] as Button).pressed.emit()
	await _aspetta("Continua da %s, %d notti" % [id, notti])
	if GameState.player and GameState.player.water_pack:
		print("  tanica: %.1f litri su %.0f " % [GameState.player.water_pack.tank_amount, GameState.player.water_pack.tank_capacity])
	var viste := int(Interfaccia.memoria.get("notti", 0))
	_esito(viste == notti, "%s: le notti di assenza contate al risveglio sono %d (attese %d)" % [id, viste, notti])


func _morte(causa: StringName) -> void:
	if GameState.player == null:
		_esito(false, "morte %s: non c'è un giocatore" % causa)
		return
	GameState.kill_player(causa)
	await _f(2)
	await _aspetta("morte «%s» e ripartenza" % causa)


## Che cosa copre lo schermo adesso: [quanto (0-1), che cosa].
func _coperto() -> Array:
	var quanto := 0.0
	var cosa := []
	var v := get_tree().root.get_node_or_null(^"Dissolvenza") as Dissolvenza
	if v and not v.is_queued_for_deletion() and v.opacita() > 0.01:
		quanto = v.opacita()
		cosa.append("velo %.2f" % v.opacita())
	var schermo := get_viewport().get_visible_rect().size
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c is Palpebre:
			if c.is_visible_in_tree():
				var p := 1.0 - smoothstep(0.1, 0.95, (c as Palpebre).apertura)
				if p > 0.01:
					cosa.append("palpebre %.2f" % p)
				quanto = maxf(quanto, p)
			continue
		if not (c is ColorRect or c is TextureRect or c is Panel) or not c.is_visible_in_tree() or c.material != null \
				or c.size.x * c.get_global_transform().get_scale().x < schermo.x * 0.95 or c.size.y * c.get_global_transform().get_scale().y < schermo.y * 0.95:
			continue
		var al := (c as ColorRect).color.a if c is ColorRect else 1.0
		var q: Node = c
		al *= c.self_modulate.a
		while q is CanvasItem:
			al *= (q as CanvasItem).modulate.a
			q = q.get_parent()
		if al > 0.05:
			cosa.append("%s %.2f" % [String(get_tree().root.get_path_to(c)).right(60), al])
			quanto = maxf(quanto, al)
	return [quanto, cosa]


func _aspetta(che: String) -> void:
	var t0 := Time.get_ticks_msec()
	var t := 0.0
	var libero := 0.0
	var passo := 0.0
	var ultima := ""
	var spot := false
	var dentro := false
	while Time.get_ticks_msec() - t0 < 1500000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var p := GameState.player
		if s == null:
			continue
		if not spot and not get_tree().root.find_children("*", "LettoreSpot", true, false).is_empty():
			spot = true
			await _f(60)
			_tasto(true)
			await _f(120)
			_tasto(false)
			print("  (spot saltato)")
			continue
		if not dentro:
			# (nel caricamento la scena cambia sotto: sempre quella di questo fotogramma)
			dentro = s.scene_file_path == GameState.SCENA_SALA and p != null and is_instance_valid(p) and p.is_inside_tree()
			if dentro:
				print("  la sala c'è dopo %.0f s veri" % ((Time.get_ticks_msec() - t0) / 1000.0))
			continue
		t += 1.0 / 60.0
		passo += 1.0 / 60.0
		var comandi := is_instance_valid(p) and p.is_inside_tree() and p.input_enabled and not GameState.is_dying
		if passo < 1.0:
			continue
		passo = 0.0
		var c := _coperto()
		var riga := "coperto %.2f %s · comandi %s · pausa %s" % [c[0], c[1], "sì" if comandi else "no", get_tree().paused]
		if riga != ultima:
			print("  %5.0f s  %s" % [t, riga])
			ultima = riga
		if _scatti != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%03d_%s_%03d.jpg" % [_scatti, _n, che.validate_filename().replace(" ", "_").left(24), int(t)], 0.88)
			_n += 1
			print("salvato %d" % _n)
		# (sotto 0,25: i bordi scuri dell'inseguimento non sono un velo)
		libero = libero + 1.0 if comandi and c[0] < 0.25 and not get_tree().paused else 0.0
		if libero >= 4.0:
			_esito(true, "%s: schermo libero e comandi in mano dopo %.0f s di gioco" % [che, t - 3.0])
			return
		if t > TITOLO_FERMO:
			break
	_esito(false, "%s: dopo %.0f s di gioco %s" % [che, t, ultima])


func _esito(si: bool, che: String) -> void:
	if si:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok     " if si else "FALLITO", che])


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tasto(giu: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.physical_keycode = KEY_SPACE
	e.pressed = giu
	Input.parse_input_event(e)
