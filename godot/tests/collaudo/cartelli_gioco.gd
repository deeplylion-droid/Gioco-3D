extends Node
## Collaudo 0.6.0 (9682c6c7), punto 2 nel gioco vero, senza schermo, tempo di gioco: il cartello dei comandi all'inizio
## (quando il giocatore riprende i comandi dopo il risveglio) e quello dello zaino quando lo prende: quando compaiono,
## quanto restano (12 s e 10 s), che dispositivo mostrano, se ci sono messaggi o disegni d'azione insieme. CG:.
## Uso: godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/cartelli_gioco.gd

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _tg() -> float:
	return Engine.get_physics_frames() / 60.0


func _hud() -> Hud:
	var p := GameState.player
	return p.get_node_or_null(^"HUD") as Hud if p and is_instance_valid(p) else null


## Aspetta il cartello (al più [param massimo] s) e poi quanto resta; stampa le voci.
func _cartello(nome: String, massimo: float) -> void:
	var t0 := _tg()
	var h: Hud = null
	while _tg() - t0 < massimo:
		await get_tree().physics_frame
		h = _hud()
		if h and h.cartello():
			break
	if h == null or h.cartello() == null:
		print("CG: %s: DIFETTO? il cartello non compare in %.0f s" % [nome, massimo])
		return
	var c := h.cartello()
	var voci := []
	for v in c.get_node(^"Fila").get_children():
		voci.append(String(v.name))
	var t1 := _tg()
	var insieme := []
	while h.cartello() != null and _tg() - t1 < 30.0:
		await get_tree().physics_frame
		if h.disegno_mostrato != "" and not insieme.has("disegno " + h.disegno_mostrato):
			insieme.append("disegno " + h.disegno_mostrato)
	print("CG: %s: compare a %.1f s dal via, resta %.1f s, voci %s, joypad %s; insieme: %s" % [nome, t1 - t0, _tg() - t1, voci, Tasti.usa_joypad(), insieme])


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	get_tree().change_scene_to_file("res://scenes/ui/menu_principale.tscn")
	for i in 60:
		await get_tree().physics_frame
	# ("inizio" non ha un'istantanea: è la Nuova partita del titolo)
	var titolo := get_tree().current_scene
	print("CG: titolo %s, Nuova partita" % (titolo.name if titolo else "-"))
	titolo.call(&"_avvia_nuova_partita")
	await _cartello("comandi all'inizio", 600.0)
	# lo zaino: il giocatore davanti, e lo prende
	var s := get_tree().current_scene
	var z: PackPickup = null
	for n in s.find_children("*", "Area3D", true, false):
		if n is PackPickup:
			z = n
	if z == null:
		print("CG: zaino non trovato")
	else:
		var p := GameState.player as Player
		p.teleport(z.global_position + Vector3(0, -0.5, 0) - (z.global_position - p.global_position).normalized() * 1.0)
		for i in 10:
			await get_tree().physics_frame
		z.call(&"interact", p)
		await _cartello("zaino", 10.0)
	print("CG: finito")
	Game.esci(0)
