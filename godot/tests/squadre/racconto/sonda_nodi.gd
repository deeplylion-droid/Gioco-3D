extends Node
## Dove sono i nodi del livello vero che hanno una parola nel nome. Uso: ... sonda_nodi.gd <partenza> parola [parola...]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	MenuProva.parti(get_tree(), a[1])
	for i in 4000:
		await get_tree().process_frame
		var p := GameState.player
		if p and is_instance_valid(p) and p.is_inside_tree() and p.input_enabled and i > 60:
			break
	for i in 120:
		await get_tree().physics_frame
	for w in a.slice(2):
		var n := 0
		for x: Node3D in get_tree().current_scene.find_children("*%s*" % w, "Node3D", true, false):
			var v := x as VisualInstance3D
			var ab := (v.global_transform * v.get_aabb()) if v else AABB(x.global_position, Vector3.ZERO)
			print("NODO %s  pos %s  scatola %s + %s" % [String(x.get_path()).trim_prefix("/root/SalaPrincipale/"), x.global_position.snappedf(0.01), ab.position.snappedf(0.01), ab.size.snappedf(0.01)])
			n += 1
			if n > 14:
				break
	get_tree().quit()
