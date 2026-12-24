extends SceneTree
# Banco di prova: quanto costa un tick del getto vero (WaterStream) con N vasche, e quanto sbaglia la mira.

func _initialize() -> void:
	_corri.call_deferred()

func _corri() -> void:
	var radice := Node3D.new()
	root.add_child(radice)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(200, 1, 200)
	cs.shape = f
	suolo.add_child(cs)
	radice.add_child(suolo)
	suolo.position = Vector3(0, -30.0, 0)
	for n in [1, 3, 12, 34]:
		var vasche: Array = []
		for i in n:
			var t := WaterTank.new()
			t.build_walls = false
			t.inner_size = Vector3(1, 0.75, 1)
			t.fill = 0.9
			radice.add_child(t)
			t.position = Vector3((i % 6) * 1.1 + 40.0, -0.75, (i / 6) * 1.1 + 40.0)
			vasche.append(t)
		var s := WaterStream.new()
		s.max_age = 1.05
		radice.add_child(s)
		await physics_frame
		var tot := 0
		var massimo := 0
		var conta := 0
		for k in 200:
			await physics_frame
			var a := Time.get_ticks_usec()
			s.physics_step(1.0 / 60.0, true, Vector3(0, 1.6, 0), Vector3(0, 0.0, -27.0))
			var d := Time.get_ticks_usec() - a
			if k >= 80:
				tot += d
				massimo = maxi(massimo, d)
				conta += 1
		print("vasche %d: pezzetti %d, un tick %.3f ms (massimo %.3f)" % [n, s._pos.size(), tot / float(conta) / 1000.0, massimo / 1000.0])
		s.free()
		for t in vasche:
			t.free()
		await physics_frame
	# la mira
	var peggio := 0.0
	for z in [3.0, 5.0, 8.0, 10.0, 12.0, 13.5, 15.0, 18.0, 20.0]:
		for b in [-20.0, 0.0, 20.0]:
			var occhio := Vector3(0, 1.6, 0)
			var base := Basis(Vector3.RIGHT, deg_to_rad(b))
			var bersaglio: Vector3 = occhio - base.z * z
			var punta: Vector3 = occhio + base * Vector3(0.24, -0.3, -1.15)
			var d := mira_balistica(punta, bersaglio, 27.0, 9.8)
			var e := errore(punta, d * 27.0, bersaglio, 9.8)
			var d0 := (occhio + base * Vector3(0, 0, -6.0) - punta).normalized()
			var e0 := errore(punta, d0 * 27.0, bersaglio, 9.8)
			peggio = maxf(peggio, e)
			if b == 0.0:
				print("a %.1f m: oggi %.2f m, con la mira balistica %.3f m" % [z, e0, e])
	print("errore massimo della mira balistica: %.4f m" % peggio)
	quit()

## La direzione (arco basso) per passare da [param a] a [param b].
static func mira_balistica(da: Vector3, a: Vector3, v: float, g: float) -> Vector3:
	var d := a - da
	var x := Vector2(d.x, d.z).length()
	if x < 0.05:
		return d.normalized()
	var disc := v * v * v * v - g * (g * x * x + 2.0 * d.y * v * v)
	if disc < 0.0:
		return (d + Vector3.UP * x).normalized()
	var tang := (v * v - sqrt(disc)) / (g * x)
	var piano := Vector3(d.x, 0.0, d.z) / x
	return (piano + Vector3.UP * tang).normalized()

static func errore(p: Vector3, v: Vector3, b: Vector3, g: float) -> float:
	var meglio := INF
	var q := p
	var w := v
	var dt := 1.0 / 2000.0
	for i in 2600:
		var q2 := q + w * dt
		w += Vector3.DOWN * g * dt
		meglio = minf(meglio, Geometry3D.get_closest_point_to_segment(b, q, q2).distance_to(b))
		q = q2
	return meglio
