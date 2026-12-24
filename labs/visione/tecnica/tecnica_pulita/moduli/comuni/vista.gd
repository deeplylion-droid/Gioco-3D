class_name Vista
## «Lo sta vedendo?»: una sola risposta per regista, bambini, lei e oggetti che si spostano. Contenuto: reparto regista.

## Vero se [param punti] (nel mondo) sono nel cono della camera (+ [param margine] gradi) e non tutti coperti.
static func vede(cam: Camera3D, punti: PackedVector3Array, lontano := 40.0, margine := 8.0, maschera := 1) -> bool:
	if cam == null or not cam.is_inside_tree():
		return false
	var spazio := cam.get_world_3d().direct_space_state
	var o := cam.global_position
	var mezzo := cos(deg_to_rad(cam.fov * 0.5 * 1.78 + margine))
	for p in punti:
		var d := p - o
		if d.length() > lontano or d.normalized().dot(-cam.global_basis.z) < mezzo:
			continue
		var q := PhysicsRayQueryParameters3D.create(o, p, maschera)
		if spazio.intersect_ray(q).is_empty():
			return true
	return false
