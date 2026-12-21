extends Node
## Scatti dei due cartelli d'aiuto col messaggio «Raccolto: …» visibile, tastiera e joypad (correzione della 0.6.0).
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/schermo/scatti_cartelli.gd <cartella>

const LEVEL := "res://scenes/interni/interni.tscn"
var _cartella := "/tmp"
var _hud: Hud


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var args := OS.get_cmdline_user_args()
	_cartella = args[1] if args.size() > 1 else "/tmp"
	get_tree().change_scene_to_file(LEVEL)
	await _frames(10)
	var p: Player = GameState.player
	for i in 600:
		if p.input_enabled:
			break
		await get_tree().process_frame
	_hud = p.get_node(^"HUD")
	var zaino: Interactable = null
	for n in get_tree().current_scene.find_children("*", "Interactable", true, false):
		if String(n.get(&"prompt")) == "Prendi lo zaino-pompa":
			zaino = n
	var dove := zaino.global_position + Vector3(0, 0.35, 0)
	p.teleport(Vector3(dove.x - 1.2, 0.0, dove.z), 0.0, 0.0)
	p.look_at_point(dove)
	await _frames(60)
	for c in [["comandi", Hud.CARTELLO_COMANDI], ["zaino", Hud.CARTELLO_ZAINO]]:
		for joy in [false, true]:
			var e: InputEvent
			if joy:
				e = InputEventJoypadButton.new()
				(e as InputEventJoypadButton).button_index = JOY_BUTTON_X
			else:
				e = InputEventKey.new()
				(e as InputEventKey).keycode = KEY_E
			Tasti.nota(e)
			_hud.mostra_cartello(c[1], 60.0)
			_hud.call(&"_on_target_changed", zaino)
			_hud.show_message("Raccolto: Zaino-pompa")
			await _frames(6)
			await RenderingServer.frame_post_draw
			var nome := "cartello_%s_%s" % [c[0], "joypad" if joy else "tastiera"]
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_cartella, nome])
			print("SCATTO: %s messaggio %s cartello %s" % [nome, _hud.rettangolo_messaggio(), _hud.cartello().get_rect()])
	get_tree().quit(0)
