extends Node
## CI: {"nome": "Le luci con una sagoma non spariscono al preset basso"}
## La sagoma (light_projector) si proietta con la matrice dell'ombra: senza ombra il fascio sparisce. Al basso ogni luce che la
## perde deve andare senza sagoma e restare accesa; tornando all'alto la riprende. Prima con luci finte, poi con quelle vere
## della sala, degli interni e dei tecnici, le vetrate accese e l'occhio di lei.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/luce/test_sagome_al_basso.gd

var _male := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, si: bool) -> void:
	print("  ok  " if si else "  MALE  ", cosa)
	if not si:
		_male += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _finta(priorita: int, ombra: bool) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_projector = SagomeLuce.dai(&"sbarre")
	l.shadow_enabled = ombra
	l.set_meta(&"grafica_priorita_ombra", priorita)
	add_child(l)
	return l


## Tutte le luci dell'albero con una sagoma, o a cui è stata tolta.
func _con_sagoma() -> Array:
	return get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool:
		return l.light_projector != null or l.has_meta(&"grafica_sagoma"))


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	var tiene := _finta(0, true)
	var perde := _finta(1, true)
	var mai := _finta(1, false)
	await _frames(3)
	_ok("chi tiene l'ombra tiene la sagoma", tiene.shadow_enabled and tiene.light_projector != null)
	_ok("chi la perde va senza sagoma, accesa", not perde.shadow_enabled and perde.light_projector == null and perde.light_energy > 0.0)
	_ok("anche chi l'ombra non l'ha mai avuta", mai.light_projector == null)
	Grafica.applica_preset("alto")
	await _frames(3)
	_ok("all'alto la sagoma torna", perde.shadow_enabled and perde.light_projector != null and mai.light_projector != null
			and is_equal_approx(Grafica.forza_senza_sagoma(perde, 0.3), 1.0))
	Grafica.applica_preset("basso")
	var occhio := LuceOcchio.new()
	add_child(occhio)
	await _frames(3)
	occhio.accendi(Vector3(0, 0, 5), 0.05)
	await _frames(30)
	_ok("l'occhio di lei: fascio liscio e acceso (%.2f)" % occhio.light_energy, occhio.light_projector == null and occhio.visible and occhio.light_energy > 0.0)
	for l: Node in [tiene, perde, mai, occhio]:
		l.queue_free()

	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await _frames(1)
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	await _frames(40)
	var luci := _con_sagoma()
	for l: Light3D in luci:
		print("  INFO ", l.name, ": ", "tiene l'ombra" if l.shadow_enabled else "senza ombra", ", ", "con la sagoma" if l.light_projector else "liscia")
	_ok("nella sala vera nessuna ha la sagoma senza l'ombra (%d luci)" % luci.size(), luci.size() >= 4
			and luci.all(func(l: Light3D) -> bool: return l.shadow_enabled or l.light_projector == null))
	var v := get_tree().current_scene.get_node(^"Gioco/Vetrate") as Vetrate
	for c in v._luci:
		(c[1] as Node).set(&"fill", 0.94)
		(c[1].get_node(^"LuceAcquario") as Light3D).visible = true
	v._process(0.016)
	_ok("le vetrate accese, lisce, a poco meno di metà forza", v._luci.size() == 2 and v._luci.all(func(c: Array) -> bool:
		return c[0].visible and c[0].light_projector == null and c[0].light_energy > 5.0 and c[0].light_energy < 8.0))
	print("SAGOME AL BASSO: %s" % ("tutto bene" if _male == 0 else "%d controlli falliti" % _male))
	Game.esci(1 if _male else 0)
