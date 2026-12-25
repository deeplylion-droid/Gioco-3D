extends Node
## Passata la serranda si può tornare indietro nel magazzino: il deposito dei premi non c'è più, e davanti ai suoi due vani (bocca dello
## scivolo, montacarichi) sono calate due serrandine. Prima si vedeva il vuoto e ci si cadeva dentro (collaudo, 25 dicembre).
## Prima della serranda, col deposito al suo posto, le serrandine non ci sono e i vani sono aperti.
## CI: {"nome": "I due vani del deposito: chiusi quando di là non c'è niente, aperti quando il deposito c'è"}

const LEVEL := "res://scenes/sala_principale.tscn"
## Il centro dei due vani nel muro ovest del magazzino (z del mondo).
const VANI := {"la bocca dello scivolo": 28.8, "il montacarichi": 21.5}
var _ok := 0
var _ko := 0
var p: Player
var d: DepositoARichiesta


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


func _riparti(nome: String) -> void:
	GameState.prepara_ripresa(JSON.parse_string(FileAccess.get_file_as_string("res://assets/prova/%s.json" % nome)))
	get_tree().change_scene_to_file(LEVEL)
	await _passi(3)
	for i in 1500:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			break
	await _passi(10)
	p = GameState.player
	d = get_tree().current_scene.get_node(^"Risalita/Deposito") as DepositoARichiesta


## Che cosa incontra chi guarda dritto nel vano: [quanto lontano dal muro (x), è una serrandina].
func _raggio(z: float) -> Array:
	var q := PhysicsRayQueryParameters3D.create(Vector3(-15.0, 1.2, z), Vector3(-24.0, 1.2, z), Layers.WORLD)
	q.exclude = [p.get_rid()]
	var h := p.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return [-INF, false]
	return [(h.position as Vector3).x, (h.collider as Node).get_parent().name == &"VaniChiusi"]


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	print("1. Ripartendo dalla serranda, il deposito non c'è")
	await _riparti("sala_buio")
	for i in 900:
		if is_instance_valid(d._chiusure):
			break
		await get_tree().physics_frame
	await _passi(5)
	check(d._radice == null, "il deposito è stato tolto")
	check(is_instance_valid(d._chiusure) and d._chiusure.is_visible_in_tree(), "le due serrandine ci sono")
	for nome: String in VANI:
		var r := _raggio(VANI[nome])
		check(r[1] and absf(float(r[0]) + 18.3) < 0.35, "%s è chiusa (x %.2f)" % [nome, r[0]])
	if is_instance_valid(d._chiusure):
		var pile := d._chiusure.find_children("Lamelle*", "MultiMeshInstance3D", true, false)
		var basse := pile.map(func(m: MultiMeshInstance3D) -> float: return (m.global_transform * ((m.get_meta(&"trasformazioni") as Array)[0] as Transform3D) * m.multimesh.mesh.get_aabb()).position.y)
		check(pile.size() == 2 and basse.all(func(y: float) -> bool: return absf(y) < 0.02), "arrivano fino a terra (%s)" % str(basse))
	for nome: String in VANI:
		p.teleport(Vector3(-16.6, 0.05, VANI[nome]), PI * 0.5, 0.0)
		await _passi(10)
		Input.action_press(&"move_forward")
		await _passi(150)
		Input.action_release(&"move_forward")
		check(p.global_position.x > -18.3 and p.global_position.y > -0.1, "camminandoci contro ci si ferma (%s: %s)" % [nome, p.global_position.snapped(Vector3.ONE * 0.01)])

	print("2. Prima della serranda, col deposito al suo posto")
	await _riparti("deposito")
	var t0 := Time.get_ticks_msec()
	while (d._radice == null or d._costruendo) and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().physics_frame
	await _passi(10)
	check(d._radice != null and not d._costruendo, "il deposito c'è")
	check(not is_instance_valid(d._chiusure) or not d._chiusure.visible, "le serrandine non ci sono")
	var r := _raggio(VANI["la bocca dello scivolo"])
	check(not r[1] and float(r[0]) < -18.7, "la bocca dello scivolo è aperta (x %.2f)" % r[0])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
