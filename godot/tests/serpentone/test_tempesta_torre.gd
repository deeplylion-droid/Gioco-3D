extends Node
## La tempesta della torre (TempestaTorre): la paperella non nasce davanti agli occhi, e chi riparte da metà discesa non si vede cadere
## addosso i vetri che erano già caduti (collaudo del 31 dicembre 2026).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/serpentone/test_tempesta_torre.gd

var _ok := 0
var _no := 0
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func _check(nome: String, vero: bool, quanto := "") -> void:
	if vero:
		_ok += 1
		print("  ok  ", nome, "  ", quanto)
	else:
		_no += 1
		printerr("  KO  ", nome, "  ", quanto)


func _run() -> void:
	GameState.save_to_disk = false
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child(_p)
	_p.process_mode = Node.PROCESS_MODE_DISABLED
	print("1. La paperella")
	var t := await _torre(Vector3(21.4, 0.0, -15.0))
	var pap := t.paperella
	_check("c'è già quando si entra", pap != null and pap.is_visible_in_tree())
	await get_tree().physics_frame
	await get_tree().physics_frame
	var h := t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pap.global_position + Vector3.UP * 0.6, pap.global_position + Vector3.DOWN))
	_check("poggia sul grigliato", h and absf(h["position"].y - pap.global_position.y) < 0.003, "piano %.3f, lei %.3f" % [h["position"].y if h else NAN, pap.global_position.y])
	var dov_era := pap.position
	await _secondi(1.0)
	_check("dal portone resta ferma", pap.position.is_equal_approx(dov_era))
	var nodi := t.get_child_count()
	_vai(Vector3(24.1, 0.0, -18.9))
	var minimo := INF
	var fuori := 0.0
	for i in 240:
		await get_tree().process_frame
		if pap.position.y > -1.0:
			# la più vicina delle sbarre dell'orlo, quando le passa in mezzo (metà larghezza 11 cm)
			fuori = maxf(fuori, dov_era.distance_to(pap.position) if i == 0 else 0.0)
			for x in [26.172, 26.586]:
				minimo = minf(minimo, absf(pap.position.x - x))
	_check("scivola da dov'era, senza salti", fuori < 0.02, "primo passo %.1f mm" % (fuori * 1000.0))
	_check("passa fra due sbarre", minimo > 0.13, "%.0f cm dal centro della sbarra" % (minimo * 100.0))
	_check("nessun nodo nuovo", t.get_child_count() == nodi)
	_check("è nella vasca di raccolta, a galla", is_instance_valid(pap) and absf(pap.position.y - TempestaTorre.PAPERA_ACQUA) < 0.1 and pap.position.z > -17.4 and pap.position.z < -12.6,
			str(pap.position.snappedf(0.01)))
	_check("nessun vetro è caduto", t.ceduti == 0)
	t.torre.queue_free()
	await get_tree().process_frame
	print("2. Ripartendo da metà discesa")
	for caso: Array in [[-6.0, 1, -11.8, 2], [-12.0, 2, -17.6, 3], [-19.3, 3, -19.3, 3]]:
		t = await _torre(Vector3(27.0, caso[0], -19.0))
		await _secondi(3.0)
		_check("da %.0f non cade niente" % caso[0], t.ceduti == caso[1] and t.find_child("VetroCheCade*", false, false) == null, "contati %d" % t.ceduti)
		_check("  e la pioggia è già quella di quel punto", t.forza > 0.44 + 0.18 * caso[1], "%.2f" % t.forza)
		_check("  e la paperella è già giù", absf(t.paperella.position.y - TempestaTorre.PAPERA_ACQUA) < 0.1)
		_vai(Vector3(27.0, caso[2], -19.0))
		await _secondi(0.3)
		_check("  scendendo oltre la soglia cade quello dopo", t.ceduti == caso[3], "contati %d" % t.ceduti)
		t.torre.queue_free()
		await get_tree().process_frame
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func _vai(dove: Vector3) -> void:
	_p.global_position = dove


func _torre(dove: Vector3) -> TempestaTorre:
	_vai(dove)
	var s := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as Node3D
	s.set(&"inseguimento_scena", null)
	add_child(s)
	var da := Time.get_ticks_msec()
	while not s.get(&"costruita") and Time.get_ticks_msec() - da < 120000:
		await get_tree().process_frame
	await get_tree().process_frame
	return s.get(&"tempesta_torre")


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame
