extends "res://tests/griglia/buchi_giunture.gd"
## Passata la serranda si torna indietro nel magazzino: i due vani del deposito (bocca dello scivolo z 28,8, montacarichi z 22,9) hanno
## ancora qualcosa dietro, o danno sul vuoto? Tutto a piedi, coi tasti.
## Uso: ... -- res://tests/griglia/prova_ritorno_magazzino.gd dopo_3 <file.json con un tratto qualsiasi>


func _stato(cosa: String) -> void:
	var dep := level.get_node(^"Risalita/Deposito")
	print("RITORNO %s: giocatore %s, ordine %s, deposito %s, sala %s" % [cosa, p.global_position.snapped(Vector3.ONE * 0.01), GameState.snapshot.get("order"),
			"c'è" if dep.get(&"_radice") else "TOLTO", RegiaLuce.zona])


func _a_piedi(verso: Vector3, secondi: float) -> void:
	var d := verso - p.global_position
	p.teleport(p.global_position, atan2(-d.x, -d.z), 0.0)
	Input.action_press(&"move_forward")
	for f in int(secondi * 60):
		await get_tree().physics_frame
		if Vector2(p.global_position.x - verso.x, p.global_position.z - verso.z).length() < 0.25:
			break
	Input.action_release(&"move_forward")
	for f in 10:
		await get_tree().physics_frame


func _tratto(_nome: String, _v: Array) -> void:
	for f in 120:
		await get_tree().physics_frame
	_stato("al salvataggio della serranda")
	await _a_piedi(Vector3(-15, 0, 10.0), 8)
	for f in 300:
		await get_tree().physics_frame
	_stato("in sala")
	await _a_piedi(Vector3(-15, 0, 24.0), 12)
	_stato("tornato oltre la serranda")
	for f in 300:
		await get_tree().physics_frame
	_stato("cinque secondi dopo")
	await _a_piedi(Vector3(-15.6, 0, 26.6), 6)
	await _a_piedi(Vector3(-16.8, 0, 28.7), 6)
	await _a_piedi(Vector3(-17.5, 0, 28.8), 3)
	_stato("davanti alla bocca dello scivolo")
	await _a_piedi(Vector3(-22.0, 0, 28.8), 3)
	_stato("dentro la bocca")
	for f in 240:
		await get_tree().physics_frame
	_stato("quattro secondi dopo")
	var vuoto := Vector3(-15.0, 0.0, 22.9)
	p.teleport(vuoto, 0.0, 0.0)
	await _a_piedi(Vector3(-17.4, 0, 22.86), 5)
	_stato("davanti al montacarichi")
	await _a_piedi(Vector3(-22.0, 0, 22.86), 3)
	_stato("dentro il vano del montacarichi")
