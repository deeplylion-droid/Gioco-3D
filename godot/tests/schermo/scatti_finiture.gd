extends Node
## Gli scatti delle finiture dello schermo per il coordinatore (build 3 «Le finiture», voce 16), nel gioco vero e non
## schiariti: negli interni, davanti allo zaino-pompa e verso la parete chiara della bacheca.
## - prendere sullo zaino (il caso peggiore: giallo, turchese, arancione), con la tastiera e col joypad, e al buio;
## - un disegno per gruppo sulla parete chiara (il bersaglio è finto: il disegno è quello che il gioco mostra per quel
##   testo, lo sfondo è sempre quello degli interni);
## - i due cartelli d'aiuto, con la tastiera e col joypad.
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/schermo/scatti_finiture.gd <cartella> [pochi]
## ("pochi": solo zaino, parete e cartello dei comandi, per la prova a 1920×1080)

const LEVEL := "res://scenes/interni/interni.tscn"

var _cartella := "/tmp"
var _hud: Hud
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_cartella, nome])
	print("SCATTO: %s (disegno %s, tasto %s)" % [nome, _hud.disegno_mostrato, _hud.tasto_mostrato()])


func _joy(si: bool) -> void:
	var e: InputEvent
	if si:
		e = InputEventJoypadButton.new()
		(e as InputEventJoypadButton).button_index = JOY_BUTTON_X
	else:
		e = InputEventKey.new()
		(e as InputEventKey).keycode = KEY_E
	Tasti.nota(e)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var args := OS.get_cmdline_user_args()
	_cartella = args[1] if args.size() > 1 else "/tmp"
	var pochi := args.size() > 2 and args[2] == "pochi"
	var suff := "_%d" % DisplayServer.window_get_size().y
	get_tree().change_scene_to_file(LEVEL)
	await _frames(10)
	_p = GameState.player
	for i in 600:
		if _p.input_enabled:
			break
		await get_tree().process_frame
	_hud = _p.get_node(^"HUD")
	var zaino: Interactable = null
	for n in get_tree().current_scene.find_children("*", "Interactable", true, false):
		if String(n.get(&"prompt")) == "Prendi lo zaino-pompa":
			zaino = n
	if zaino == null:
		print("SCATTO: niente zaino")
		get_tree().quit(1)
		return
	var dove := zaino.global_position + Vector3(0, 0.35, 0)
	_p.teleport(Vector3(dove.x - 1.2, 0.0, dove.z), 0.0, 0.0)
	_p.look_at_point(dove)
	_joy(false)
	await _frames(60)
	await _scatta("zaino_tastiera" + suff)
	var mc: TextureRect = _hud.get(&"_macchia")
	print("SCATTO: macchia vis=%s rect=%s mod=%s tex=%s px=%s layer=%d" % [mc.is_visible_in_tree(), mc.get_global_rect(), mc.modulate,
			mc.texture, mc.texture.get_image().get_pixel(64, 64) if mc.texture and mc.texture.get_image() else "-", _hud.layer])
	if OS.has_environment("PROVA_MACCHIA"):
		var cr := ColorRect.new()
		cr.color = Color(0, 0, 0, 0.7)
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		mc.add_child(cr)
		await _frames(3)
		await _scatta("prova_colorrect" + suff)
		cr.color = Color(1, 0, 0, 1)
		await _frames(3)
		await _scatta("prova_rosso" + suff)
		cr.queue_free()
		print("SCATTO: viewport hdr2d=%s, figli HUD=%s" % [get_viewport().use_hdr_2d, _hud.get_child(0).get_children().map(func(c): return c.get_class())])
	# la parete chiara della bacheca (verso +z), coi disegni dei gruppi
	_p.look_at_point(_p.global_position + Vector3(0, 1.6, 3.0))
	await _frames(30)
	var finti: Array[Node] = []
	var gruppi := ["Raccogli", "Apri", "Chiudi", "Sali", "rotella", "Passa la keycard", "manca", "Appoggia la radiografia"]
	if pochi:
		gruppi = ["Raccogli"]
	for g: String in gruppi:
		var bersaglio: Interactable
		if g == "rotella":
			var cassa := CassaforteRotelle.new()
			bersaglio = Interactable.new()
			bersaglio.name = "Rotella1"
			bersaglio.prompt = "Gira la rotella (testa)"
			cassa.add_child(bersaglio)
			finti.append(cassa)
		elif g == "manca":
			bersaglio = LettoreTessera.new()
			finti.append(bersaglio)
		else:
			bersaglio = Interactable.new()
			bersaglio.prompt = g
			finti.append(bersaglio)
		_hud.call(&"_on_target_changed", bersaglio)
		await _frames(4)
		await _scatta("parete_%s%s" % [_hud.disegno_mostrato, suff])
	_hud.call(&"_on_target_changed", null)
	# i cartelli d'aiuto sulla parete
	_hud.mostra_cartello(Hud.CARTELLO_COMANDI, 60.0)
	await _frames(4)
	await _scatta("cartello_comandi_tastiera" + suff)
	if not pochi:
		_hud.mostra_cartello(Hud.CARTELLO_ZAINO, 60.0)
		await _frames(4)
		await _scatta("cartello_zaino_tastiera" + suff)
		_joy(true)
		await _frames(4)
		await _scatta("cartello_zaino_joypad" + suff)
		_hud.mostra_cartello(Hud.CARTELLO_COMANDI, 60.0)
		await _frames(4)
		await _scatta("cartello_comandi_joypad" + suff)
		_hud.mostra_cartello(Hud.CARTELLO_COMANDI, 0.01)
		# lo zaino col joypad e al buio
		_p.look_at_point(dove)
		await _frames(30)
		_hud.call(&"_on_target_changed", zaino)
		await _frames(4)
		await _scatta("zaino_joypad" + suff)
		_joy(false)
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
		await _frames(90)
		_hud.call(&"_on_target_changed", zaino)
		await _frames(4)
		await _scatta("zaino_buio" + suff)
	for f in finti:
		f.free()
	print("SCATTO: fatti")
	get_tree().quit()
