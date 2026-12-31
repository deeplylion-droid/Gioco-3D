extends Node
## Una partita di chi ha fretta, da un processo nuovo: si preme appena compare il titolo, lo spot si salta appena parte, e si gioca finché in
## sottofondo non si carica più niente. Continuando una partita si muore anche una volta, e si riparte. La lancia tante volte di fila
## tools/ci/robustezza.sh, coi thread di chi gioca: nessuna deve restare ferma.
## Uso: ... run.gd -- res://tests/squadre/tecnica/partita_di_fretta.gd nuova|corsa|continua|f9 [numero del giro]
##   «continua» e «f9» cambiano zona a ogni giro (MenuProva.PARTENZE). Un giro su tre aspetta un po' prima di premere e prima di saltare lo spot:
##   i thread si incrociano in momenti diversi. «corsa»: una partita nuova, e appena si vede il gioco di corsa nella sala pompe; nei giri pari
##   si parte solo quando in sottofondo non c'è più niente, e il confronto dice se è il sottofondo a rallentare.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
## Quanto si resta in gioco senza niente in corso prima di dire che ha finito (s), e quanto si aspetta al massimo.
const QUIETE := 1.5
const MASSIMO := 60.0

var _peggiore := 0
var _prima := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _process(_delta: float) -> void:
	var ora := Time.get_ticks_msec()
	_peggiore = maxi(_peggiore, ora - _prima)
	_prima = ora


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cosa := a[1]
	var giro := int(a[2]) if a.size() > 2 else 1
	Game.pause_on_focus_loss = false
	Game.come_nel_gioco = cosa != "corsa"      # (di corsa si parte subito, senza il risveglio)
	Regista.attivo = true
	Grafica.salva_su_disco = false
	PrecaricaSala.anche_nelle_prove = true
	for f: String in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp", GameState.RISERVA]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var zone := MenuProva.disponibili().map(func(p: Dictionary) -> String: return p["id"]).filter(func(id: String) -> bool: return id != "inizio")
	var nuova := cosa in ["nuova", "corsa"]
	var zona: String = zone[(giro - 1) % zone.size()] if not nuova else ""
	if cosa == "continua":
		var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(MenuProva.istantanea(zona)))
		f.close()
	seed(giro)
	var ritardi := [randi() % 4000, randi() % 2500] if giro % 3 == 0 else [0, 0]
	get_tree().change_scene_to_file(TITOLO)
	while _scena() != TITOLO:
		await get_tree().process_frame
	await _aspetta(ritardi[0])
	var t := Time.get_ticks_msec()
	match cosa:
		"nuova", "corsa":
			get_tree().current_scene.call(&"nuova_partita")
			while _spot() == null:
				await get_tree().process_frame
			await _aspetta(ritardi[1])
			if _spot():
				_spot().call(&"_fine")
		"continua":
			get_tree().current_scene.call(&"continua")
		"f9":
			get_tree().current_scene.call(&"_parti_prova", zona)
	await _in_gioco()
	var visto := Time.get_ticks_msec() - t
	var corsa := ""
	if cosa == "corsa":
		if giro % 2 == 0:
			await _quiete()
		corsa = await _corsa() + (" (partito a sottofondo finito)" if giro % 2 == 0 else "")
	var giocato := await _quiete()
	var testo := "PARTITA %s %s: premuto dopo %d ms, si gioca dopo %d ms; in sottofondo ancora %d ms, fotogramma più lungo %d ms" % [cosa, zona if zona != "" else "-",
			ritardi[0], visto - ritardi[1] if nuova else visto, giocato[0], giocato[1]] + corsa
	if not nuova:
		var vecchio := GameState.player.get_instance_id()
		t = Time.get_ticks_msec()
		GameState.kill_player(&"prova")
		if not GameState.is_dying:
			printerr("  FALLITO qui non si riesce a morire: %s" % zona)
			Game.esci(1)
			return
		await _aspetta(300)
		for n in GameState.get_children():
			if n is DeathSequence:
				n.call(&"skip")
		while not is_instance_valid(GameState.player) or GameState.player.get_instance_id() == vecchio:
			await get_tree().process_frame
		await _in_gioco()
		visto = Time.get_ticks_msec() - t
		giocato = await _quiete()
		testo += "; morto, si rigioca dopo %d ms, in sottofondo ancora %d ms, fotogramma più lungo %d ms" % [visto, giocato[0], giocato[1]]
	print(testo)
	Game.esci(0)


## Di corsa nella sala pompe nei secondi in cui in sottofondo si carica di più. Più in fretta non ci arriva nessuno: dalla sala vera in mezzo ci sono
## il risveglio, gli spogliatoi e la piscina da svuotare.
func _corsa() -> String:
	var tec := get_tree().current_scene.get_node(^"Tecnici") as Node3D
	var p := GameState.player
	var t := Time.get_ticks_msec()
	_peggiore = 0
	p.teleport(tec.to_global(Vector3(4.0, 0.1, 0.3)), -PI * 0.5, 0.0)
	# (non coi passi di strada_passi.gd: nomina mezzo gioco, e a caricarlo qui si fermerebbe tutto per colpa della prova)
	Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	for q: Vector3 in [Vector3(16.0, 0, 0.3), Vector3(23.0, 0, 0.0), Vector3(27.0, 0, 0.0), Vector3(31.0, 0, 0.0)]:
		var meta := tec.to_global(q)
		while Vector2(meta.x - p.global_position.x, meta.z - p.global_position.z).length() > 0.5 and Time.get_ticks_msec() - t < 30000:
			p.set_look(atan2(p.global_position.x - meta.x, p.global_position.z - meta.z), 0.0)
			await get_tree().physics_frame
		if Vector2(meta.x - p.global_position.x, meta.z - p.global_position.z).length() > 0.5:
			printerr("  FALLITO nella corsa ci si ferma in %s, andando verso %s" % [tec.to_local(p.global_position), q])
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var testo := "; di corsa nella sala pompe in %d ms, fotogramma più lungo %d ms, in sottofondo %s" % [Time.get_ticks_msec() - t, _peggiore,
			"si carica ancora" if Game.caricamenti_in_corso() else "niente"]
	return testo


func _scena() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene else ""


func _spot() -> Node:
	for n in get_tree().root.get_children():
		if n is LettoreSpot and not n.is_queued_for_deletion():
			return n
	return null


func _aspetta(ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await get_tree().process_frame


## La sala c'è, il giocatore anche, e lo schermo non è più nero (neanche del nero di chi è appena morto).
func _in_gioco() -> void:
	while _scena() != GameState.SCENA_SALA or not is_instance_valid(GameState.player) or CodaSala.attiva \
			or get_tree().root.get_node_or_null(^"SogliaCaricamento") != null or Dissolvenza.di(get_tree()).opacita() > 0.98 \
			or GameState.get_children().any(func(n: Node) -> bool: return n is DeathSequence and (n.get(&"_black") as ColorRect).color.a > 0.98):
		await get_tree().process_frame


## Si gioca finché non c'è più niente in corso: [per quanto, il fotogramma più lungo] (ms).
func _quiete() -> Array:
	var t := Time.get_ticks_msec()
	var fermo := t
	_peggiore = 0
	while Time.get_ticks_msec() - fermo < QUIETE * 1000.0 and Time.get_ticks_msec() - t < MASSIMO * 1000.0:
		await get_tree().process_frame
		if Game.caricamenti_in_corso():
			fermo = Time.get_ticks_msec()
	return [fermo - t, _peggiore]
