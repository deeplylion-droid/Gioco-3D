extends Node
## Le rapide montate nella sala principale, dal risveglio della sala pompe al fiume:
## - prima del risveglio non c'è niente (né zona né caricamento) e la rampa F2 è murata;
## - dopo: si caricano nel thread, si costruiscono a pezzi, e la porta della sala pompe le aspetta; il fiume no, finché non si è al bivio;
## - il giocatore vero apre la porta di L1, entra a piedi, arriva alla pedana; in fondo esce da T, scende per C2 e la zona si libera;
## - da ognuna delle sette ripartenze (81-87) si riparte in piedi, con la zona al suo posto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_innesto.gd [strada|tutta|ripartenze]
const SCENA := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0
var sala: Node
var inn: InnestoRapide
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _livello() -> void:
	for i in 3600:
		await get_tree().process_frame
		sala = get_tree().current_scene
		if sala and GameState.player and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() and sala.has_node(^"60_rapide_innesto"):
			break
	await passi(10)
	p = GameState.player
	inn = sala.get_node(^"60_rapide_innesto") as InnestoRapide


func cammina(a: Vector3, tempo := 8.0) -> bool:
	var t := 0.0
	while t < tempo:
		var d := a - p.global_position
		d.y = 0
		if d.length() < 0.35:
			Input.action_release(&"move_forward")
			return true
		p.look_at_point(p.get_eye_position() + d.normalized() * 4.0)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release(&"move_forward")
	var da := p.global_position + Vector3.UP * 0.9
	var v := (Vector3(a.x, 0, a.z) - Vector3(da.x, 0, da.z)).normalized()
	var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + v * 1.2, Layers.WORLD, [p.get_rid()]))
	print("INFO fermo a ", p.global_position.snapped(Vector3.ONE * 0.01), " verso ", a, " davanti: ", sala.get_path_to(h["collider"]) if not h.is_empty() else "niente")
	return false


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	var a := OS.get_cmdline_user_args().slice(1)
	if a.is_empty() or "strada" in a:
		await _strada()
	if a.is_empty() or "tutta" in a:
		await _tutta()
	if a.is_empty() or "ripartenze" in a:
		await _ripartenze()
	print("TEST rapide innesto: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _strada() -> void:
	print("Prima del risveglio")
	GameState.reset_progress()
	get_tree().change_scene_to_file(SCENA)
	await _livello()
	check(inn != null and inn.rapide == null and inn._chiesti.is_empty(), "niente zona e niente caricamento")
	var ponte := sala.get_node(^"Tecnici/Logica/SalaPompe/Maniglione") as PortaManiglione
	check(ponte.zona == &"rapide", "la porta della sala pompe aspetta le rapide")
	print("Dopo il risveglio")
	p.teleport(Vector3(-1.4, -9.0, 46.5))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	# (il blackout della sala ha i suoi fotogrammi lunghi, e prima viene comunque la scena del risveglio: si aspetta che passi)
	await passi(120)
	GameState.snapshot["order"] = 70
	var t0 := Time.get_ticks_msec()
	var peggio := 0
	while not AttesaZone.e_pronta(&"rapide") and Time.get_ticks_msec() - t0 < 60000:
		var q := Time.get_ticks_msec()
		await get_tree().process_frame
		var ms := Time.get_ticks_msec() - q
		if ms > 25:
			print("INFO fotogramma da %d ms dopo %d ms (costruisce %s, da chiedere %d)" % [ms, Time.get_ticks_msec() - t0, inn._costruendo, inn._da_chiedere.size()])
		peggio = maxi(peggio, ms)
	check(inn.rapide != null, "pronta dopo %.1f s, il fotogramma più lungo %d ms" % [(Time.get_ticks_msec() - t0) / 1000.0, peggio])
	var risalita := sala.get_node(^"Risalita")
	check(risalita.get(&"fiume") == null and not bool(risalita.get(&"_in_caricamento")), "il fiume non si carica ancora")
	print("La porta di L1")
	p.teleport(Vector3(7.9, -5.3, 52.96))
	await passi(40)
	check(p.is_on_floor(), "in piedi sul pianerottolo L1")
	var giu := await cammina(Vector3(7.8, -5.4, 51.0), 1.5)
	check(not giu, "la rampa F2 è murata")
	await cammina(Vector3(7.9, -5.4, 52.96))
	check(not await cammina(Vector3(10.5, -5.4, 52.96), 1.5), "la porta chiusa ferma")
	await cammina(Vector3(8.4, -5.4, 52.96))
	inn.porta_l1.interact(p)
	await passi(110)
	check(inn.porta_l1.is_open and inn.rapide.visible, "la porta si apre e di là c'è la zona")
	check(await cammina(Vector3(9.4 + 2.4, -5.4, 52.96)) and await cammina(Vector3(9.4 + 2.6, -5.4, 52.96 + 3.0)) and await cammina(Vector3(9.4 + 9.0, -4.8, 52.96 + 2.6)), "a piedi fino alla pedana")
	check(int(GameState.snapshot.get("order", 0)) == 82, "ripartenza 82 presa (%s)" % GameState.snapshot.get("order", 0))
	print("L'uscita")
	inn.rapide.progresso = 8
	inn.rapide.giro.gia_fatto()
	p.teleport(inn.rapide.to_global(Vector3(3.5, 3.75, -7.4)))
	t0 = Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
	check(AttesaZone.e_pronta(&"risalita"), "il fiume si è caricato in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await cammina(Vector3(10.4, -1.8, 45.88))
	inn.porta_t.interact(p)
	await passi(110)
	check(inn.porta_t.is_open, "la porta di T si apre")
	check(await cammina(Vector3(7.9, -1.8, 45.9)), "sul pianerottolo T")
	check(await cammina(Vector3(5.4, -1.8, 45.9)) and await cammina(Vector3(5.1, -1.8, 47.9)), "per C2 fino alla porta di servizio del fiume")
	GameState.snapshot["order"] = 90
	p.teleport(Vector3(-4.9, -5.3, 60.0))
	await passi(30)
	check(inn.rapide == null, "lontano, la zona si libera")
	check(not inn.porta_t.is_open and inn.porta_t.bloccata and inn._fondi.all(func(f: Node3D) -> bool: return f.visible), "e le porte si richiudono: di la' non c'e' il vuoto")


## Da L1 a T senza un teletrasporto, con lei che fa quello che fa.
func _tutta() -> void:
	print("Tutta la zona a piedi")
	GameState.reset_progress()
	get_tree().change_scene_to_file(SCENA)
	await _livello()
	p.teleport(Vector3(7.9, -5.3, 52.96))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	GameState.snapshot["order"] = 70
	while not AttesaZone.e_pronta(&"rapide"):
		await get_tree().process_frame
	await passi(30)
	inn.porta_l1.interact(p)
	await passi(110)
	var giro := RapideAPiedi.new(inn, p)
	var e: String = await giro.vai()
	check(e == "", "da L1 a T " + (e if e != "" else "in %.0f s: %s" % [giro.tempi.values()[-1], giro.tempi]))
	check(await cammina(Vector3(7.9, -1.8, 45.9)), "fuori, sul pianerottolo T")


func _ripartenze() -> void:
	print("Le ripartenze")
	for q in RapideGioco.RIPARTENZE:
		var pos: Vector3 = PiantaRapide.ORIGINE + q[1] + Vector3.UP * 0.05
		GameState.reset_progress()
		GameState.prepara_ripresa({"version": GameState.SAVE_VERSION, "scene": SCENA, "checkpoint": "x", "order": q[0], "player": {"position": [pos.x, pos.y, pos.z], "yaw": 0.0, "inventory": {"zaino_pompa": 1}, "water": 10.0},
				"objects": {}, "removed": [], "collectibles": {}, "luci": GameState.Luci.BLACKOUT})
		get_tree().change_scene_to_file(SCENA)
		await _livello()
		for i in 600:
			if inn.rapide:
				break
			await get_tree().process_frame
		await passi(30)
		var qui := inn.rapide != null and inn.rapide.piedi().distance_to(q[1]) < 0.9
		check(qui and p.is_on_floor(), "da %d: in piedi a %s" % [q[0], inn.rapide.piedi().snapped(Vector3.ONE * 0.1) if inn.rapide else "?"])
