extends Node
## La strada della sala pompe nella sala vera, a piedi coi comandi, con la regia nuova e le cose delle altre squadre:
## dal fondo del pozzo al tunnel, attorno alla vasca, il posto da grande, le tre pompe, la leva, il risveglio intero
## guardato dal posto, il maniglione, il raccordo fino al pianerottolo; e una ripartenza dopo.
## CI: {"nome": "La strada della sala pompe a piedi, con la regia nuova"}

const LEVEL := "res://scenes/sala_principale.tscn"
var _ok := 0
var _ko := 0
var tec: Node3D
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok  " if cond else "FALLITO", msg])


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sala() -> void:
	for i in 1200:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			break
	await _passi(10)
	tec = get_tree().current_scene.get_node(^"Tecnici")
	p = GameState.player


func _vai(loc: Vector3, massimo := 900) -> bool:
	var t := tec.global_transform * loc
	Input.action_press(&"move_forward")
	var arrivato := false
	for i in massimo:
		var d := t - p.global_position
		if Vector2(d.x, d.z).length() < 0.35:
			arrivato = true
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	if not arrivato:
		print("    fermo in ", tec.to_local(p.global_position), " andando a ", loc)
	return arrivato


func _run() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	# (con le rapide la rampa F2 è murata e si passa da lì: questa è la strada di riserva, che deve restare percorribile)
	Innesti.accendi("60_rapide_innesto", false)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(LEVEL)
	await _sala()
	var ris := tec.find_child("Risveglio", true, false) as RisveglioSalaPompe
	check(ris.regia_nuova and tec.get(&"cuore") != null, "la regia nuova è accesa")

	print("Dal pozzo alla sala pompe")
	p.teleport(tec.global_transform * Vector3(1.24, 0.05, 0.0), 0.0, 0.0)
	await _passi(5)
	var ok := true
	for l in [Vector3(8, 0, 0.6), Vector3(16, 0, 0.6), Vector3(24, 0, 0), Vector3(29.6, 0, 0.0)]:
		ok = ok and await _vai(l)
	check(ok, "camera delle onde e tunnel")
	ok = true
	for l in [Vector3(31.5, 0, -1.9), Vector3(36.3, 0, -1.9), Vector3(38.6, 0, -1.9), Vector3(40.6, 0, -0.2), Vector3(43.6, 0, -1.4)]:
		ok = ok and await _vai(l)
	check(ok, "davanti alle tre insegne fino al posto da grande")
	for i in 3:
		ris._turbina_accesa(i)
		await _passi(60)
	var cuore := tec.get(&"cuore") as CuorePompe
	check(cuore.quante_accese() == 3 and ris.leva.sbloccata, "tre pompe, tre insegne, la leva libera")

	print("Il risveglio")
	ris._risveglio()
	while ris.regia.in_corso:
		await get_tree().process_frame
	check(ris.finito and GameState.luci == GameState.Luci.BLACKOUT, "finisce, e la nave è al buio con le rosse")
	check(p.global_position.distance_to(tec.global_transform * Vector3(43.6, 0, -1.4)) < 0.6, "il giocatore è rimasto dov'era, coi comandi suoi")
	var porta := ris.porta
	ok = await _vai(Vector3(45.3, 0, 1.4))
	porta.interact(p)
	for i in 60 * 60:
		await get_tree().physics_frame
		if porta.is_open:
			break
	check(ok and porta.is_open, "il maniglione apre la porta")
	await _passi(100)

	print("Il raccordo")
	ok = true
	for l in [Vector3(48.0, 0, 1.4), Vector3(51.6, 0, 1.4), Vector3(51.6, 0, 0.6), Vector3(51.6, 3.625, -6.2), Vector3(50.0, 3.625, -7.8), Vector3(44.55, 7.25, -7.8)]:
		ok = ok and await _vai(l)
	check(ok, "su per le scale fino al pianerottolo")
	var vene := (tec.get_node(^"RaccordoARichiesta") as RaccordoARichiesta).vene
	check(vene != null and vene.testa > 5.0, "il rosa nei tubi l'ha accompagnato (fino a %.0f m)" % (vene.testa if vene else -1.0))

	print("Una ripartenza")
	GameState.respawn()
	await _passi(3)
	await _sala()
	ris = tec.find_child("Risveglio", true, false) as RisveglioSalaPompe
	check(ris.finito and ris.regia == null, "il risveglio non si ripete")
	var qui := p.global_position
	await _passi(60)
	check(p.global_position.distance_to(qui) < 0.3 and (tec.get_node(^"RaccordoARichiesta") as RaccordoARichiesta).raccordo != null, "in piedi nel raccordo, che c'è già")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
