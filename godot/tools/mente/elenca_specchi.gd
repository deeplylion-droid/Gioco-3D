extends Node
## Elenca nel mondo tutto quello che può essere uno specchio di lei: uscite di AcquaDiLei, vasche (WaterTank), oblò,
## checkpoint. Serve a scrivere e controllare assets/lei/specchi.json.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tools/mente/elenca_specchi.gd [scena]


func _ready() -> void:
	_run.call_deferred()


func _p(v: Vector3) -> String:
	return "%.2f %.2f %.2f" % [v.x, v.y, v.z]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(a[1] if a.size() > 1 else "res://scenes/sala_principale.tscn")
	for i in 900:
		await get_tree().physics_frame
	var s := get_tree().current_scene
	for n in s.find_children("*", "", true, false):
		if n is AcquaDiLei:
			for q in n.punti_uscita:
				print("USCITA %s %s | %s" % [n.get_path(), q.name, _p(q.global_position)])
		elif n is WaterTank:
			print("VASCA %s | %s | misure %s pelo %.2f" % [s.get_path_to(n), _p(n.global_position), _p(n.inner_size), n.get_surface_global_y()])
		elif n is ObloLei or n is LeiOblo:
			print("OBLO %s | %s" % [s.get_path_to(n), _p(n.global_position)])
		elif n is Checkpoint:
			print("CHECK %s ordine %d | %s" % [n.name, n.order, _p(n.global_position)])
	get_tree().quit()
