extends Node
## Le orme piccole di scala e torre poggiano sul pavimento del livello vero: sotto ognuna, dalla punta al tallone, c'è terra a filo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_orme_piccole.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"risalita_subito", true)     # (anche la Risalita, senza andarci)
	MenuProva.parti(get_tree(), "torre")
	for i in 4000:
		await get_tree().process_frame
		var p := GameState.player
		if p and is_instance_valid(p) and p.is_inside_tree() and p.input_enabled and i > 60:
			break
	for i in 900:
		if get_tree().root.find_children("32_racconto_orme", "", true, false).size() == 2 and i > 240:
			break
		await get_tree().physics_frame
	var male := 0
	var zone := get_tree().root.find_children("32_racconto_orme", "", true, false)
	print("zone con le orme: ", zone.size())
	if zone.size() != 2:
		male += 1
	var sp := get_viewport().world_3d.direct_space_state
	for z in zone:
		var orme := z.find_children("Orma*", "Decal", true, false)
		var storte := 0
		for d: Decal in orme:
			for q: Vector3 in [Vector3(0, 0, -0.08), Vector3.ZERO, Vector3(0, 0, 0.08)]:
				var c := d.global_transform * q
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 1.0, c + Vector3.DOWN * 0.5, Layers.WORLD))
				if h.is_empty() or absf(h.position.y - c.y) > 0.012:
					storte += 1
					print("    fuori: ", c.snappedf(0.01), " ", "niente" if h.is_empty() else "%.3f %s" % [h.position.y, String((h.collider as Node).get_path()).right(40)])
		print("  %s: %d orme, %d punti fuori" % [z.get_path(), orme.size(), storte])
		male += storte
	print("test_orme_piccole: ", "OK" if male == 0 else "%d NO" % male)
	get_tree().quit(1 if male else 0)
