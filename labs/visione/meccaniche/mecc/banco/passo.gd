extends SceneTree
# Col WaterStream vero (e con una copia dal passo esatto): di quanto manca il punto guardato, da fermo e correndo di lato.

func _initialize() -> void:
	_corri.call_deferred()

func _corri() -> void:
	var radice := Node3D.new()
	root.add_child(radice)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(400, 1, 400)
	cs.shape = f
	suolo.add_child(cs)
	radice.add_child(suolo)
	suolo.position = Vector3(0, -60.0, 0)
	for nome in ["oggi", "esatto"]:
		for v in [20.0, 27.0, 34.0]:
			var riga := ""
			for z in [3.0, 8.0, 13.5, 18.0, 20.0]:
				var peggio := 0.0
				for b in [-20.0, 0.0, 20.0]:
					peggio = maxf(peggio, await _tiro(radice, nome == "esatto", v, z, b, Vector3.ZERO))
				riga += "  %.1f m: %.1f cm" % [z, peggio * 100.0]
			print("passo %s, %d m/s, da fermo:%s" % [nome, v, riga])
	for corsa in [3.4, 5.2]:
		var riga := ""
		for z in [3.0, 8.0, 13.5, 18.0]:
			riga += "  %.1f m: %.2f m" % [z, await _tiro(radice, false, 27.0, z, 0.0, Vector3(corsa * 0.8, 0, 0))]
		print("di lato a %.1f m/s, velocita ereditata 0,8:%s" % [corsa, riga])
	quit()

func _tiro(radice: Node3D, esatto: bool, v: float, z: float, b: float, eredita: Vector3) -> float:
	var s: MeshInstance3D = (load("res://scripts/nastro_esatto.gd") if esatto else load("res://scripts/water_stream.gd")).new()
	s.max_age = 1.5
	radice.add_child(s)
	await physics_frame
	var occhio := Vector3(0, 1.6, 0)
	var base := Basis(Vector3.RIGHT, deg_to_rad(b))
	var bersaglio: Vector3 = occhio - base.z * z
	var punta: Vector3 = occhio + base * Vector3(0.24, -0.3, -1.15)
	var d := mira_balistica(punta, bersaglio, v, 9.8)
	var meglio := INF
	for k in 90:
		await physics_frame
		s.physics_step(1.0 / 60.0, k == 0, punta, d * v + eredita)
		if s._pos.is_empty():
			break
		meglio = minf(meglio, Geometry3D.get_closest_point_to_segment(bersaglio, s._prev[0], s._pos[0]).distance_to(bersaglio))
	s.free()
	return meglio

static func mira_balistica(punta: Vector3, punto: Vector3, v: float, g: float) -> Vector3:
	var d := punto - punta
	var x := Vector2(d.x, d.z).length()
	var disc := v * v * v * v - g * (g * x * x + 2.0 * d.y * v * v)
	if x < 0.05 or disc < 0.0:
		return d.normalized()
	return (Vector3(d.x, 0.0, d.z) / x + Vector3.UP * (v * v - sqrt(disc)) / (g * x)).normalized()
