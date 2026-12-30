extends Node
## L'interfaccia a parole sul gioco vero: la riga dei comandi all'inizio e l'invito sotto il mirino, con la tastiera e col joypad.
## Uso (serve un vero renderer): ... --script res://tests/run.gd -- res://tests/scatti_hud.gd <cartella>

const LEVEL := "res://scenes/interni/interni.tscn"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dove := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(dove)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	get_tree().change_scene_to_file(LEVEL)
	await _fotogrammi(10)
	get_tree().paused = false
	var p := GameState.player
	var hud := p.get_node(^"HUD") as Hud
	p.teleport(Vector3(21.2, 0.0, -1.35), 0.0, 0.0)
	p.look_at_point(Vector3(9.0, 1.25, -1.05))
	Tasti.nota(InputEventKey.new())
	hud.mostra_comandi()
	await _scatto(dove, "comandi_tastiera")
	Tasti.nota(_joy())
	await _scatto(dove, "comandi_joypad")
	Tasti.nota(InputEventKey.new())
	# lo zaino sulla rastrelliera dello stanzino: l'invito vero, trovato dal raggio del giocatore
	p.teleport(Vector3(13.6, 0.0, -8.4), 0.0, 0.0)
	p.look_at_point(Vector3(15.2, 1.0, -8.3))
	await _fotogrammi(20)
	print("invito: ", hud.invito())
	await _scatto(dove, "invito_zaino")
	get_tree().quit()


func _joy() -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	return e


func _scatto(dove: String, nome: String) -> void:
	await _fotogrammi(20)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dove.path_join(nome + ".jpg"), 0.92)
	print("salvato ", nome)


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame
