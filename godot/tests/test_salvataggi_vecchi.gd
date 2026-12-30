extends Node
## Chi ha giocato una versione vecchia continua da dov'era: i salvataggi della 0.6.1 (quelli veri delle sue partenze, in
## tests/scene/salvataggi_061) e quelli della 0.8 si riaprono da «Continua», con la schermata di caricamento, al posto giusto, con le luci,
## lo zaino, l'acqua e le Polaroid di allora. Le due stampe in più della 0.8 restano nell'album.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_salvataggi_vecchi.gd [id,id]

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const CARTELLA := "res://tests/scene/salvataggi_061/"
const DELLA_061 := ["sala_pompe", "risalita", "fiume", "pozze", "sala_buio", "torre", "inseguimento", "tunnel"]

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok   " if c else "FALLITO", cosa])


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = true
	Grafica.salva_su_disco = false
	var solo: PackedStringArray = OS.get_cmdline_user_args()[1].split(",") if OS.get_cmdline_user_args().size() > 1 else PackedStringArray()
	for id: String in DELLA_061:
		if solo.is_empty() or id in solo:
			print("== 0.6.1: ", id)
			await _continua(id, JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + id + ".json")))
	if solo.is_empty() or "stampe" in solo:
		print("== 0.8: le due stampe")
		# (la 0.8 le segnava fra le cose dell'interfaccia; le immagini stanno in user://foto)
		var d := MenuProva.istantanea("torre")
		d["objects"]["/root/Game/Interfaccia"] = {"foto_palco": true, "gesto_corri": true, "partita": "1"}
		var im := Image.create(FotoSpeciali.LATO, FotoSpeciali.LATO, false, Image.FORMAT_RGB8)
		DirAccess.make_dir_recursive_absolute(FotoSpeciali.CARTELLA)
		FotoSpeciali.incornicia(im).save_jpg(FotoSpeciali.CARTELLA + "palco.jpg")
		check(not FotoSpeciali.ha(&"palco"), "prima di continuare non c'è nessuna stampa")
		await _continua("torre", d)
		check(FotoSpeciali.elenco() == [&"palco"], "la foto dal palco di allora è nell'album (%s)" % [FotoSpeciali.elenco()])
		FotoSpeciali.tieni(&"scivoli", FotoSpeciali.incornicia(im))
		GameState.capture_snapshot("prova", 9999, Transform3D.IDENTITY)
		var salvato := GameState.salvataggio()
		GameState.prepara_ripresa(salvato)
		check(FotoSpeciali.elenco() == [&"palco", &"scivoli"], "e con quella nuova passa ai salvataggi dopo (%s)" % [FotoSpeciali.elenco()])
		GameState.reset_progress()
		check(FotoSpeciali.elenco().is_empty(), "una partita nuova non ne ha")
		for id in FotoSpeciali.TUTTE:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(FotoSpeciali.CARTELLA + id + ".jpg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _continua(id: String, d: Dictionary) -> void:
	RisalitaGioco.deposito_attivo = false
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	for i in 20:
		await get_tree().process_frame
	var voci: Array = get_tree().current_scene.call(&"voci")
	check(String((voci[0] as Button).name) == "Continua", "%s: nel titolo c'è Continua" % id)
	(voci[0] as Button).pressed.emit()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000:
		await get_tree().process_frame
		var l := get_tree().current_scene
		if l and l.scene_file_path == GameState.SCENA_SALA and not GameState.is_restoring() and is_instance_valid(GameState.player) \
				and Dissolvenza.schermo_libero(get_tree()):
			break
	var p := GameState.player
	check(is_instance_valid(p) and Dissolvenza.schermo_libero(get_tree()), "%s: si arriva, e lo schermo si riapre (%.0f s)" % [id, (Time.get_ticks_msec() - t0) / 1000.0])
	if not is_instance_valid(p):
		return
	var pos: Array = d["player"]["position"]
	var dove := Vector3(pos[0], pos[1], pos[2])
	check(p.global_position.distance_to(dove) < 1.5, "%s: dov'era (a %.2f m, in %s)" % [id, p.global_position.distance_to(dove), p.global_position.snapped(Vector3.ONE * 0.01)])
	check(int(GameState.luci) == int(d["luci"]), "%s: le luci di allora (%d)" % [id, GameState.luci])
	check(p.has_item(&"zaino_pompa") and absf(p.water_pack.tank_amount - float(d["player"]["water"])) < 0.5, "%s: lo zaino, con l'acqua" % id)
	check(GameState.get_collected_count(&"polaroid") == (d["collectibles"] as Dictionary).get("polaroid", []).size(), "%s: le Polaroid (%d)" % [id, GameState.get_collected_count(&"polaroid")])
	# (chi ricomincia sta in piedi da solo: non cade nel vuoto e non muore)
	var morti := GameState.morti_totali
	for i in 180:
		await get_tree().physics_frame
	check(is_instance_valid(p) and p.is_inside_tree() and p.is_on_floor() and GameState.morti_totali == morti and p.global_position.distance_to(dove) < 1.5,
			"%s: dopo tre secondi è ancora lì, in piedi" % id)
