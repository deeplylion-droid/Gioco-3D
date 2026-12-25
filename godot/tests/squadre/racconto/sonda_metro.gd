extends Node
## Dove sta un quadro di 0,62 x 1,50 m (centro a 1,15 m da terra) sui muri della torre vicino all'ingresso: pezzi piani, liberi, col pavimento sotto.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var t := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as Node3D
	add_child(t)
	for i in 10:
		await get_tree().physics_frame
	var sp := t.get_world_3d().direct_space_state
	for ix in 40:
		for iz in 45:
			var c := Vector3(20.5 + ix * 0.25, 1.15, -25.5 + iz * 0.25)
			var giu := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.DOWN * 1.4, Layers.WORLD))
			if giu.is_empty() or absf(giu.position.y) > 0.06:
				continue
			for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var lato := n.cross(Vector3.UP)
				var d := []
				for i in 5:
					for j in 7:
						var o := c + lato * (i / 4.0 - 0.5) * 0.66 + Vector3.UP * (j / 6.0 - 0.5) * 1.54
						var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - n * 0.9, 0xFFFFFFFF))
						d.append(99.0 if h.is_empty() else o.distance_to(h.position))
				if d.max() < 0.9 and d.max() - d.min() < 0.004 and d.min() > 0.45:
					var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c, c - n, 0xFFFFFFFF))
					print("POSTO muro %s normale %s  %s" % [(h.position as Vector3).snappedf(0.001), n, String((h.collider as Node).get_path()).right(40)])
	get_tree().quit()
