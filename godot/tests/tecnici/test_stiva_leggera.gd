extends Node
## Test della stiva leggera (scripts/tecnici/raccordo_a_richiesta.gd): il raccordo e il suo arredo non ci sono finché
## non servono, si caricano nel thread dal checkpoint del pozzo, la porta del ponte li aspetta, e ripartendo da ogni
## checkpoint dopo il pozzo ci sono già (il giocatore non cade).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/tecnici/test_stiva_leggera.gd

const LEVEL := "res://scenes/sala_principale.tscn"
const CP := "Tecnici/Logica/Checkpoint/"
const RITARDO := 3.0
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok  " if cond else "FALLITO", msg])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sala() -> Node:
	for i in 1200:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			break
	await _frames(5)
	return get_tree().current_scene


func _run() -> void:
	# (qui si misura la strada senza le rapide, quella di riserva: con le rapide la rampa F2 è murata e il fiume aspetta)
	Innesti.accendi("60_rapide_innesto", false)
	Engine.set_meta(&"precarica_torre_spento", true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(LEVEL)
	var s := await _sala()
	print("All'avvio")
	var ra := s.get_node_or_null(^"Tecnici/RaccordoARichiesta") as RaccordoARichiesta
	check(ra != null and ra.raccordo == null and not s.has_node(^"Tecnici/Ambienti/Raccordo"), "il raccordo non c'è")
	check(not ResourceLoader.has_cached("res://assets/ambienti_tecnici/raccordo.gltf"), "e nemmeno il suo modello in memoria")
	var serr := s.get_node(^"Tecnici/Logica/SerrandaMagazzino")
	check(serr.has_node(^"Lamelle") and serr.has_node(^"Cornice/Collisione") and int(serr.call(&"lamelle_visibili")) > 25,
			"la serranda c'è, chiusa, coi bordi del vano")
	var tec := s.get_node(^"Tecnici") as Node3D
	await get_tree().physics_frame
	var h := tec.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			tec.global_transform * Vector3(18.6, 10.0, 15.0), tec.global_transform * Vector3(18.6, 8.0, 15.0), 1))
	check(not h.is_empty() and absf(h.position.y) < 0.05, "e la soglia si calpesta")

	print("La porta aspetta (PC lento)")
	Game.ritardo_thread_test = RITARDO
	var porta := s.get_node(^"Tecnici/Logica/SalaPompe/Maniglione") as PortaManiglione
	porta.bloccata = false
	var p := GameState.player
	p.teleport(tec.global_transform * Vector3(44.6, 0.05, 1.4), 0.0, 0.0)
	AttesaZone.pronta(&"risalita")
	# (l'ordine del checkpoint vero: è cambiato una volta, da 5 a 50)
	GameState.capture_snapshot("prova_pozzo", (s.get_node(CP + "CheckpointPozzo") as Checkpoint).order, p.global_transform)
	await _frames(3)
	AttesaZone.pronta(&"risalita")
	porta._on_interact(p)
	check(porta.in_attesa and not porta.is_open, "col raccordo non pronto il maniglione scatta e la porta aspetta")
	var peggio := 0.0
	var t0 := Time.get_ticks_msec()
	while ra.raccordo == null or ra.lavori_in_corso():
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		peggio = maxf(peggio, (Time.get_ticks_usec() - t) / 1000.0)
		AttesaZone.pronta(&"risalita")
		if Time.get_ticks_msec() - t0 > 40000:
			break
	check(ra.raccordo != null and AttesaZone.e_pronta(RaccordoARichiesta.ZONA), "il raccordo arriva da solo (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("  fotogramma più lungo mentre si costruisce: %.0f ms" % peggio)
	check(peggio < 250.0, "senza fermare il gioco")
	check(not ra.raccordo.visible or porta.is_open, "e non si disegna finché la porta è chiusa")
	for i in 240:
		await get_tree().process_frame
		if porta.is_open:
			break
	check(porta.is_open, "poi la porta si apre")
	await _frames(3)
	check(ra.raccordo.visible, "e il raccordo si vede")
	check(not serr.has_node(^"Cornice"), "i bordi doppi della serranda sono via")
	var rosse := ra.raccordo.find_children("emergenza_*", "", true, false).size()
	check(rosse == 11, "le sue rosse d'emergenza sono quelle di prima (%d)" % rosse)
	var look := tec.get_node(^"LuciTecnici") as LookTecnici
	check(look.has_node(^"GI_Raccordo"), "e la luce indiretta anche")
	Game.ritardo_thread_test = 0.0

	print("Ripartenze")
	for nome in ["CheckpointSalaPompe", "CheckpointRisveglio", "CheckpointT7Inizio", "CheckpointRaccordo", "CheckpointMagazzino", "CheckpointSerranda"]:
		s = get_tree().current_scene
		var cp := s.get_node(CP + nome) as Checkpoint
		GameState.capture_snapshot(GameState.persist_key(cp), cp.order, cp.get_spawn_transform())
		var dove := cp.get_spawn_transform().origin
		GameState.respawn()
		await _frames(2)
		s = await _sala()
		var r2 := s.get_node_or_null(^"Tecnici/RaccordoARichiesta") as RaccordoARichiesta
		var c_e := r2 != null and r2.raccordo != null and not r2.lavori_in_corso()
		await _frames(60)
		var d := GameState.player.global_position.distance_to(dove)
		check(c_e and d < 0.6, "%s: il raccordo c'è già e il giocatore è al suo posto (a %.2f m)" % [nome, d])
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
