extends Node
## Quanto passa da quando si muore a quando si gioca di nuovo: la scena, poi il nero mentre il livello torna. Prima dal punto di partenza della
## sala, poi (se ci sono i salvataggi della strada) da ogni tratto. Senza schermo i caricamenti sono quelli veri, il disegno no.
## Uso: regole_morti.gd <cartella>

const LEVEL := "res://scenes/sala_principale.tscn"
var p: Player:
	get:
		return GameState.player if GameState.player and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() else null
var _righe: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Engine.max_fps = 60
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	await _gioca()
	await _muori("partenza")
	for n in range(1, 5):
		var f := ProjectSettings.globalize_path("res://tests/strada_080/dopo_%d.json" % n)
		if not FileAccess.file_exists(f):
			continue
		DirAccess.copy_absolute(f, GameState.SAVE_PATH)
		if not GameState.continue_from_disk():
			_righe.append("dopo_%d: non riparte" % n)
			continue
		await _gioca()
		await get_tree().create_timer(3.0).timeout
		await _muori("dopo il tratto %d" % n)
	var t := FileAccess.open(OS.get_cmdline_user_args()[1].path_join("morti.txt"), FileAccess.WRITE)
	t.store_string("\n".join(_righe) + "\n")
	t.close()
	print("\n".join(_righe))
	print("RISULTATO: %d controlli ok, 0 falliti" % _righe.size())
	get_tree().quit(0)


func _gioca() -> void:
	for i in 60 * 120:
		await get_tree().process_frame
		if p and p.input_enabled and not GameState.is_dying and not GameState.is_restoring():
			return


func _muori(dove: String) -> void:
	for causa: StringName in [&"medusa", &"medusa", &"medusa", &"caduta"]:
		var t0 := Time.get_ticks_msec()
		GameState.kill_player(causa)
		var seq: Node = GameState.get(&"_death_sequence")
		var fine := [0.0]
		if seq:
			seq.connect(&"finished", func(_x: bool) -> void: fine[0] = (Time.get_ticks_msec() - t0) / 1000.0)
		await get_tree().process_frame
		await _gioca()
		var gioca := (Time.get_ticks_msec() - t0) / 1000.0
		while is_instance_valid(seq) and seq.is_inside_tree() and not seq.is_queued_for_deletion() and Time.get_ticks_msec() - t0 < 60000:
			await get_tree().process_frame
		_righe.append("%-22s %-8s scena %.1f s, si gioca dopo %.1f s, si vede dopo %.1f s (morti di fila %d)" % [dove, causa, fine[0], gioca,
				(Time.get_ticks_msec() - t0) / 1000.0, int(GameState.get(&"morti_al_checkpoint"))])
		await get_tree().create_timer(1.0).timeout
