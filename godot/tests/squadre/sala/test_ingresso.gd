extends Node
## CI: {"nome": "L'ingresso nella sala: dalla schermata di caricamento, un pezzo per fotogramma", "limite_minuti": 8}
## Dalla schermata di caricamento alla sala come in una partita nuova: nessun fotogramma lunghissimo a schermo nero, la fila finita,
## l'albero non resta in pausa, la regia e gli innesti ci sono, il giocatore si sveglia. (Il limite è largo: le macchine della CI vanno
## a metà velocità. Il conto vero, pezzo per pezzo, è di misura_ingresso.gd rami.)
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/sala/test_ingresso.gd

const LIMITE := 400

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, cosa: String) -> void:
	_ok += int(ok)
	_no += int(not ok)
	print("  ok  " if ok else "  FALLITO  ", cosa)


## Il posto di [param n] nella scena [param radice], che non è nell'albero.
func _dove(n: Node, radice: Node) -> Vector3:
	var t := Transform3D.IDENTITY
	while n and n != radice:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return ((radice as Node3D).transform * t if radice is Node3D else t).origin


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.valori["qualita_provata"] = true
	get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn")
	var t0 := Time.get_ticks_msec()
	while CodaSala.attiva == false and Time.get_ticks_msec() - t0 < 240000:
		await get_tree().process_frame
	print("  (caricata in %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(CodaSala.attiva, "la sala entra a pezzi")
	var tempi := []
	var prima := Time.get_ticks_usec()
	var in_piu := 90
	while in_piu > 0 and Time.get_ticks_msec() - t0 < 300000:
		await get_tree().process_frame
		var o := Time.get_ticks_usec()
		tempi.append((o - prima) / 1000)
		prima = o
		if not CodaSala.attiva:
			in_piu -= 1
	var alti := tempi.duplicate()
	alti.sort()
	alti.reverse()
	print("  (%d fotogrammi, i più lunghi %s ms)" % [tempi.size(), alti.slice(0, 8)])
	check(int(alti[0]) < LIMITE, "nessun fotogramma sopra %d ms (%d)" % [LIMITE, alti[0]])
	check(not CodaSala.attiva and CodaSala._fila.is_empty() and CodaSala._poi.is_empty(), "la fila è finita")
	check(not get_tree().paused, "il gioco non resta in pausa")
	var l := get_tree().current_scene
	check(l != null and l.scene_file_path == "res://scenes/sala_principale.tscn", "la scena è la sala")
	check(get_tree().root.find_child("Caricamento", false, false) == null, "la schermata di caricamento se n'è andata")
	check(l.get_node_or_null(^"Regia/Punto_spogliatoi_annusa") != null, "la regia ha trovato i suoi oggetti")
	for zona in Innesti.ZONE_SALA:
		for r: String in Innesti.elenco(zona):
			check(l.find_child(r.get_file().get_basename(), true, false) != null, "c'è l'innesto %s" % r.get_file())
	# (gli stessi proprietari della scena intera)
	var intera := (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
	var persi := []
	for n: Node in intera.find_children("*", "", true, false):
		var qui := l.get_node_or_null(intera.get_path_to(n))
		var suo := String(intera.get_path_to(n.owner)) if n.owner else "-"
		if qui and qui.owner and suo != "-" and String(l.get_path_to(qui.owner)) != suo or qui and qui.owner == null and suo != "-":
			persi.append("%s (%s)" % [intera.get_path_to(n), suo])
	# (le Polaroid dove le mette la scena: si appoggiano a quello che hanno sotto, e la sala a pezzi deve già averlo)
	var foto := {}
	for n: Node in intera.find_children("*", "Area3D", true, false):
		if n is PolaroidPhoto and (n as PolaroidPhoto).snap_to_surface:
			foto[intera.get_path_to(n)] = _dove(n, intera)
	intera.free()
	check(persi.is_empty(), "ogni nodo ha il proprietario di prima (%d no: %s)" % [persi.size(), persi.slice(0, 4)])
	var spostate := []
	for via: NodePath in foto:
		var qui := l.get_node_or_null(via) as Node3D
		var d := qui.global_position.distance_to(foto[via]) if qui else INF
		if d > 0.05:
			spostate.append("%s di %.2f m" % [via, d])
	check(not foto.is_empty() and spostate.is_empty(), "le %d Polaroid della sala stanno al loro posto (spostate: %s)" % [foto.size(), spostate])
	var p := GameState.player
	for i in 4000:
		if p.input_enabled:
			break
		await get_tree().process_frame
	check(p.input_enabled, "il giocatore si sveglia e riprende i comandi")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no else 0)
