extends Node
## Il giocatore vero cammina dalla gola d'ingresso alla pedana tenendosi a varie distanze dalle pareti: dove si ferma e contro cosa.
var p: Player
var _ok := 0
var _ko := 0


func _ready() -> void:
	(func() -> void:
		Game.pause_on_focus_loss = false
		GameState.save_to_disk = false
		var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
		add_child(z)
		if z.giro == null or z.sole == null:
			await z.pronta
		p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		add_child(p)
		for q in [2.65, 2.75, 2.9, 3.2, 3.5, 3.8, 3.95]:
			p.teleport(Vector3(4.6, 0.12, q))
			for i in 20:
				await get_tree().physics_frame
			var fermo := 0
			Input.action_press(&"move_forward")
			for i in 260:
				p.look_at_point(p.get_eye_position() + Vector3(5, 0, 0))
				var a := p.global_position.x
				await get_tree().physics_frame
				fermo = fermo + 1 if absf(p.global_position.x - a) < 0.001 else 0
				if fermo > 40 or p.global_position.x > 8.0:
					break
			var v := ""
			var k := p.move_and_collide(Vector3(0.06, 0, 0), true, 0.001, false, 4)
			if k:
				for i in k.get_collision_count():
					v += " %s@%s n%s" % [z.get_path_to(k.get_collider(i)), k.get_position(i).snapped(Vector3.ONE * 0.01), k.get_normal(i).snapped(Vector3.ONE * 0.01)]
			Input.action_release(&"move_forward")
			if p.global_position.x > 7.9:
				_ok += 1
			else:
				_ko += 1
			print("  ok  " if p.global_position.x > 7.9 else "  KO  ", "z ", q, ": fino a ", p.global_position.snapped(Vector3.ONE * 0.01), v)
		print("TEST rapide ingresso: %d ok, %d KO" % [_ok, _ko])
		get_tree().quit(1 if _ko else 0)).call_deferred()
