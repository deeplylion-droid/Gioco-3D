extends Node
## Quanto resta fermo il gioco con «Continua» e con la rinascita dopo la presa. Per ogni partenza: Continua e due morti; di ognuna i ms di
## nero (dalla fine della schermata, o della scena della presa, a quando si vede) e il fotogramma più lungo, a schermo nero e acceso (i tre
## secondi dopo). SENZA_CODA=1: com'era nella 0.8.0.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/misura_ripartenze.gd [id,id]

var _nero := 0.0
var _peggio_nero := 0.0
var _peggio_acceso := 0.0
var _ultimo := 0
var _acceso := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_environment("SENZA_CODA"):
		CodaSala.anche_ripartenze = false
	_run.call_deferred()


func _azzera() -> void:
	_nero = 0.0
	_peggio_nero = 0.0
	_peggio_acceso = 0.0
	_ultimo = Time.get_ticks_usec()


func _conta() -> void:
	var ora := Time.get_ticks_usec()
	var ms := (ora - _ultimo) / 1000.0
	_ultimo = ora
	if _acceso:
		_peggio_acceso = maxf(_peggio_acceso, ms)
	else:
		_nero += ms
		_peggio_nero = maxf(_peggio_nero, ms)


func _si_gioca() -> bool:
	var sc := get_tree().current_scene
	return sc != null and sc.scene_file_path == GameState.SCENA_SALA and is_instance_valid(GameState.player) and not GameState.is_restoring() \
			and not GameState.is_dying and not CodaSala.attiva


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	for id: String in (a[1] if a.size() > 1 else "sala_buio,torre,inseguimento,tunnel,deposito,fiume").split(","):
		GameState.reset_progress()
		if not MenuProva.parti(get_tree(), id):
			continue
		for giro in 3:
			if giro == 0:
				# (la schermata di caricamento non è un blocco: si conta da quando ha finito)
				while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != GameState.SCENA_CARICAMENTO:
					await get_tree().process_frame
				var c := get_tree().current_scene
				while is_instance_valid(c) and c.fase == c.Fase.CARICAMENTO:
					await get_tree().process_frame
			else:
				GameState.kill_player(&"misura")
				for i in 5:
					await get_tree().process_frame
				(GameState.get(&"_death_sequence") as Node).emit_signal(&"finished", true)
			_acceso = false
			_azzera()
			while not _si_gioca() or giro == 0 and not Dissolvenza.schermo_libero(get_tree()):
				await get_tree().process_frame
				_conta()
			_acceso = true
			var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 3000:
				await get_tree().process_frame
				_conta()
			print("RIPARTENZA %-13s %-9s nero %5.0f ms, il fotogramma più lungo %5.0f al buio, %4.0f a schermo acceso" % [id,
					["Continua", "morte 1", "morte 2"][giro], _nero, _peggio_nero, _peggio_acceso])
			# (che i caricamenti nel thread finiscano: chi muore subito li aspetta, e non è di questo che si tratta)
			t = Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 20000 and (Game.caricamenti_in_corso() or bool(get_tree().current_scene.call(&"lavori_in_corso"))):
				await get_tree().process_frame
			for i in 90:
				await get_tree().process_frame
	get_tree().quit()
