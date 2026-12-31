extends Node
## Una partita di chi ha fretta, da un processo nuovo: si preme appena compare il titolo, lo spot si salta appena parte, e si gioca finché in
## sottofondo non si carica più niente. Continuando una partita si muore anche una volta, e si riparte. La lancia tante volte di fila
## tools/ci/robustezza.sh, coi thread di chi gioca: nessuna deve restare ferma.
## Uso: ... run.gd -- res://tests/squadre/tecnica/partita_di_fretta.gd nuova|continua|f9 [numero del giro]
##   «continua» e «f9» cambiano zona a ogni giro (MenuProva.PARTENZE). Un giro su tre aspetta un po' prima di premere e prima di saltare lo spot:
##   i thread si incrociano in momenti diversi.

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
	Game.come_nel_gioco = true
	Regista.attivo = true
	Grafica.salva_su_disco = false
	PrecaricaSala.anche_nelle_prove = true
	for f: String in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp", GameState.RISERVA]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var zone := MenuProva.disponibili().map(func(p: Dictionary) -> String: return p["id"]).filter(func(id: String) -> bool: return id != "inizio")
	var zona: String = zone[(giro - 1) % zone.size()] if cosa != "nuova" else ""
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
		"nuova":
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
	var giocato := await _quiete()
	var testo := "PARTITA %s %s: premuto dopo %d ms, si gioca dopo %d ms; in sottofondo ancora %d ms, fotogramma più lungo %d ms" % [cosa, zona if zona != "" else "-",
			ritardi[0], visto - ritardi[1] if cosa == "nuova" else visto, giocato[0], giocato[1]]
	if cosa != "nuova":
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


## La sala c'è, il giocatore anche, e lo schermo non è più nero.
func _in_gioco() -> void:
	while _scena() != GameState.SCENA_SALA or not is_instance_valid(GameState.player) or CodaSala.attiva \
			or get_tree().root.get_node_or_null(^"SogliaCaricamento") != null or Dissolvenza.di(get_tree()).opacita() > 0.98:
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
