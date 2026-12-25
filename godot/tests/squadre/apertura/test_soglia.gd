extends Node
## La traversata nella sala vera: si entra, il copione arriva da solo all'onda, si cammina sempre, alla fine tutto torna.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var guai := 0
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	await get_tree().scene_changed
	var sala := get_tree().current_scene
	var s := sala.get_node_or_null(^"SogliaApertura") as SogliaApertura
	if s == null:
		printerr("ERRORE la sala non monta SogliaApertura")
		get_tree().quit(1)
		return
	for i in 10:
		await get_tree().physics_frame
	var p := GameState.player
	p.teleport(Vector3(0.0, 0.05, 18.6), 0.0)
	p.input_enabled = true
	var vetro := sala.find_child("sala_cupola_vetro", true, false) as MeshInstance3D
	var materiale := vetro.get_surface_override_material(0)
	var maschere := {}
	for l: Light3D in sala.get_node(^"Sala/Luci").find_children("*", "Light3D", true, false):
		maschere[l] = l.light_cull_mask
	Engine.time_scale = 4.0
	var soglia := sala.get_node_or_null(^"Gioco/SogliaSala") as SogliaSala
	guai += _se(soglia == null, "la sala non ha SogliaSala")
	var lampi := [0]
	for look in get_tree().get_nodes_in_group(&"look_sala"):
		if look is LookSala and (look as LookSala).tempesta:
			(look as LookSala).tempesta.lampo.connect(func(_f): lampi[0] += 1)
	s.set_physics_process(true)
	if soglia:
		soglia.comincia()
	var visto := false
	var fermi := 0
	var t := 0.0
	var scheda := false
	while t < 62.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if s.traversata and s.traversata.in_corso:
			if not visto:
				guai += _se(soglia and not soglia.fatta, "l'onda arriva prima che finisca la soglia della sala")
				guai += _se(lampi[0] != 1, "alla soglia un lampo solo, non %d" % lampi[0])
			visto = true
			scheda = scheda or RegiaLuce._fissa != null
			if not p.input_enabled:
				fermi += 1
		elif visto:
			break
	guai += _se(sala.get_node_or_null(^"ImprontePiscina") == null, "niente impronte sul bordo della piscina")
	Engine.time_scale = 1.0
	for i in 5:
		await get_tree().process_frame
	guai += _se(not visto, "in 62 s l'onda non è arrivata")
	guai += _se(RegiaLuce.scheda() != null and not scheda, "la traversata non passa dal banco luci")
	guai += _se(fermi > 0, "comandi tolti per %d passi" % fermi)
	guai += _se(not s.fatta or not bool(s.save_state().fatta), "non si ricorda di averla fatta")
	guai += _se(vetro.get_surface_override_material(0) != materiale, "il vetro non è tornato")
	guai += _se(RegiaLuce._fissa != null, "la scheda della traversata è rimasta sul banco luci")
	for l: Light3D in maschere:
		guai += _se(is_instance_valid(l) and l.light_cull_mask != maschere[l], "%s non è tornata" % l.name)
	print("TEST SOGLIA: %s (onda finita a %.0f s)" % ["OK" if guai == 0 else "%d ERRORI" % guai, t])
	get_tree().quit(1 if guai else 0)


func _se(male: bool, che: String) -> int:
	if male:
		printerr("ERRORE ", che)
	return 1 if male else 0
