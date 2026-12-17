extends Node
## Collaudo 0.5.0, zona 9 dentro la Risalita (richiesta del coordinatore del 17 dicembre). Con la 0.5.0 le stanze della
## Risalita (fiume, infermeria, pozze), chieste mentre il thread carica, arrivano qualche fotogramma dopo da _process.
## Per ogni checkpoint della Risalita (ingresso, fiume, infermeria, pozze): ci si va, si muore, si riparte; poi
## salvataggio, titolo e Continua. A ogni fotogramma, dal comando (morte o Continua), in tempo di gioco (fixed-fps 60):
## - quando le stanze ci sono (fiume, infermeria e pozze nell'albero e AttesaZone "risalita" pronta) e quando lo schermo
##   torna libero: le stanze devono esserci prima;
## - a schermo libero, ogni fotogramma per 3 s: stanze presenti, il fondo nero del vano (che c'è solo se non sono pronte),
##   la stanza vicina visibile;
## - lei in posa per il riscaldamento nelle pozze (AcquaDiLei._riscaldo): fotogrammi in posa, e fotogrammi in cui una
##   sua mesh o la sua luce è su uno strato che la camera del gioco vede e dentro l'inquadratura (difetto);
## - poi che lei delle pozze e la sala al buio possano chiamarla: AcquaDiLei.chi_la_usa() libero entro 10 s.
## RR:. Senza schermo.
## Uso: godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/risalita_ripartenze.gd [checkpoint,...]

const TITOLO := "res://scenes/ui/menu_principale.tscn"
var difetti: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _difetto(s: String) -> void:
	difetti.append(s)
	print("RR: DIFETTO " + s)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ris() -> Node:
	var s := get_tree().current_scene
	return s.find_child("Risalita", true, false) if s else null


func _arriva(vecchio: int, massimo_f := 60 * 600) -> int:
	var f0 := Engine.get_process_frames()
	while Engine.get_process_frames() - f0 < massimo_f:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var g := GameState.player
		if s and String(s.name) != "Caricamento" and s.scene_file_path != TITOLO and g and is_instance_valid(g) and g.get_instance_id() != vecchio \
				and g.is_inside_tree() and not GameState.is_dying and not GameState.is_restoring():
			return Engine.get_process_frames() - f0
	return -1


func _run() -> void:
	Game.pause_on_focus_loss = false
	var a := OS.get_cmdline_user_args()
	var quali := (a[1] if a.size() > 1 else "ingresso,fiume,infermeria,pozze").split(",")
	for q in quali:
		await _checkpoint(q)
	print("RR: difetti %d" % difetti.size())
	for d in difetti:
		print("RR:   " + d)
	print("RR: finito")
	Game.esci(0)


func _f9(id: String) -> bool:
	GameState.save_to_disk = true
	for f in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	GameState.reset_progress()
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		get_tree().change_scene_to_file(TITOLO)
		await _fisica(60)
	print("RR: F9 %s: %s" % [id, MenuProva.parti(get_tree(), id)])
	var f := await _arriva(0)
	await _fisica(60)
	return f >= 0


## Il checkpoint [param q] della Risalita: ci si arriva (F9, e per l'infermeria si entra nel suo checkpoint).
func _checkpoint(q: String) -> void:
	var id := {"ingresso": "risalita", "fiume": "fiume", "infermeria": "risalita", "pozze": "pozze"}[q] as String
	if not await _f9(id):
		_difetto("%s: F9 non arriva" % q)
		return
	var ris := _ris()
	if q == "infermeria":
		if ris and ris.has_method(&"carica_subito"):
			ris.call(&"carica_subito")
		for i in 6000:
			await get_tree().process_frame
			if ris.get(&"infermeria") != null:
				break
		var cp: Checkpoint = null
		for n in (ris.get(&"infermeria") as Node).find_children("*", "Checkpoint", true, false):
			cp = n
		if cp == null:
			_difetto("infermeria: checkpoint non trovato")
			return
		GameState.player.teleport(cp.global_position + Vector3.UP * 0.05, 0.0, 0.0)
		await _fisica(30)
		# (se il teletrasporto non l'ha preso, solo_al_buio: lo si prende come se ci fosse entrato)
		if String(GameState.snapshot.get("checkpoint", "")).find("nfermeria") < 0:
			GameState.reach_checkpoint(cp)
			await _fisica(10)
	var cpn := String(GameState.snapshot.get("checkpoint", ""))
	print("RR: %s: al checkpoint %s, giocatore %s" % [q, cpn, GameState.player.global_position.snappedf(0.1)])
	var v := GameState.player.get_instance_id()
	GameState.kill_player(&"prova")
	await _misura(q, "dopo la morte", v)
	# (lei viene quando deve: dopo Continua, perché per la sala al buio si passa dalla serranda e il checkpoint cambia)
	# Continua
	GameState._write_disk()
	GameState.reset_progress()
	get_tree().change_scene_to_file(TITOLO)
	await _fisica(90)
	var tt := get_tree().current_scene
	var voci: Array = tt.call(&"voci") if tt and tt.has_method(&"voci") else []
	if voci.is_empty():
		_difetto("%s: nel titolo non c'è Continua" % q)
		return
	var v2 := GameState.player.get_instance_id() if GameState.player and is_instance_valid(GameState.player) else 0
	(voci[0] as Button).pressed.emit()
	await _misura(q, "dopo Continua", v2)
	await _viene(q)


