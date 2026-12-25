extends Node
## L'anteprima del primo quarto d'ora: il livello vero, il giocatore vero che cammina, il Master registrato in tempo reale.
## Corridoio, stanzino, sala (serranda, eco, tuono, sei secondi di niente), pozzo coi gemiti, la prima firma, il silenzio, la mano,
## la sala al buio col mare che trattiene il fiato.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/audio/anteprima_quarto.gd [--audio-vecchio]
## Scrive user://banco/anteprima.wav (o anteprima_vecchia.wav) e i segni in .json. Circa 115 s.
const LEVEL := "res://scenes/sala_principale.tscn"
const LeiFinta := preload("res://tests/audio/banco_lei.gd").LeiFinta

var p: Player
var _t0 := 0
var _segni := []


func _ready() -> void:
	_run.call_deferred()


func _aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _segna(nome: String) -> void:
	_segni.append([nome, (Time.get_ticks_usec() - _t0) / 1.0e6])


func _vai(nome: String, dove: Vector3, yaw: float, cammina: float, fermo: float) -> void:
	p.teleport(dove, yaw, 0.0)
	_segna(nome)
	Input.action_press(&"move_forward")
	await _aspetta(cammina)
	Input.action_release(&"move_forward")
	await _aspetta(fermo)


func _run() -> void:
	var vecchio := Audio.missaggio == null
	AudioLoop.forza_riproduzione(true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Audio.salva_su_disco = false
	Audio.ripristina_volumi()
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	for i in 3000:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.scene_file_path == LEVEL and GameState.player:
			break
	await _aspetta(1.0)
	p = GameState.player
	for i in 4000:
		if p.input_enabled:
			break
		await get_tree().process_frame
	p.input_enabled = true
	Nave.attiva = true
	Nave.onde_grandi = false
	Nave.imposta_forza(0.55, 0.0)
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	p.teleport(Vector3(4.3, 0.05, 39.6), PI * 0.5, 0.0)
	await _aspetta(3.0)
	rec.set_recording_active(true)
	_t0 = Time.get_ticks_usec()
	await _vai("corridoio", Vector3(4.3, 0.05, 39.6), PI * 0.5, 1.6, 7.0)
	await _vai("stanzino", Vector3(2.5, 0.05, 32.5), 0.0, 0.4, 5.0)
	p.teleport(Vector3(0.0, 0.05, 16.0), 0.0, 0.0)
	_segna("sala")
	if vecchio:
		Audio.suona(&"saracinesca_fine", Vector3(0, 1, 19))
		await _aspetta(3.2)
		Audio.suona(&"tuono_vicino")
	else:
		Audio.copione(&"sala", {"serranda": Vector3(0, 1, 19), "muro_in_fondo": Vector3(0, 3, -24)})
		await _aspetta(3.2)
	await _aspetta(9.8)
	await _vai("pozzo", Vector3(0.0, -9.05, 5.0), PI, 2.6, 14.0)
	var lei: Node3D = LeiFinta.new()
	get_tree().current_scene.add_child(lei)
	lei.global_position = p.global_position + Vector3(0, 0.4, 5.0)
	lei.punti_uscita.append(lei)
	lei.punto_luce = lei.global_position
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	lei.add_to_group(&"lei_nell_acqua")
	_segna("lei c'è")
	await _aspetta(9.0)
	_segna("firma")
	lei.metti(1, &"arriva")
	await _aspetta(2.0)
	lei.metti(2, &"spegne")
	await _aspetta(1.0)
	lei.metti(3, &"silenzio")
	_segna("silenzio")
	await _aspetta(0.5)
	lei.metti(4, &"fuori")
	_segna("la mano")
	Audio.suona(&"lei_insegue_grata", lei.global_position)
	await _aspetta(1.2)
	lei.metti(7, &"va_via")
	await _aspetta(3.0)
	lei.queue_free()
	p.teleport(Vector3(0.0, 0.05, 8.0), 0.0, 0.0)
	_segna("sala al buio")
	await _aspetta(8.0)
	Nave.trattieni(4.6)
	_segna("il mare trattiene il fiato")
	await _aspetta(9.0)
	var durata := (Time.get_ticks_usec() - _t0) / 1.0e6
	rec.set_recording_active(false)
	DirAccess.make_dir_recursive_absolute("user://banco")
	var n := "user://banco/anteprima" + ("_vecchia" if vecchio else "")
	rec.get_recording().save_to_wav(n + ".wav")
	var f := FileAccess.open(n + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"segni": _segni, "durata": durata, "generale_db": AudioServer.get_bus_volume_db(0)}))
	f.close()
	print("ANTEPRIMA ", durata, " stanze ", Audio.stanze.nome if Audio.stanze else &"")
	get_tree().quit()
