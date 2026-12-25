extends Node
## CI: {"nome": "La strada della sala al buio: la fila di lumini e le vetrate"}
## Nella sala vera: prima del blackout la fila è spenta; al blackout si accende tutta, attaccata al muro, senza ombre; quello
## spento col getto resta spento; una lampada sola è molto più forte delle altre rosse; le vetrate ci sono.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/luce/test_fila_lumini.gd

var _male := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, si: bool) -> void:
	print("  ok  " if si else "  MALE  ", cosa)
	if not si:
		_male += 1


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	for i in 30:
		await get_tree().physics_frame
	var sala := get_tree().current_scene
	var regia := sala.find_child("RegiaDellaSala", true, false) as LuciSalaRegia
	var fila := regia.find_children("Lumino*", "LuminoNotte", false, false)
	_ok("otto lumini, tutti contro un muro (%d)" % fila.size(), fila.size() == LuciSalaRegia.FILA.size())
	_ok("prima del blackout sono spenti", fila.all(func(l: LuminoNotte) -> bool: return not l.acceso))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await get_tree().process_frame
	_ok("al blackout la strada è accesa", fila.all(func(l: LuminoNotte) -> bool: return l.acceso and l._luce.visible and not l._luce.shadow_enabled))
	var l0 := fila[0] as LuminoNotte
	for i in 30:
		(l0.find_children("*", "WaterHitbox", true, false)[0] as WaterHitbox).receive_water(0.1, Vector3.ZERO, Vector3.FORWARD)
		await get_tree().physics_frame
	GameState.luci_cambiate.emit(GameState.luci)
	await get_tree().process_frame
	_ok("quello spento col getto non si riaccende da solo", not l0.acceso)
	var energie := LuciSalaRegia.BASSE_ENERGIE.duplicate()
	energie.sort()
	_ok("una lampada sola chiama: vale più del doppio della seconda", float(energie[-1]) > 2.0 * float(energie[-2]))
	var v := sala.get_node(^"Gioco/Vetrate") as Vetrate
	_ok("le due vetrate ci sono", v._luci.size() == 2 and AcquarioVetro.vivo)
	print("FILA DEI LUMINI: %s" % ("tutto bene" if _male == 0 else "%d controlli falliti" % _male))
	Game.esci(1 if _male else 0)
