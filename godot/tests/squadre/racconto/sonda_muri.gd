extends Node
## Quanto è libero un muro del livello vero: una griglia di raggi davanti al quadro (centro, normale, misura). Stampa la distanza dal muro
## (min, max) e che cosa c'è davanti. Uso: ... sonda_muri.gd <partenza> nome:x,y,z:nx,ny,nz:largo,alto ...


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	if not MenuProva.parti(get_tree(), a[1]):
		printerr("partenza sconosciuta")
	for i in 4000:
		await get_tree().process_frame
		var p := GameState.player
		if p and is_instance_valid(p) and p.is_inside_tree() and p.input_enabled and i > 60:
			break
	for i in 240:
		await get_tree().physics_frame
	var sp := get_viewport().world_3d.direct_space_state
	for q in a.slice(2):
		var k := q.split(":")
		var c := _v(k[1])
		var n := _v(k[2])
		var m := k[3].split_floats(",")
		var lato := n.cross(Vector3.UP)
		var vicino := INF
		var lontano := -INF
		var chi := {}
		for i in 9:
			for j in 5:
				var o := c + lato * m[0] * (i / 8.0 - 0.5) + Vector3.UP * m[1] * (j / 4.0 - 0.5)
				var r := PhysicsRayQueryParameters3D.create(o + n * 0.9, o - n * 0.35, 0xFFFFFFFF)
				var h := sp.intersect_ray(r)
				var d: float = INF if h.is_empty() else (h.position - o).dot(n)
				vicino = minf(vicino, d)
				lontano = maxf(lontano, d)
				if not h.is_empty():
					var nome := String((h.collider as Node).get_path()).right(46)
					chi[nome] = int(chi.get(nome, 0)) + 1
		var g := PhysicsRayQueryParameters3D.create(c + n * 0.6, c + n * 0.6 + Vector3.DOWN * 4.0, Layers.WORLD)
		var t := sp.intersect_ray(g)
		print("MURO %s da %.3f a %.3f  pavimento %s  %s" % [k[0], vicino, lontano, "-" if t.is_empty() else "%.2f" % (c.y - t.position.y), chi])
	get_tree().quit()


static func _v(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])
