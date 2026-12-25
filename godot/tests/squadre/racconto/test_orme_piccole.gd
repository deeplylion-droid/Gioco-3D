extends Node
## Le orme piccole di scala e torre poggiano sul pavimento del livello vero: sotto ognuna, dalla punta al tallone, c'è terra a filo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_orme_piccole.gd

const Attesa := preload("res://tests/squadre/racconto/attesa.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"risalita_subito", true)     # (anche la Risalita, senza andarci)
	MenuProva.parti(get_tree(), "torre")
	if await Attesa.livello(self, ["SalaTorre/32_racconto_orme", "Risalita/Fiume/32_racconto_orme"]) == null:
		print("test_orme_piccole: 1 NO")
		get_tree().quit(1)
		return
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
