extends Node
## Collaudo della candidata 0.6.1: il titolo con la versione. TT:.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 --script res://tests/run.gd -- res://tests/collaudo/titolo_scatto.gd <cartella>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var cart: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	get_tree().change_scene_to_file("res://scenes/ui/menu_principale.tscn")
	for i in 240:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join("titolo.jpg"), 0.92)
	print("TT: versione del progetto %s" % ProjectSettings.get_setting("application/config/version", ""))
	for n in get_tree().root.find_children("*", "Label", true, false):
		if "demo" in String((n as Label).text) or "0.6" in String((n as Label).text):
			print("TT: etichetta %s: «%s», visibile %s" % [n.name, (n as Label).text, (n as Label).is_visible_in_tree()])
	print("TT: finito")
	get_tree().quit()