func _stanze_ci_sono(ris: Node) -> bool:
	if ris == null:
		return false
	for k in [&"fiume", &"infermeria", &"pozze"]:
		var n := ris.get(k) as Node
		if n == null or not is_instance_valid(n) or not n.is_inside_tree():
			return false
	return AttesaZone.e_pronta(&"risalita")


## Ogni fotogramma dal comando: stanze, schermo libero, lei in posa.
func _misura(q: String, quando: String, vecchio: int) -> void:
	var f0 := Engine.get_process_frames()
	var ris0 := _ris()
	var id0 := ris0.get_instance_id() if ris0 else 0
	var ricaricata := false
	var f_scena := -1
	var f_stanze := -1
	var f_libero := -1
	var f_giocatore := -1
	var posa := 0
	var posa_vista := 0
	var posa_dopo_libero := 0
	var buchi := 0            # fotogrammi a schermo libero senza le stanze
	var fondo := 0            # fotogrammi a schermo libero col fondo nero del vano
	var dettagli: Array[String] = []
	while Engine.get_process_frames() - f0 < 60 * 120:
		await get_tree().process_frame
		var f := Engine.get_process_frames() - f0
		var g := GameState.player
		var sc := get_tree().current_scene
		if f_giocatore < 0 and g and is_instance_valid(g) and g.get_instance_id() != vecchio and g.is_inside_tree() \
				and not GameState.is_dying and not GameState.is_restoring() and sc and String(sc.name) != "Caricamento":
			f_giocatore = f
		var ris := _ris()
		if ris and ris.get_instance_id() != id0 and not ricaricata:
			ricaricata = true
			f_scena = f
		# (le stanze contano dalla Risalita nuova, se la scena si ricarica; se no da quando c'è il giocatore nuovo)
		var ci := _stanze_ci_sono(ris) and (ricaricata or f_giocatore >= 0)
		if ci and f_stanze < 0:
			f_stanze = f
		var libero := f_giocatore >= 0 and Dissolvenza.schermo_libero(get_tree())
		if libero and f_libero < 0:
			f_libero = f
		if libero:
			if not ci:
				buchi += 1
			var fv := ris.get(&"fondo_vano") as Node3D if ris else null
			if fv and is_instance_valid(fv) and fv.is_visible_in_tree():
				fondo += 1
		# lei in posa nelle pozze
		var pz := ris.get(&"pozze") as Node if ris else null
		if pz and is_instance_valid(pz) and pz.is_inside_tree():
			var lp := ris.call(&"_lei_delle_pozze", pz) as AcquaDiLei
			if lp and bool(lp.get(&"_riscaldo")):
				posa += 1
				if libero:
					posa_dopo_libero += 1
				var cam := get_viewport().get_camera_3d()
				for vi in lp.find_children("*", "VisualInstance3D", true, false):
					var x := vi as VisualInstance3D
					if not x.is_visible_in_tree() or cam == null or (x.layers & cam.cull_mask) == 0:
						continue
					var dentro := true
					if x is GeometryInstance3D:
						var b := x.global_transform * (x as GeometryInstance3D).get_aabb()
						dentro = cam.is_position_in_frustum(b.get_center())
					else:
						dentro = cam.is_position_in_frustum(x.global_position)
					if dentro:
						posa_vista += 1
						if dettagli.size() < 5:
							dettagli.append("f%d %s strati %d (camera %d) a %.1f m" % [f, x.name, x.layers, cam.cull_mask, cam.global_position.distance_to(x.global_position)])
						break
		if f_libero >= 0 and f - f_libero > 180 and not (ris and bool(ris.get(&"riscaldo_pozze"))):
			break
	# chi la usa, dopo: libera entro 10 s?
	var libera_f := -1
	for i in 600:
		await get_tree().process_frame
		if AcquaDiLei.chi_la_usa() == null:
			libera_f = i
			break
	var t := func(x: int) -> String: return "%.2f s" % (x / 60.0) if x >= 0 else "mai"
	print("RR: %s %s: Risalita nuova a %s, giocatore nuovo a %s, stanze presenti a %s, schermo libero a %s; a schermo libero senza stanze %d fotogrammi, col fondo nero del vano %d; lei in posa %d fotogrammi (%d a schermo libero), vista dalla camera del gioco %d %s; lei libera per gli altri posti %s dopo; checkpoint %s" % [
			q, quando, t.call(f_scena), t.call(f_giocatore), t.call(f_stanze), t.call(f_libero), buchi, fondo, posa, posa_dopo_libero, posa_vista, dettagli,
			t.call(libera_f), GameState.snapshot.get("checkpoint", "")])
	if f_libero < 0:
		_difetto("%s %s: lo schermo non torna libero" % [q, quando])
	if buchi > 0:
		_difetto("%s %s: %d fotogrammi a schermo libero senza le stanze" % [q, quando, buchi])
	if posa_vista > 0:
		_difetto("%s %s: lei in posa su uno strato visibile e nell'inquadratura per %d fotogrammi" % [q, quando, posa_vista])
	if libera_f < 0:
		_difetto("%s %s: lei resta occupata per gli altri posti" % [q, quando])


