extends Node
## «Il tuo turno» (TurnoInfermeria): il quadretto chiama i pazienti, poi te; ti siedi, ti visitano, ti alzi; una volta sola.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/infermeria/test_turno.gd

var _ok := 0
var _no := 0
var g: Player
var inf: Node3D
var tu: TurnoInfermeria


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	print(("  ok  " if vero else "  NO  ") + cosa)
	if vero:
		_ok += 1
	else:
		_no += 1


## Secondi di gioco.
func _secondi(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _fino(vero: Callable, s: float) -> bool:
	var t := 0.0
	while t < s:
		if vero.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return vero.call()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	inf = (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	add_child(inf)
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	tu = inf.get(&"turno") as TurnoInfermeria
	var sala := inf.get(&"sala_attesa") as SalaAttesa
	g.teleport(inf.to_global(Vector3(1.3, 0.05, 0.4)), 0.0, 0.0)
	await _secondi(3.0)
	print("1. Prima")
	check(int(Audio.conteggio.get(&"turno_campanello", 0)) == 0, "senza corrente il quadretto è spento")
	(inf.get(&"interruttore") as WaterButton).powered = true
	await _secondi(3.0)
	check(int(Audio.conteggio.get(&"turno_campanello", 0)) == 1 and tu.quale < TurnoInfermeria.TU, "acceso, chiama loro")
	check(not tu._sedia.enabled and not tu._biglietto.visible, "la sedia è dell'agnello")
	inf.call(&"_su_keycard", null)
	await sala.colpo()
	print("2. Tocca a te")
	check(await _fino(func(): return tu.quale == TurnoInfermeria.TU, 6.0), "scappato l'agnello, passa gli altri e si ferma sull'omino")
	await _secondi(0.1)
	check(tu._sedia.enabled and tu._biglietto.visible and tu._luce.visible, "la sedia ha una luce e il tuo biglietto")
	check(tu._biglietto.global_position.y < inf.global_position.y + 0.34 and tu._biglietto.global_position.y > inf.global_position.y + 0.31, "il biglietto è posato sulla seduta")
	print("3. Seduto, e ci ripensi")
	g.teleport(inf.to_global(Vector3(-0.45, 0.05, 1.65)), 0.0, 0.0)
	await _secondi(0.4)
	var qui := g.global_position
	tu._sedia.interact(g)
	await _secondi(TurnoInfermeria.SIEDI + 0.5)
	check(g.seduto and absf(g.camera.global_position.y - inf.global_position.y - TurnoInfermeria.OCCHI) < 0.06, "gli occhi all'altezza dei loro (%.2f m)" % (g.camera.global_position.y - inf.global_position.y))
	check((-g.camera.global_basis.z).dot(Vector3.FORWARD) > 0.95, "guardi lo schermo")
	check(LanciaRiposta.via(g), "la lancia non sta in mezzo")
	Input.action_press(&"move_forward")
	await _secondi(0.2)
	Input.action_release(&"move_forward")
	await _secondi(1.0)
	check(not tu.seduto and not tu.fatto and g.global_position.distance_to(qui) < 0.4 and g.is_physics_processing(), "ti alzi prima: torni dov'eri, e ti chiama ancora")
	print("4. La visita")
	var cerotti := GameState.morti_totali
	tu._sedia.interact(g)
	check(await _fino(func(): return tu._al_buio and float(inf.get(&"corrente")) < 0.05, 6.0), "la luce manca")
	check(await _fino(func(): return tu.visitato and float(inf.get(&"corrente")) > 0.95, 4.0), "e torna")
	check(tu._bambola.get_parent() == sala._perni[4], "la bambola è sulle tue ginocchia")
	var viso := tu._bambola.global_position + Vector3.UP * 0.36
	var d := viso.distance_to(g.camera.global_position)
	check(d > 0.28 and d < 0.62, "il suo viso a %.0f cm dal tuo" % (d * 100.0))
	check(tu._cuore != null, "e senti il tuo cuore")
	await _secondi(1.2)
	Input.action_press(&"move_forward")
	await _secondi(0.2)
	Input.action_release(&"move_forward")
	await _secondi(1.6)
	check(not tu.seduto and g.is_physics_processing() and not g.seduto, "ti alzi")
	check(g.water_pack.view_model.visible and not LanciaRiposta.via(g), "con la lancia in mano")
	check(tu._bambola.get_parent() == inf.get(&"sedia_medico") and is_equal_approx(float(inf.get(&"corrente")), 1.0), "lei è di nuovo al suo posto")
	check(float((Audio._quadri.get(&"fonendoscopio", [0.0, 0.0]) as Array)[1]) == 0.0, "il mondo torna")
	check(GameState.morti_totali == cerotti, "i cerotti contati non cambiano")
	Input.action_press(&"interact")
	await _secondi(0.1)
	Input.action_release(&"interact")
	await _secondi(0.8)
	print("5. Una volta sola")
	check(tu.fatto and not tu._sedia.enabled and not tu._luce.visible, "il quadretto è spento, la sedia è una sedia")
	var stato := tu.save_state()
	tu.load_state({})
	check(not tu.fatto, "(senza salvataggio ricomincia)")
	tu.load_state(stato)
	check(tu.fatto, "nel salvataggio resta così")
	tu.load_state({})
	await _secondi(0.2)
	tu._sedia.interact(g)
	await _secondi(1.5)
	inf.free()
	await get_tree().process_frame
	check(g.is_physics_processing() and not g.seduto, "la zona se ne va mentre sei seduto: sei libero")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
