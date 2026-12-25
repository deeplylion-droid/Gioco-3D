extends Node3D
## Scatti dei disegni falsi in un angolo di corridoio: J1 prima e dopo l'acqua, J3 mentre si scolla, J4 col bambino col cubo.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_falsi.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var fuori := OS.get_cmdline_user_args()[1]
	RenderingServer.render_loop_enabled = false
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.62)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	amb.environment = e
	add_child(amb)
	for s: Array in [[Vector3(24, 0.2, 5), Vector3(8, -0.1, 2.5), "cemento_bagnato"], [Vector3(24, 2.7, 0.2), Vector3(8, 1.35, -0.1), "legno"]]:
		var m := MeshInstance3D.new()
		m.mesh = Superfici.scatola(s[0])
		m.position = s[1]
		m.material_override = Superfici.materiale(s[2], "racconto")
		add_child(m)
	var d := DisegniFalsi.new()
	add_child(d)
	var c := func(n: int) -> float: return (n - 1) * 5.0
	for n in [1, 2, 3, 4]:
		var x: float = c.call(n)
		d.incrocio(n, Transform3D(Basis(), Vector3(x - 0.55, 1.12, 0)), Transform3D(Basis(), Vector3(x + (0.55 if n != 3 else 0.0), 1.25, 0)))
		var l := SpotLight3D.new()
		l.position = Vector3(x + 0.3, 2.5, 1.2)
		l.rotation_degrees = Vector3(-52, 8, 0)
		l.light_color = Color(1.0, 0.80, 0.56)
		l.light_energy = 4.0
		l.spot_range = 5
		l.spot_angle = 42
		l.shadow_enabled = true
		add_child(l)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	await _scatta(cam, fuori + "/f_1.jpg", c.call(1), 1.5)
	for f: FoglioBagnabile in [d.incroci[1].falso, d.incroci[1].vero, d.incroci[3].falso]:
		for k in 20:
			f._hb.receive_water(0.1, f.global_position, Vector3.FORWARD)
	await get_tree().create_timer(0.95).timeout
	await _scatta(cam, fuori + "/f_3a.jpg", c.call(3), 1.0)
	await get_tree().create_timer(0.28).timeout
	await _scatta(cam, fuori + "/f_3b.jpg", c.call(3), 1.0)
	await get_tree().create_timer(3.4).timeout
	await _scatta(cam, fuori + "/f_1b.jpg", c.call(1), 1.5)
	d.incroci[4].falso.aggiungi_lei(2)
	await _scatta(cam, fuori + "/f_4.jpg", c.call(4), 1.5)
	var q := QuadroAppello.nuovo()
	q.position = Vector3(c.call(1), 1.5, 0.0)
	add_child(q)
	for f: Node3D in [d.incroci[1].falso, d.incroci[1].vero]:
		f.visible = false
	await _scatta(cam, fuori + "/q_0.jpg", c.call(1), 1.9)
	q.accendi(6.0)
	await get_tree().create_timer(2.0).timeout
	await _scatta(cam, fuori + "/q_1.jpg", c.call(1), 1.9)
	print("scatti fatti")
	get_tree().quit()


func _scatta(cam: Camera3D, dove: String, x: float, dist: float) -> void:
	cam.look_at_from_position(Vector3(x, 1.55, dist), Vector3(x, 1.18, 0))
	RenderingServer.render_loop_enabled = true
	var t := Engine.time_scale
	Engine.time_scale = 0.01
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Engine.time_scale = t
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(dove, 0.9)
