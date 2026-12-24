extends Node
## «Ti rimette a posto»: dieci prese di fila allo stesso checkpoint nel livello di prova, col risveglio vero. Ogni volta: la
## durata della presa, i comandi che tornano, la camera a posto, i cerotti sul guanto, le tracce; dalla terza lei non
## urla. Poi 0, 1, 3, 8, 12 morti, Continua compreso, chi cade, e il ritorno al gioco di prima (morte_varia spento).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_cerotti.gd

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	DeathSequence.risveglio_nei_test = true
	get_tree().change_scene_to_file("res://scenes/test/test_level.tscn")
	await _giocatore()
	await _passi(30)
	check(_accesi() == 0, "all'inizio il guanto è bianco")
	var durate := []
	for k in 10:
		var urli := int(Audio.conteggio.get(&"lei_urlo", 0))
		var ninne := int(Audio.conteggio.get(&"ninna_nanna", 0))
		var strappi := int(Audio.conteggio.get(&"cerotto_strappo", 0))
		var r := await _muori(&"medusa")
		durate.append(r["presa"])
		var urla := int(Audio.conteggio.get(&"lei_urlo", 0)) - urli
		if k in [0, 1, 2, 9]:
			check(urla == (1 if k < 2 else 0), "presa %d: %s" % [k + 1, "urla" if k < 2 else "non urla, canta"])
		check(int(Audio.conteggio.get(&"ninna_nanna", 0)) == ninne + 1 and int(Audio.conteggio.get(&"cerotto_strappo", 0)) == strappi + 1 \
				and r["comandi"] and r["camera"] and _accesi() == mini(k + 1, 8),
				"presa %d: canta, il cerotto, comandi e camera a posto dopo %.1f s, %d cerotti" % [k + 1, r["risveglio"], _accesi()])
	check(durate[0] > 2.5 and durate[0] < 3.0 and durate[1] < 1.2 and durate[2] < 1.9 and durate[9] < 1.9, "durate: %.1f, %.1f, poi %.1f s" % [durate[0], durate[1], durate[2]])
	check(is_instance_valid(TiRimetteAPosto._corrente) and TiRimetteAPosto._corrente.strada.size() >= 3, "le impronte arrivano fino al giocatore")
	var caduti := int(Audio.conteggio.get(&"caduta_vuoto", 0))
	var c := await _muori(&"caduta")
	check(int(Audio.conteggio.get(&"caduta_vuoto", 0)) == caduti + 1 and c["comandi"] and TiRimetteAPosto._corrente.acqua == Vector3.INF, "chi cade: acqua, buio, impronte senza bava")

	print("Quanti cerotti")
	for n in [0, 1, 3, 8, 12]:
		GameState.morti_totali = n
		Cerotti.aggiorna_tutti()
		check(_accesi() == mini(n, 8), "%d morti: %d cerotti" % [n, _accesi()])
	var salvato: Dictionary = JSON.parse_string(JSON.stringify(GameState.snapshot))
	salvato["morti_totali"] = 3
	GameState.prepara_ripresa(salvato)
	get_tree().reload_current_scene()
	await _passi(5)
	await _giocatore()
	await _passi(20)
	check(_accesi() == 3, "Continua li ritrova (%d)" % _accesi())
	Cerotti.spenti = true
	Cerotti.aggiorna_tutti()
	check(_accesi() == 0, "spenti: guanto bianco")
	Cerotti.spenti = false
	GameState.morte_varia = false
	var urli2 := int(Audio.conteggio.get(&"lei_urlo", 0))
	for i in 3:
		await _muori(&"medusa")
	check(int(Audio.conteggio.get(&"lei_urlo", 0)) == urli2 + 3, "morte_varia spento: urla sempre, come nella 0.6.1")
	GameState.morte_varia = true
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _muori(causa: StringName) -> Dictionary:
	var vecchio := GameState.player
	GameState.kill_player(causa)
	var seq := GameState.get(&"_death_sequence") as DeathSequence
	var r := {"presa": 0.0, "risveglio": 0.0}
	while not seq._done:
		await get_tree().process_frame
		r["presa"] += get_process_delta_time()
	while GameState.is_dying or GameState.player == null or GameState.player == vecchio:
		await get_tree().process_frame
	var p := GameState.player
	while (is_instance_valid(seq) or not p.input_enabled) and r["risveglio"] < 8.0:
		await get_tree().process_frame
		r["risveglio"] += get_process_delta_time()
	await _passi(3)
	r["comandi"] = p.input_enabled and r["risveglio"] < 5.0
	r["camera"] = p.camera.position.length() < 0.001 and p.camera.rotation.length() < 0.001
	return r


func _accesi() -> int:
	for c in get_tree().get_nodes_in_group(Cerotti.GRUPPO):
		if GameState.player and GameState.player.is_ancestor_of(c):
			return (c as Cerotti)._strisce.filter(func(s): return s and s.visible).size() + int((c as Cerotti)._chiuso.visible)
	return -1


func _giocatore() -> void:
	while GameState.player == null or not GameState.player.is_inside_tree() or GameState.is_restoring():
		await get_tree().process_frame


func _passi(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
