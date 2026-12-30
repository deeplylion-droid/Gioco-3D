extends Node
## Chi arriva dalla 0.7 o dalla 0.8 ha impostazioni scritte da un gioco con altre voci: schermo e comandi restano i suoi, la resa (e, quando
## torna l'audio di prima, i volumi) è quella di serie, la prova della qualità si rifà. Il salvataggio di allora si riapre: le stanze ci sono
## tutte (il giro vero: test_salvataggi_vecchi.gd). Chi arriva dalla 0.6 ritrova tutto com'era.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_ritorno_impostazioni.gd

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


func _scrivi(versione: int, grafica: Dictionary, versione_audio: int, audio: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k in grafica:
		cfg.set_value("grafica", k, grafica[k])
	cfg.set_value("grafica", "versione", versione)
	for k in audio:
		cfg.set_value("audio", k, audio[k])
	cfg.set_value("audio", "versione", versione_audio)
	cfg.save("user://settings.cfg")


func _run() -> void:
	Grafica.salva_su_disco = false
	Audio.salva_su_disco = false
	var c_era := FileAccess.get_file_as_string("user://settings.cfg") if FileAccess.file_exists("user://settings.cfg") else ""
	print("1. Dalla 0.8")
	_scrivi(5, {"preset": "basso", "scala_rendering": 0.67, "gi": 0, "ssr": 0, "profondita_campo": 2, "color_grading": 0, "grana": true, "vignetta": false,
			"qualita_provata": true, "scelta_automatica": "basso", "modalita_finestra": 1, "fov": 70.0, "sensibilita_mouse": 1.4, "inverti_y": true}, 3,
			{"generale": 0.7, "musica": 0.5, "ambiente": 0.9, "effetti": 0.9})
	Grafica.carica()
	Audio.carica_impostazioni()
	var v: Dictionary = Grafica.valori
	check(v["modalita_finestra"] == 1 and is_equal_approx(v["fov"], 70.0) and is_equal_approx(v["sensibilita_mouse"], 1.4) and v["inverti_y"] == true, "schermo e comandi restano i suoi")
	check(v["preset"] == Grafica.PREDEFINITI["preset"] and is_equal_approx(v["scala_rendering"], 1.0) and v["gi"] == Grafica.PREDEFINITI["gi"], "la resa torna di serie (%s, scala %.2f)" % [v["preset"], v["scala_rendering"]])
	check(typeof(v["profondita_campo"]) == TYPE_BOOL and v["profondita_campo"] == true, "la sfocatura lontana torna sì o no, accesa")
	check(v["grana"] == false and v["vignetta"] == true and v["color_grading"] == Grafica.PREDEFINITI["color_grading"], "grana spenta, vignetta accesa, colori di serie")
	check(v["qualita_provata"] == false and v["scelta_automatica"] == "", "la prova della qualità si rifà")
	# (i volumi della 0.7 e della 0.8 erano per un altro missaggio: si riportano di serie insieme all'audio di prima, versione 4)
	if Audio.VERSIONE_VOLUMI > 3:
		for k in Audio.PREDEFINITI:
			check(is_equal_approx(Audio.volumi[k], Audio.PREDEFINITI[k]), "volume «%s» di serie (%.2f)" % [k, Audio.volumi[k]])

	print("1b. Dalla 0.8, con la qualità scelta a mano")
	_scrivi(5, {"preset": "medio", "scala_rendering": 0.5, "color_grading": 4, "profondita_campo": 0, "qualita_provata": true, "scelta_automatica": ""}, 3, {})
	Grafica.carica()
	v = Grafica.valori
	check(v["preset"] == "medio" and is_equal_approx(v["scala_rendering"], Grafica.PRESET["medio"]["scala_rendering"]) and v["gi"] == Grafica.PRESET["medio"]["gi"],
			"il preset resta il suo, coi valori di adesso (%s, scala %.2f)" % [v["preset"], v["scala_rendering"]])
	check(v["qualita_provata"] == true, "e la prova non si rifà")
	check(v["color_grading"] == Grafica.PREDEFINITI["color_grading"] and v["profondita_campo"] == true, "colori e sfocatura di serie anche qui")
	_scrivi(5, {"preset": "personalizzato", "scala_rendering": 0.8, "ombre": 1, "gi": 0, "qualita_provata": true, "scelta_automatica": ""}, 3, {})
	Grafica.carica()
	v = Grafica.valori
	check(v["preset"] == "personalizzato" and is_equal_approx(v["scala_rendering"], 0.8) and v["ombre"] == 1 and v["gi"] == 0 and v["qualita_provata"] == true, "una qualità fatta voce per voce resta com'è")
	_scrivi(5, {"preset": "alto", "qualita_provata": false, "scelta_automatica": ""}, 3, {})
	Grafica.carica()
	check(Grafica.valori["qualita_provata"] == false, "chi la prova non l'aveva ancora fatta la fa")

	print("2. Dalla 0.6 o da questa: niente si tocca")
	for prova in [[3, 2], [Grafica.VERSIONE, Audio.VERSIONE_VOLUMI]]:
		_scrivi(prova[0], {"preset": "medio", "scala_rendering": 0.9, "profondita_campo": false, "color_grading": 2, "vignetta": false, "qualita_provata": true}, prova[1],
				{"generale": 0.4, "musica": 0.3, "ambiente": 0.6, "effetti": 0.7})
		Grafica.carica()
		Audio.carica_impostazioni()
		v = Grafica.valori
		check(v["preset"] == "medio" and is_equal_approx(v["scala_rendering"], 0.9) and v["profondita_campo"] == false and v["color_grading"] == 2 and v["vignetta"] == false
				and v["qualita_provata"] == true, "versione %d: la grafica è quella salvata" % prova[0])
		if Audio.VERSIONE_VOLUMI > 3 or prova[1] == Audio.VERSIONE_VOLUMI:
			check(is_equal_approx(Audio.volumi["generale"], 0.4) and is_equal_approx(Audio.volumi["musica"], 0.3), "versione %d: i volumi sono quelli salvati" % prova[1])

	print("3. Il salvataggio della 0.8")
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://assets/prova/rapide.json"))
	f.close()
	check(GameState.has_save() and int(GameState.salvataggio()["order"]) == 81, "c'è «Continua», dalle rapide")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

	if c_era != "":
		var r := FileAccess.open("user://settings.cfg", FileAccess.WRITE)
		r.store_string(c_era)
		r.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