## Dopo la ripartenza, lei viene quando deve. Pozze: tolto il turchese, la luce comincia a girare? Ingresso: nella sala
## al buio, dalla serranda, il giro della luce parte?
func _viene(q: String) -> void:
	var s := get_tree().current_scene
	if q == "pozze":
		var e := s.find_child("EnigmaPozze", true, false) as EnigmaPozze
		if e == null:
			print("RR: pozze: EnigmaPozze non trovato")
			return
		var p := GameState.player
		var f0 := Engine.get_process_frames()
		e.call(&"_comincia", "turchese")
		var f_luce := -1
		for i in 60 * 30:
			await get_tree().process_frame
			if e.lei and e.lei.acqua and e.lei.acqua.in_giro():
				f_luce = Engine.get_process_frames() - f0
				break
		print("RR: pozze dopo la ripartenza: tolto il turchese, la luce gira a %s (LeiPozze %s), lei in posa %s" % ["%.2f s" % (f_luce / 60.0) if f_luce >= 0 else "MAI in 30 s",
				e.lei.nome_fase() if e.lei else "-", e.lei.acqua.get(&"_riscaldo") if e.lei else "-"])
		if f_luce < 0:
			_difetto("pozze dopo la ripartenza: tolto il turchese la luce di lei non gira")
	elif q == "ingresso":
		var buio := s.find_child("*", true, false)
		for n in s.find_children("*", "LeiSalaAlBuio", true, false):
			buio = n
		var cp: Node3D = null
		for n in s.find_children("CheckpointSerranda", "", true, false):
			cp = n
		if not (buio is LeiSalaAlBuio) or cp == null:
			print("RR: sala al buio non trovata")
			return
		GameState.player.teleport(cp.global_position + Vector3.UP * 0.05, 0.0, 0.0)
		await _fisica(20)
		GameState.player.teleport(cp.global_position + Vector3(0, 0.05, -2.5), 0.0, 0.0)
		var f0 := Engine.get_process_frames()
		var f_giro := -1
		for i in 60 * 30:
			await get_tree().process_frame
			if (buio as LeiSalaAlBuio).stato != LeiSalaAlBuio.Stato.ATTESA:
				f_giro = Engine.get_process_frames() - f0
				break
		print("RR: sala al buio dopo una ripartenza nella risalita: il giro della luce parte a %s (stato %s, luci %s)" % ["%.2f s" % (f_giro / 60.0) if f_giro >= 0 else "MAI in 30 s",
				LeiSalaAlBuio.Stato.keys()[(buio as LeiSalaAlBuio).stato], GameState.luci])
		if f_giro < 0 and GameState.luci == GameState.Luci.BLACKOUT:
			_difetto("sala al buio dopo una ripartenza nella risalita: il giro non parte")
