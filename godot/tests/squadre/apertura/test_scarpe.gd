extends Node
## Le scarpe e il televisore negli interni: si parte scalzi, E le infila, il salvataggio se le ricorda, muoversi fa alzare
## subito; chi non le vede se le ritrova ai piedi. Il televisore non sta dove si passa e il cavo ha i due capi al posto giusto.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var guai := 0
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	for i in 30:
		await get_tree().physics_frame
	var l := get_tree().current_scene as Node3D
	var p := GameState.player
	var sc: ScarpeInFila
	var tv: TelevisoreTrascinato
	for n in l.get_children():
		if n is ScarpeInFila:
			sc = n
		elif n is TelevisoreTrascinato:
			tv = n
	guai += _se(sc == null, "negli interni non ci sono le scarpe")
	guai += _se(tv == null or not tv.has_node(^"Televisore/Vetro") or not tv.has_node(^"CavoArancione"), "negli interni non c'è il televisore col vetro e il cavo")
	if guai:
		get_tree().quit(1)
		return
	guai += _se(not Audio.scalzo or sc.prese, "non si parte scalzi")
	p.teleport(l.to_global(Vector3(8.2, 0.05, -7.5)), PI * 0.5)
	p.input_enabled = true
	for i in 10:
		await get_tree().physics_frame
	sc._on_interact(p)
	for i in 200:
		await get_tree().physics_frame
	guai += _se(not sc.prese or Audio.scalzo or sc._tue.visible, "dopo E le scarpe non sono ai piedi")
	guai += _se(not bool(sc.save_state().get("prese", false)), "il salvataggio non se le ricorda")
	var da := p.global_position
	Input.action_press("move_back")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_back")
	guai += _se(p.global_position.distance_to(da) < 0.4, "dopo essersi infilati le scarpe non si cammina")
	# seduti, un passo fa alzare subito
	sc.prese = false
	sc.enabled = true
	sc.set_physics_process(true)
	sc._on_interact(p)
	for i in 24:
		await get_tree().physics_frame
	Input.action_press("move_back")
	for i in 6:
		await get_tree().physics_frame
	Input.action_release("move_back")
	guai += _se(not sc.prese, "muoversi da seduti non fa alzare")
	# chi non le vede: passato e lontano, se le ritrova ai piedi
	sc.prese = false
	sc._seduto_t = -1.0
	sc._vicino = true
	sc.set_physics_process(true)
	p.teleport(l.to_global(Vector3(16.0, 0.05, -1.3)), -PI * 0.5)
	for i in 20:
		await get_tree().physics_frame
	guai += _se(not sc.prese, "chi se ne va senza vederle resta scalzo")
	guai += _se(TelevisoreTrascinato.CAVO[0].distance_to(TelevisoreTrascinato.DOVE + Vector3.UP * 0.12) > 0.25, "il cavo non parte dal televisore")
	guai += _se(TelevisoreTrascinato.CAVO[-1].distance_to(TelevisoreTrascinato.PRESA) > 0.06, "il cavo non arriva alla presa")
	print("TEST SCARPE: %s" % ("OK" if guai == 0 else "%d guai" % guai))
	get_tree().quit(1 if guai else 0)


func _se(male: bool, che: String) -> int:
	if male:
		printerr("ERRORE ", che)
	return 1 if male else 0
