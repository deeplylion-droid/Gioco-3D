extends Node
## Collaudo 0.6.0: le rotelle della cassaforte (Risalita da sola, senza schermo). Davanti allo sportello a 0,8-1,4 m:
## cosa colpisce il raggio dell'Interactor, il bersaglio, il disegno (DisegniComandi.disegno). RD:.

func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	var z := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	z.set(&"a_richiesta", false)
	radice.add_child(z)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(pl)
	GameState.player = pl
	await _fisica(10)
	z.call(&"carica_subito")
	for i in 6000:
		await get_tree().physics_frame
		if z.get(&"infermeria") != null and AttesaZone.e_pronta(&"risalita"):
			break
	var inf := z.get(&"infermeria") as Node3D
	pl.teleport(inf.global_position + Vector3.UP * 0.05)
	await _fisica(600)
	var cas: CassaforteRotelle = null
	for n in radice.find_children("*", "CassaforteRotelle", true, false):
		cas = n
	print("RD: cassaforte %s" % cas.get_path())
	var it: Interactor = null
	for n in pl.find_children("*", "Interactor", true, false):
		it = n
	var sp := pl.get_world_3d().direct_space_state
	for k in 3:
		var r := cas.find_child("Rotella%d" % (k + 1), true, false) as Interactable
		print("RD: rotella %d: genitore %s, nonno %s, abilitata %s, disegno diretto «%s»" % [k + 1, r.get_parent().name, r.get_parent().get_parent().name, r.enabled, DisegniComandi.disegno(r, pl)])
		var c := r.global_position
		var fr := r.get_parent_node_3d().global_basis.z
		fr = Vector3(fr.x, 0.0, fr.z).normalized()
		for segno in [1.0, -1.0]:
			for dist in [0.8, 1.1, 1.4]:
				var base: Vector3 = c + fr * float(segno) * float(dist)
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.5, base + Vector3.DOWN * 3.0, Layers.WORLD))
				if h.is_empty():
					print("RD:   fronte %+.0f %.1f m: niente pavimento" % [segno, dist])
					continue
				pl.teleport((h.position as Vector3) + Vector3.UP * 0.05)
				await _fisica(3)
				for i in 10:
					pl.look_at_point(c)
					await get_tree().physics_frame
				var aim := pl.get_aim_transform()
				var q := PhysicsRayQueryParameters3D.create(aim.origin, aim.origin - aim.basis.z * it.reach, it.collision_mask, [pl.get_rid()])
				q.collide_with_areas = true
				var hit := sp.intersect_ray(q)
				print("RD:   fronte %+.0f %.1f m: colpito %s, bersaglio %s, disegno HUD «%s»" % [segno, dist,
						(hit.collider as Node).get_path() if not hit.is_empty() else "-", it.current.get_path() if it.current else "-",
						String((pl.get_node(^"HUD")).get(&"disegno_mostrato"))])
	print("RD: finito")
	get_tree().quit()
