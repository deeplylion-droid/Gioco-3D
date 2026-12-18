extends Node
## Collaudo 0.6.0 (9682c6c7), punto 5: il joypad con ingressi finti (Input.parse_input_event), nel gioco vero, senza
## schermo, tempo di gioco (--fixed-fps 60). JP:. F9 Risalita (zaino già preso, al buio).
## Misure: levetta sinistra avanti (m in 1 s), L3 e corsa che finisce con la levetta al centro, levetta destra (gradi al
## secondo, con la sensibilità 1 e 2), B accovacciato, A salto, RT spruzzo, LT aspira (vicino all'acqua: c'è quella del
## fiume?), Start pausa e B indietro, la scena di morte saltata tenendo A (quanto dura, e senza A), la vibrazione
## (Vibrazione.registro) con l'opzione accesa e spenta.
## Uso: godot --headless --path . --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/joypad_collaudo.gd

var difetti: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _asse(asse: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = asse
	e.axis_value = v
	Input.parse_input_event(e)


func _tasto(b: int, giu: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = giu
	Input.parse_input_event(e)


func _premi(b: int) -> void:
	_tasto(b, true)
	await _fisica(3)
	_tasto(b, false)
	await _fisica(3)


func _p() -> Player:
	return GameState.player as Player


func _arriva(vecchio: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var g := GameState.player
		if s and String(s.name) != "Caricamento" and g and is_instance_valid(g) and g.get_instance_id() != vecchio and g.is_inside_tree() \
				and not GameState.is_dying and not GameState.is_restoring() and g.input_enabled:
			return true
	return false


func _difetto(s: String) -> void:
	difetti.append(s)
	print("JP: DIFETTO " + s)


func _cammina(nome: String, sec: float) -> float:
	var p := _p()
	var a := p.global_position
	await _fisica(int(sec * 60.0))
	var d := Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()
	print("JP: %s: %.2f m in %.1f s (%.2f m/s)" % [nome, d, sec, d / sec])
	return d / sec


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	print("JP: F9 risalita: %s" % MenuProva.parti(get_tree(), "risalita"))
	if not await _arriva(0):
		var g := GameState.player
		print("JP: non arrivato: scena %s, giocatore %s, input %s, morendo %s, ripristino %s" % [get_tree().current_scene.name if get_tree().current_scene else "-",
				g != null, g.input_enabled if g and is_instance_valid(g) else "-", GameState.is_dying, GameState.is_restoring()])
		Game.esci(1)
		return
	await _fisica(60)
	var p := _p()
	print("JP: arrivato, giocatore %s, zaino %s, joypad %s" % [p.global_position.snappedf(0.1), p.water_pack.equipped if p.water_pack else "-", Tasti.usa_joypad()])
	# --- muoversi, correre con L3: ogni tratto dallo stesso punto e verso il lato più libero (16 direzioni)
	var start := p.global_position
	var sp := p.get_world_3d().direct_space_state
	var best_yaw := 0.0
	var best := 0.0
	for k in 16:
		var yaw := TAU * k / 16.0
		var d := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(start + Vector3.UP, start + Vector3.UP + d * 20.0, Layers.WORLD))
		var l := 20.0 if h.is_empty() else start.distance_to(h.position)
		if l > best:
			best = l
			best_yaw = yaw
	print("JP: tratti verso yaw %.0f gradi, spazio libero %.1f m" % [rad_to_deg(best_yaw), best])
	p.teleport(start, best_yaw, 0.0)
	await _fisica(10)
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	var v_c := await _cammina("levetta sinistra avanti", 1.0)
	print("JP: dispositivo dopo la levetta: joypad %s" % Tasti.usa_joypad())
	if not Tasti.usa_joypad():
		_difetto("la levetta non fa passare al joypad")
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _fisica(20)
	p.teleport(start, best_yaw, 0.0)
	await _fisica(10)
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	await _fisica(10)
	await _premi(JOY_BUTTON_LEFT_STICK)
	print("JP: dopo L3: corre %s" % p.sta_correndo())
	var v_r := await _cammina("dopo L3, levetta ancora avanti (corre)", 1.0)
	if v_r < v_c * 1.2:
		_difetto("L3 non fa correre (%.2f contro %.2f m/s)" % [v_r, v_c])
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _fisica(30)
	print("JP: levetta al centro: corre ancora %s" % p.sta_correndo())
	p.teleport(start, best_yaw, 0.0)
	await _fisica(10)
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	var v_c2 := await _cammina("di nuovo avanti senza L3", 1.0)
	if v_c2 > v_c * 1.15:
		_difetto("la corsa non finisce con la levetta al centro (%.2f m/s)" % v_c2)
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _fisica(30)
	p.teleport(start, best_yaw, 0.0)
	await _fisica(10)
	# --- guardare con la levetta destra, sensibilità 1 e 2
	for s in [1.0, 2.0]:
		Grafica.imposta("sensibilita_levetta", s)
		await _fisica(2)
		var y0 := p.yaw
		_asse(JOY_AXIS_RIGHT_X, 1.0)
		await _fisica(30)
		_asse(JOY_AXIS_RIGHT_X, 0.0)
		await _fisica(2)
		var dy := rad_to_deg(absf(wrapf(p.yaw - y0, -PI, PI))) * 2.0
		print("JP: levetta destra tutta a destra, sensibilità %.1f: %.0f gradi al secondo" % [s, dy])
	Grafica.imposta("sensibilita_levetta", 1.0)
	var pi0 := p.pitch
	_asse(JOY_AXIS_RIGHT_Y, -1.0)
	await _fisica(15)
	_asse(JOY_AXIS_RIGHT_Y, 0.0)
	print("JP: levetta destra su: beccheggio da %.1f a %.1f gradi" % [rad_to_deg(pi0), rad_to_deg(p.pitch)])
	# --- B accovacciato, A salto
	var occhi0 := p.get_eye_position().y
	_tasto(JOY_BUTTON_B, true)
	await _fisica(40)
	var occhi_b := p.get_eye_position().y
	_tasto(JOY_BUTTON_B, false)
	await _fisica(40)
	print("JP: B: occhi da %.2f a %.2f m (accovacciato), dopo il rilascio %.2f" % [occhi0, occhi_b, p.get_eye_position().y])
	if occhi0 - occhi_b < 0.3:
		_difetto("B non fa abbassare")
	var y0j := p.global_position.y
	var top := y0j
	_tasto(JOY_BUTTON_A, true)
	for i in 30:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y)
	_tasto(JOY_BUTTON_A, false)
	await _fisica(40)
	print("JP: A: salto di %.2f m" % (top - y0j))
	if top - y0j < 0.2:
		_difetto("A non fa saltare")
	# --- RT spruzzo, LT aspira
	var pack := p.water_pack
	pack.set_tank_amount(pack.tank_capacity)
	var prima := pack.tank_amount
	_asse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _fisica(40)
	var spruzza := pack.is_spraying
	_asse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _fisica(10)
	print("JP: RT: spruzza %s, serbatoio da %.2f a %.2f" % [spruzza, prima, pack.tank_amount])
	if not spruzza and pack.tank_amount >= prima:
		_difetto("RT non spruzza")
	_asse(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _fisica(20)
	print("JP: LT: aspira %s (aspira davvero solo puntando l'acqua: qui è l'azione premuta: %s)" % [pack.is_sucking, Input.is_action_pressed(&"suck")])
	if not Input.is_action_pressed(&"suck"):
		_difetto("LT non preme l'azione aspira")
	_asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _fisica(10)
	# --- Start pausa, B indietro
	_tasto(JOY_BUTTON_START, true)
	await _fisica(3)
	_tasto(JOY_BUTTON_START, false)
	await _fisica(10)
	var in_pausa := get_tree().paused
	print("JP: Start: in pausa %s" % in_pausa)
	_tasto(JOY_BUTTON_B, true)
	await _fisica(3)
	_tasto(JOY_BUTTON_B, false)
	await _fisica(10)
	print("JP: B nel menu di pausa: in pausa %s" % get_tree().paused)
	if not in_pausa:
		_difetto("Start non mette in pausa")
	if get_tree().paused:
		_tasto(JOY_BUTTON_START, true)
		await _fisica(3)
		_tasto(JOY_BUTTON_START, false)
		await _fisica(10)
		print("JP: Start di nuovo: in pausa %s" % get_tree().paused)
	# --- la vibrazione: opzione accesa, una morte; la scena saltata tenendo A
	Vibrazione.registro = []
	Grafica.imposta("vibrazione", true)
	await _fisica(2)
	var v0 := p.get_instance_id()
	var t0 := Engine.get_physics_frames()
	GameState.kill_player(&"prova")
	await _fisica(30)
	_tasto(JOY_BUTTON_A, true)
	var ok := await _arriva(v0)
	_tasto(JOY_BUTTON_A, false)
	var t_salto := (Engine.get_physics_frames() - t0) / 60.0
	print("JP: morte tenendo A dopo 0,5 s: ripartito %s in %.1f s; vibrazioni registrate %s" % [ok, t_salto, Vibrazione.registro])
	if (Vibrazione.registro as Array).is_empty():
		_difetto("nessuna vibrazione alla morte con l'opzione accesa")
	await _fisica(60)
	Vibrazione.registro = []
	Grafica.imposta("vibrazione", false)
	await _fisica(2)
	var v1 := _p().get_instance_id()
	t0 = Engine.get_physics_frames()
	GameState.kill_player(&"prova")
	ok = await _arriva(v1)
	var t_intera := (Engine.get_physics_frames() - t0) / 60.0
	print("JP: morte senza A: ripartito %s in %.1f s; vibrazioni con l'opzione spenta %s" % [ok, t_intera, Vibrazione.registro])
	if not (Vibrazione.registro as Array).is_empty():
		_difetto("vibrazione con l'opzione spenta")
	if t_salto >= t_intera - 0.5:
		_difetto("tenendo A la scena di morte non si salta (%.1f contro %.1f s)" % [t_salto, t_intera])
	Grafica.imposta("vibrazione", true)
	Vibrazione.registro = null
	print("JP: difetti %d" % difetti.size())
	for d in difetti:
		print("JP:   " + d)
	print("JP: finito")
	Game.esci(0)
