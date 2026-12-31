extends Node
## Quale ambiente (cielo, esposizione, luce ambiente, nebbia) vede davvero la camera lungo la strada di una partita nuova: dal corridoio alla
## sala e indietro. Le stanze mettono il loro sulla camera quando ci si entra e rimettono quello di prima quando si esce: conta l'ordine.
## Gira sulla 0.6.1 e adesso. Uso: godot --headless --path <gioco> --fixed-fps 60 --script res://tests/run.gd -- /percorso/chi_fa_l_aria.gd

const STRADA := [
	Vector3(4.8, 0, 39.6), Vector3(-5.0, 0, 39.6), Vector3(-5.0, 0, 32.0), Vector3(0.1, 0, 30.0), Vector3(0.1, 0, 24.0), Vector3(0.0, 0, 21.0), Vector3(0.0, 0, 19.2),
	Vector3(2.4, 0, 16.6), Vector3(5.8, 0, 13.4), Vector3(6.6, 0, 9.0), Vector3(8.0, 0, 4.4), Vector3(8.2, 0, 0.0), Vector3(8.2, 0, -3.0), Vector3(8.2, 0, -8.6),
	Vector3(0.0, 0, -12.6), Vector3(-8.4, 0, -12.6), Vector3(-12.5, 0, -4.5), Vector3(-9.0, 0, 2.0), Vector3(-8.6, 0, 9.0), Vector3(0.0, 0, 18.4), Vector3(0.1, 0, 24.0), Vector3(0.0, 0, 18.4),
	Vector3(11.0, 0, 10.0), Vector3(8.0, 0, 4.4),
]


func _ready() -> void:
	_run.call_deferred()


func _nome(env: Environment) -> String:
	if env == null:
		return "nessuno"
	if env.resource_path != "":
		return env.resource_path.get_file()
	return "%s, ambiente %s x%.2f" % ["nero" if env.background_mode == Environment.BG_COLOR else "cielo", env.ambient_light_color, env.ambient_light_energy]


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and GameState.player.input_enabled:
			break
	var p := GameState.player
	for i in 1500:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.set_physics_process(false)
	var liv := get_tree().current_scene
	print("zone: tecnici %s, interni %s" % [liv.find_children("*", "", true, false).filter(func(n): return n.get_script() and String(n.get_script().resource_path).ends_with("look_tecnici.gd")).map(func(n): return n.get("_zona")),
			liv.find_children("*", "", true, false).filter(func(n): return n.get_script() and String(n.get_script().resource_path).ends_with("look_interni.gd")).map(func(n): return n.get("_zona"))])
	var prima := ""
	for i in range(1, STRADA.size()):
		var da: Vector3 = STRADA[i - 1]
		var a: Vector3 = STRADA[i]
		var n := maxi(2, int(da.distance_to(a) / 0.25))
		for k in n + 1:
			p.teleport(da.lerp(a, float(k) / n), 0.0, 0.0)
			await get_tree().process_frame
			await get_tree().process_frame
			var cam := get_viewport().get_camera_3d()
			var w := cam.get_world_3d()
			var env := cam.environment if cam.environment else w.environment
			var ora := "%s%s | esposizione %.2f, cielo x%.2f, nebbia %.3f" % ["(camera) " if cam.environment else "(mondo) ", _nome(env), env.tonemap_exposure if env else 0.0,
					env.background_energy_multiplier if env else 0.0, env.volumetric_fog_density if env else 0.0]
			if ora != prima:
				prima = ora
				print("  da %s (camera %s): %s" % [p.global_position.snapped(Vector3.ONE * 0.1), cam.global_position.snapped(Vector3.ONE * 0.1), ora])
	print("RISULTATO: fatto, 0 falliti")
	get_tree().quit()
