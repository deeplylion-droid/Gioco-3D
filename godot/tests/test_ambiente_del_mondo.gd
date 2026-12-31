extends Node
## La sala tiene il suo ambiente (cielo, nebbia, tonalità, riflessi, esposizione) anche entrando dal caricamento, quando nell'albero c'è la camera
## nascosta di OcchioVuoto col suo mondo. Dalla 0.8.2 lo dava a lei: la sala, la torre, le condotte e il tunnel restavano senza fino alla prima morte.
## Senza schermo OcchioVuoto non nasce, e nessuna prova se ne accorgeva: qui se ne mette uno finto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ambiente_del_mondo.gd

const SCENA := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var occhio := SubViewport.new()
	occhio.name = "OcchioVuoto"
	occhio.own_world_3d = true
	get_tree().root.add_child(occhio)
	var suo := WorldEnvironment.new()
	suo.environment = RiscaldamentoShader.ambiente()
	occhio.add_child(suo)
	var com_era := suo.environment
	get_tree().change_scene_to_file(SCENA)
	for i in 1800:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == SCENA and GameState.player and is_instance_valid(GameState.player):
			break
	for i in 30:
		await get_tree().process_frame
	var mondo := get_viewport().find_world_3d()
	check(suo.environment == com_era, "la camera nascosta tiene il suo ambiente")
	check(mondo.environment != null and mondo.environment != com_era, "la sala ha il suo (%s)" % _dice(mondo.environment))
	occhio.free()
	for i in 5:
		await get_tree().process_frame
	check(mondo.environment != null and mondo.environment.volumetric_fog_enabled and mondo.environment.background_mode == Environment.BG_SKY,
			"e lo tiene quando la camera nascosta se ne va: cielo e nebbia (%s)" % _dice(mondo.environment))
	check(mondo.camera_attributes != null, "con la messa a fuoco della sala")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _dice(e: Environment) -> String:
	return "nessuno" if e == null else "sfondo %d, nebbia %s %.3f, esposizione %.2f, tonalità %d" % [e.background_mode, e.volumetric_fog_enabled, e.volumetric_fog_density, e.tonemap_exposure, e.tonemap_mode]
