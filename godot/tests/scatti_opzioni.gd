extends Node
## Scatti veri delle opzioni sul gioco vivo (infermeria): le schede, «Avanzate», un tasto che si sceglie, il testo al 150%, i
## comandi, e le didascalie in gioco. Uso: come scatti_lune.gd: <cartella>

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int, disegna := true) -> void:
	RenderingServer.render_loop_enabled = disegna
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _scatta(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	print("SCATTO ", nome)


func _run() -> void:
	cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.has_environment("PRESET") else "alto")
	Preferenze.imposta(&"aiuti", 0)
	get_tree().change_scene_to_file("res://tests/scene/infermeria_gioco_prova.tscn")
	for i in 900:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	var g := GameState.player
	await _frames(60, false)
	await _frames(8)
	Preferenze.imposta(&"didascalie", 2)
	Audio.suono_partito.emit(&"nave_gemito", null)
	Audio.suono_partito.emit(&"lei_tunnel_canto", g.global_position + g.global_basis.z * 4.0 - g.global_basis.x * 3.0)
	await _frames(2)
	await _scatta("didascalie")
	Game.set_paused(true)
	await _frames(4)
	Game.open_options()
	await _frames(4)
	var m := Game.find_children("*", "MenuOpzioni", true, false)[0] as MenuOpzioni
	var c: Dictionary = m.get(&"_controlli")
	(c["fov"] as Control).grab_focus()
	await _scatta("immagine")
	(m.find_child("Avanzate", true, false) as Button).button_pressed = true
	await _frames(2)
	(c["ombre"] as Control).grab_focus()
	await _frames(2)
	await _scatta("avanzate")
	m.mostra_scheda(1)
	await _frames(2)
	(m.find_child("Tasto_jump_tastiera", true, false) as Button).grab_focus()
	await _frames(2)
	(m.find_child("Tasto_jump_tastiera", true, false) as Button).pressed.emit()
	await _frames(2)
	await _scatta("tasti")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_E
	k.pressed = true
	Input.parse_input_event(k)
	await _frames(3)
	await _scatta("tasti_scambiati")
	Rimappa.ripristina()
	m.mostra_scheda(2)
	await _frames(2)
	(c["movimento_nave"] as Control).grab_focus()
	await _scatta("comodita")
	m.mostra_scheda(3)
	await _frames(2)
	await _scatta("gioco")
	Preferenze.imposta(&"testo", 2)
	m.mostra_scheda(2)
	await _frames(2)
	(c["testo"] as Control).grab_focus()
	await _scatta("testo_150")
	m.chiudi_menu()
	await _frames(3)
	await _scatta("pausa_150")
	Game.open_controls()
	await _frames(4)
	await _scatta("comandi_150")
	print("SCATTI FINITI")
	get_tree().quit()
