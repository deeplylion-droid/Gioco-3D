extends Node
## Collaudo 0.5.0 (unione d7bad508): il finale del tunnel nel gioco vero senza schermo (F9 «Tunnel sottomarino»). FG:.
## 1. una morte nell'ultimo tratto prima della camera stagna: da dove si riparte;
## 2. il finale: dentro la camera stagna, chiude il portello; le fasi coi tempi (del gioco, fotogrammi/60), lei visibile
##    mentre un bambino è visibile (DIFETTO), il segnale fine_demo e dove si va dopo (riepilogo, titolo);
## 3. Continua dal titolo: da dove si riparte; il finale una seconda volta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/finale_gioco.gd

const TITOLO := "res://scenes/ui/menu_principale.tscn"
var difetti: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _tg() -> float:
	return Engine.get_physics_frames() / 60.0


func _difetto(s: String) -> void:
	difetti.append(s)
	print("FG: DIFETTO " + s)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _arriva(vecchio: int, massimo := 900.0) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < massimo * 1000.0:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var g := GameState.player
		if s and String(s.name) != "Caricamento" and s.scene_file_path != TITOLO and g and is_instance_valid(g) and g.get_instance_id() != vecchio \
				and g.is_inside_tree() and not GameState.is_dying and not GameState.is_restoring() and g.input_enabled:
			return true
	return false


func _tunnel() -> SalaSottomarino:
	var s := get_tree().current_scene
	var t: Node = s.get(&"sala_sottomarino") if s and &"sala_sottomarino" in s else null
	return t as SalaSottomarino if is_instance_valid(t) else null


func _pronto() -> SalaSottomarino:
	for i in 60 * 600:
		var t := _tunnel()
		if t and bool(t.get(&"costruita")):
			return t
		await get_tree().process_frame
	return null


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = true
	for f in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	GameState.reset_progress()
	print("FG: F9 tunnel: %s" % MenuProva.parti(get_tree(), "tunnel"))
	await _arriva(0)
	var sala := await _pronto()
	if sala == null:
		_difetto("il tunnel non è pronto")
		_fine()
		return
	var p := GameState.player
	print("FG: arrivato: giocatore %s, checkpoint %s" % [p.global_position.snappedf(0.01), GameState.snapshot.get("checkpoint", "")])
	# 1. la morte nell'ultimo tratto
	var L := sala.lunghezza()
	var q := sala.punto(L - 6.0)
	q.y = sala.piano + 0.05
	p.teleport(q, 0.0, 0.0)
	await _fisica(30)
	var v := p.get_instance_id()
	GameState.kill_player(&"prova")
	await _arriva(v)
	sala = await _pronto()
	p = GameState.player
	print("FG: morto a %.1f m dal portello: si riparte da %s, checkpoint %s, a %.1f m dal portello" % [6.0, p.global_position.snappedf(0.01),
			GameState.snapshot.get("checkpoint", ""), p.global_position.distance_to(sala.punto(sala.lunghezza()))])
	# 2. Continua dopo la morte nell'ultimo tratto (il checkpoint scritto su disco), poi il finale
	GameState._write_disk()
	print("FG: salvataggio su disco: %s" % GameState.salvataggio().get("checkpoint", "-"))
	await _titolo_e_continua()
	sala = await _pronto()
	p = GameState.player
	print("FG: Continua: giocatore %s, checkpoint %s, a %.1f m dal portello" % [p.global_position.snappedf(0.01), GameState.snapshot.get("checkpoint", ""),
			p.global_position.distance_to(sala.punto(sala.lunghezza()))])
	await _finale(sala, "prima volta (dopo Continua)")
	# 3. il finale una seconda volta: dal titolo, Continua se c'è, se no F9 tunnel
	var voci := await _titolo()
	print("FG: titolo dopo il finale: voci %s" % [voci.map(func(x): return (x as Button).text)])
	if not voci.is_empty() and String((voci[0] as Button).text).to_lower().contains("contin"):
		(voci[0] as Button).pressed.emit()
	else:
		print("FG: dopo il finale niente Continua: F9 tunnel")
		print("FG: F9 tunnel: %s" % MenuProva.parti(get_tree(), "tunnel"))
	await _arriva(0)
	sala = await _pronto()
	await _finale(sala, "seconda volta")
	_fine()


func _titolo() -> Array:
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		Game.return_to_title()
		for i in 60 * 120:
			await get_tree().process_frame
			if get_tree().current_scene and get_tree().current_scene.scene_file_path == TITOLO:
				break
	await _fisica(90)
	var tt := get_tree().current_scene
	return tt.call(&"voci") if tt and tt.has_method(&"voci") else []


func _titolo_e_continua() -> void:
	var voci := await _titolo()
	print("FG: titolo: voci %s" % [voci.map(func(x): return (x as Button).text)])
	if voci.is_empty() or not String((voci[0] as Button).text).to_lower().contains("contin"):
		_difetto("niente Continua nel titolo col salvataggio scritto")
		return
	(voci[0] as Button).pressed.emit()
	await _arriva(0)


func _finale(sala: SalaSottomarino, quale: String) -> void:
	var p := GameState.player
	var L := sala.lunghezza()
	var d := sala.direzione(L)
	var dentro := sala.punto(L) + d * 1.2
	dentro.y = sala.piano + SalaSottomarino.SOGLIA + 0.05
	p.teleport(dentro, atan2(d.x, d.z))
	await _fisica(20)
	var fasi := {}
	var conn := func(f: String):
		fasi[f] = _tg()
		print("FG: %s: %.2f s fase %s" % [quale, _tg(), f])
	sala.fase_finale_cambiata.connect(conn)
	var fine := [false]
	var cfine := func(): fine[0] = true
	sala.fine_demo.connect(cfine)
	var t0 := _tg()
	sala.chiudi_portello()
	var insieme := 0
	var bimbi_prima_di_via := false
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 300000 and not fine[0]:
		await get_tree().physics_frame
		var lei_vis := sala.lei_tunnel != null and is_instance_valid(sala.lei_tunnel) and (sala.lei_tunnel as Node3D).is_visible_in_tree() \
				and sala.lei_tunnel.stato != LeiTunnel.Stato.VIA
		var bimbo := sala._bambini_finale.any(func(b): return (b as Node3D).is_visible_in_tree())
		if lei_vis and bimbo:
			insieme += 1
		if bimbo and not fasi.has("girata"):
			bimbi_prima_di_via = true
	var seq := []
	for k in ["schianto", "stacca", "silenzio", "girata", "fermi", "porge", "foglio", "nero"]:
		seq.append("%s +%.2f" % [k, float(fasi.get(k, t0 - 1.0)) - t0])
	print("FG: %s: fasi dal portello: %s; fine_demo %s a +%.2f s; lei e bambini insieme %d fotogrammi; bambini visibili prima della girata %s" % [quale, seq,
			fine[0], _tg() - t0, insieme, bimbi_prima_di_via])
	if insieme > 0:
		_difetto("%s: lei e i bambini insieme" % quale)
	if not fine[0]:
		_difetto("%s: niente fine_demo" % quale)
	sala.fase_finale_cambiata.disconnect(conn)
	sala.fine_demo.disconnect(cfine)
	# dopo il nero
	for i in 60 * 30:
		await get_tree().process_frame
		var sc := get_tree().current_scene
		if sc and sc.scene_file_path == TITOLO:
			break
	var sc2 := get_tree().current_scene
	var riep := get_tree().root.find_children("*", "", true, false).filter(func(n): return String(n.name).to_lower().contains("riepilogo")).map(func(n): return n.name)
	print("FG: %s: 30 s dopo il nero: scena %s, riepilogo %s" % [quale, sc2.scene_file_path.get_file() if sc2 else "-", riep])


func _fine() -> void:
	print("FG: difetti %d" % difetti.size())
	for x in difetti:
		print("FG:   " + x)
	print("FG: finito")
	Game.esci(0)
