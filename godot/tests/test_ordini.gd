extends Node
## Gli ordini dei checkpoint (per 10, SAVE_VERSION 2): tutti diversi e crescenti lungo la strada, le partenze di prova a
## posto, e un salvataggio della 0.6.1 (versione 1) che riparte dal posto giusto.
## Legge scene, script e dati senza aprire il livello: pochi secondi.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_ordini.gd

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tutti := {}      # ordine -> nome
	var doppi := []
	var aggiungi := func(nome: String, ordine: int) -> void:
		if tutti.has(ordine):
			doppi.append("%s e %s (%d)" % [tutti[ordine], nome, ordine])
		tutti[ordine] = nome
	for scena in ["res://scenes/interni/interni.tscn", "res://scenes/sala_principale.tscn"]:
		var st := (load(scena) as PackedScene).get_state()
		for i in st.get_node_count():
			var ordine := 0
			var e_cp := String(st.get_node_name(i)).begins_with("Checkpoint") and st.get_node_type(i) == &"Area3D"
			for k in st.get_node_property_count(i):
				if st.get_node_property_name(i, k) == &"order":
					ordine = int(st.get_node_property_value(i, k))
			if e_cp:
				aggiungi.call(String(st.get_node_name(i)) + ("_interni" if "interni.tscn" in scena else ""), ordine)
	const P := Checkpoint.PASSO
	var fiume: int = load("res://scripts/risalita/fiume_gioco.gd").new().ordine_checkpoint
	var inf: int = load("res://scripts/risalita/infermeria_gioco.gd").new().ordine_checkpoint
	for i in 2:
		aggiungi.call("Fiume%d" % i, fiume + i * P)
	for i in 3:
		aggiungi.call("Infermeria%d" % i, inf + i * P)
	var pozze: Dictionary = load("res://scripts/risalita/stanza_pozze.gd").get_script_constant_map()
	aggiungi.call("PozzeIngresso", int(pozze["ORDINE"]))
	aggiungi.call("PozzeRisolto", int(pozze["ORDINE_RISOLTO"]))
	check(doppi.is_empty(), "%d checkpoint, tutti con un ordine diverso %s" % [tutti.size(), doppi])
	var strada := ["CheckpointRisveglio_interni", "CheckpointIngressoSpogliatoi_interni", "CheckpointStanzino_interni",
		"CheckpointLavapiedi_interni", "CheckpointTornello_interni", "CheckpointSaracinesca_interni", "CheckpointIngresso",
		"CheckpointStatua", "CheckpointSpiaggia", "CheckpointFondo", "CheckpointPozzaVuota", "CheckpointPozzo",
		"CheckpointSalaPompe", "CheckpointRisveglio", "CheckpointT7Inizio", "CheckpointRaccordo", "Fiume0", "Fiume1",
		"Infermeria0", "Infermeria1", "Infermeria2", "PozzeIngresso", "PozzeRisolto", "CheckpointMagazzino",
		"CheckpointSerranda", "CheckpointAreaBimbi", "CheckpointSpiaggiaBuio", "CheckpointTorre"]
	var ordini := tutti.keys()
	ordini.sort()
	var trovata := ordini.map(func(o): return tutti[o])
	# (le zone nuove ci stanno in mezzo: conta solo che questi restino in quest'ordine)
	trovata = trovata.filter(func(n): return n in strada)
	check(trovata == strada, "crescono lungo la strada %s" % ["" if trovata == strada else str(trovata)])

	for f in DirAccess.get_files_at("res://assets/prova"):
		if f.ends_with(".json"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/prova/" + f))
			check(int(d["version"]) == GameState.SAVE_VERSION and int(d["order"]) >= 60, "%s: versione %d, ordine %d" % [f, d["version"], d["order"]])

	print("Un salvataggio della 0.6.1")
	var v := {"version": 1, "scene": GameState.SCENA_SALA, "checkpoint": "Risalita/Fiume/Checkpoint/CheckpointApprodo", "order": 11,
			"player": {"position": [1, 2, 3], "yaw": 0.5}, "objects": {}, "removed": [], "collectibles": {}, "luci": 2, "tempo_gioco": 60.0, "morti_totali": 3}
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(v))
	f.close()
	var letto: Dictionary = GameState.salvataggio()
	check(int(letto.get("order", 0)) == 110 and int(letto.get("version", 0)) == 2 and letto["checkpoint"] == v["checkpoint"],
			"Continua lo legge: ordine 11 -> %s" % letto.get("order"))
	GameState.prepara_ripresa(v)
	check(int(GameState.snapshot["order"]) == 110 and GameState.morti_totali == 3 and int(v["order"]) == 11, "prepara_ripresa converte una copia")
	check(int(GameState.converti(GameState.converti(v))["order"]) == 110, "convertire due volte non cambia niente")
	v["checkpoint"] = "Risalita/StanzaPozze/Checkpoint/CheckpointIngresso"
	v["order"] = 14
	check(int(GameState.converti(v)["order"]) == 145, "l'ingresso delle pozze, che era pari all'infermeria, va al suo posto")
	v["order"] = -10
	v["checkpoint"] = "Gioco/CheckpointRisveglio"
	check(int(GameState.converti(v)["order"]) == -100, "gli interni restano prima della sala")
	check(GameState.converti({"version": 3, "order": 5}) == {"version": 3, "order": 5}, "uno di una versione più nuova non si tocca")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	GameState.reset_progress()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
