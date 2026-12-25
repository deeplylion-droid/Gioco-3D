extends Node
## Il pavimento del livello vero lungo una strada, per le orme. Uso: ... sonda_strade.gd <partenza> nome:x,y,z:x,y,z ...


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
	# strade: nome:x,y,z:x,y,z — dal basso all'alto ogni 40 cm: quota del pavimento, che cos'è, e se a 9 cm di lato c'è ancora
	for q in a.slice(2):
		var k := q.split(":")
		var da := _v(k[1])
		var fin := _v(k[2])
		var n := maxi(1, int(da.distance_to(fin) / 0.4))
		var fianco := (fin - da).normalized().cross(Vector3.UP) * 0.13
		var riga := PackedStringArray()
		for i in n + 1:
			var c := da.lerp(fin, float(i) / n)
			var ys := PackedStringArray()
			var chi := ""
			for f: float in [-1.0, 0.0, 1.0]:
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + fianco * f + Vector3.UP * 1.2, c + fianco * f + Vector3.DOWN * 1.5, 0xFFFFFFFF))
				ys.append("-" if h.is_empty() else "%.3f" % h.position.y)
				if f == 0.0 and not h.is_empty():
					chi = String((h.collider as Node).get_path()).right(34)
			riga.append("   %s  %s  %s" % [c.snappedf(0.01), "/".join(ys), chi])
		print("STRADA ", k[0], "\n", "\n".join(riga))
	get_tree().quit()


static func _v(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])
