extends Node
## Elenco delle luci accese degli interni (posizione in coordinate di Blender, energia, ombra). Senza schermo.
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 20:
		await get_tree().process_frame
	var r := get_tree().current_scene as Node3D
	for l in r.find_children("*", "Light3D", true, false):
		var q := l as Light3D
		if q.is_visible_in_tree() and q.light_energy > 0.0:
			var o := r.to_local(q.global_position)
			print("LUCE %-34s (%.1f; %.1f; %.1f) %s en %.1f ombra %s" % [String(r.get_path_to(q)).right(34), o.x, -o.z, o.y, q.light_color.to_html(false), q.light_energy, q.shadow_enabled])
	Game.esci(0)
