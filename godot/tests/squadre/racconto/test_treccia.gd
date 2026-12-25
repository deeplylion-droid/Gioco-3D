extends Node
## La treccia rossa nella torre vera: pende libera, non tocca niente, sale di 30 cm una volta sola quando la si guarda, e quando non la si guarda più
## non c'è. Chi le sta sotto non la muove. Gli scatti: scatto_treccia.gd.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/racconto/test_treccia.gd
var _male := 0


func _ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  NO    ", cosa)
	if not c:
		_male += 1


func _ready() -> void:
	_run.call_deferred()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	var liv := Node3D.new()
	add_child(liv)
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.010, 0.014, 0.022)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.62)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = e
	liv.add_child(amb)
	var torre := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as Node3D
	liv.add_child(torre)
	await _passi(10)
	var t := torre.get_node_or_null(^"33_racconto_treccia") as TrecciaRossa
	_ok(t != null, "è montata nella torre")
	if t == null:
		get_tree().quit(1)
		return
	var tempesta := torre.find_children("*", "TempestaTorre", true, false)
	_ok(tempesta.size() == 1, "c'è la lanterna di vetro")
	var sp := t.get_world_3d().direct_space_state
	var palla := SphereShape3D.new()
	palla.radius = 0.12
	var pq := PhysicsShapeQueryParameters3D.new()
	pq.shape = palla
	var urti := PackedStringArray()
	var y := TrecciaRossa.FONDO - 0.3
	while y < TempestaTorre.Y0 - 0.2:      # (più su c'è la collisione del soffitto di prima, che non si disegna più)
		pq.transform.origin = torre.to_global(Vector3(t.position.x, y, t.position.z))
		for h in sp.intersect_shape(pq, 4):
			urti.append("%.1f %s" % [y, (h.collider as Node).get_path().get_concatenated_names().right(40)])
		y += 0.1
	print("dal vetro a %.2f m fino a %.2f m; urti: %s" % [t.position.y, TrecciaRossa.FONDO, urti.slice(0, 6)])
	_ok(urti.is_empty(), "attorno non c'è niente")
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	liv.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED      # (fermo dove lo si mette: qui conta solo lo sguardo, e lo fa una camera a parte)
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 66
	liv.add_child(cam)
	cam.make_current()
	var fondo := torre.to_global(Vector3(t.position.x, TrecciaRossa.FONDO + 0.8, t.position.z))
	var viste := {"portone": Vector3(21.7, 0.0, -13.5), "pedana3": Vector3(35.7, -3.0, -18.5), "pedana6": Vector3(36.7, -6.0, -9.5), "fondo": Vector3(28.7, -20.0, -11.5)}
	for k: String in viste:
		p.global_position = torre.to_global(viste[k])
		cam.look_at_from_position(p.global_position + Vector3.UP * 1.6, fondo)
		p.force_update_transform()
		await _passi(2)
		print("  %s: %.1f m, si vede %s" % [k, p.global_position.distance_to(fondo), Vista.guarda(fondo, 9.0, 45.0)])
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, fondo, Layers.WORLD))
		if not h.is_empty():
			print("     coperta da %s a %s" % [(h.collider as Node).get_path().get_concatenated_names().right(40), torre.to_local(h.position).snappedf(0.1)])
	t.load_state({"via": false})
	# da dove si vede: una griglia di posti a un metro e sessanta da terra, piano per piano
	var visti := {}
	for yy: float in [0.0, -3.0, -6.0, -9.0, -12.0, -19.95]:
		for ix in 20:
			for iz in 22:
				var q := Vector3(20.7 + ix, yy, -25.5 + iz)
				var giu := sp.intersect_ray(PhysicsRayQueryParameters3D.create(torre.to_global(q + Vector3.UP * 1.6), torre.to_global(q + Vector3.DOWN * 0.4), Layers.WORLD))
				if giu.is_empty() or giu.position.y > torre.to_global(q).y + 0.5:
					continue
				var occhio: Vector3 = giu.position + Vector3.UP * 1.6
				var v: Array = visti.get(yy, [0, 0, ""])
				v[1] += 1
				if Vista.libero(occhio, fondo) and occhio.distance_to(fondo) > TrecciaRossa.LONTANO:
					v[0] += 1
					if v[0] % 6 == 1:
						v[2] += " %s" % torre.to_local(giu.position).snappedf(0.1)
				visti[yy] = v
	for yy: float in visti:
		print("  piano %.0f: la vedono %d posti su %d %s" % [yy, visti[yy][0], visti[yy][1], visti[yy][2]])
	# da vicino niente
	p.global_position = torre.to_global(Vector3(25.0, 0.05, -9.0))
	cam.look_at_from_position(p.global_position + Vector3.UP * 1.6, fondo)
	await _passi(90)
	_ok(t.stato == 0 or p.global_position.distance_to(fondo) > TrecciaRossa.LONTANO, "chi è vicino non la muove")
	t.load_state({"via": false})
	p.global_position = torre.to_global(viste.portone)
	cam.look_at_from_position(p.global_position + Vector3.UP * 1.6, p.global_position + Vector3(0, 1.6, 10))
	await _passi(60)
	_ok(t.stato == 0 and t.visible, "se non la si guarda pende e basta")
	var prima := t._corpo.position.y
	cam.look_at_from_position(p.global_position + Vector3.UP * 1.6, fondo)
	await _passi(150)
	_ok(t.stato == 2 and absf(t._corpo.position.y - prima - TrecciaRossa.SALE) < 0.001, "guardata, sale di 30 cm")
	await _passi(120)
	_ok(t.visible and absf(t._corpo.position.y - prima - TrecciaRossa.SALE) < 0.001, "una volta sola, e finché la si guarda resta")
	cam.look_at_from_position(p.global_position + Vector3.UP * 1.6, p.global_position + Vector3(0, 0.5, 10))
	await _passi(130)
	_ok(t.stato == 3 and not t.visible, "appena non la si guarda più, non c'è")
	_ok(bool(t.save_state().via), "e non torna")
	print("test_treccia: ", "OK" if _male == 0 else "%d NO" % _male)
	get_tree().quit(1 if _male else 0)
