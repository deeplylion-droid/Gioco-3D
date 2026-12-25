extends Node3D
## Il «no» del J4: il bambino col cubo dietro la grata, il foglio dell'alba, dagli occhi di chi gioca. Sei istanti in fila.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_no.gd <cartella>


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
	e.ambient_light_energy = 0.12
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = e
	add_child(amb)
	for s: Array in [[Vector3(8, 0.2, 8), Vector3(0, -0.1, 0), "cemento_bagnato"], [Vector3(2.6, 2.7, 0.1), Vector3(1.6, 1.35, -2.05), "legno"], [Vector3(4, 2.7, 0.1), Vector3(-1, 1.35, -4.0), "legno"]]:
		var m := MeshInstance3D.new()
		m.mesh = Superfici.scatola(s[0])
		m.position = s[1]
		m.material_override = Superfici.materiale(s[2], "racconto")
		add_child(m)
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = s[0]
		b.add_child(cs)
		b.position = s[1]
		add_child(b)
	for i in 11:
		var c := CylinderMesh.new()
		c.top_radius = 0.009
		c.bottom_radius = 0.009
		c.height = 2.7
		var g := MeshInstance3D.new()
		g.mesh = c
		g.position = Vector3(-1.05 + i * 0.13, 1.35, -2.05)
		g.material_override = Superfici.materiale("zinco", "racconto", {"tinta": Color(0.2, 0.2, 0.2)})
		add_child(g)
	var f := FoglioBagnabile.new()
	f.disegno = &"j4_falso"
	f.position = Vector3(0.75, 1.2, -2.0)
	add_child(f)
	var cubo := (load("res://scenes/creature/bambino_cubo.tscn") as PackedScene).instantiate() as Bambino
	cubo.modalita = Bambino.Modalita.OSSERVA
	cubo.distanza_fuga = 0.0
	cubo.gira_il_corpo = false
	cubo.inclina_ogni = 0.0
	cubo.position = Vector3(-0.45, 0, -2.55)
	add_child(cubo)
	var no := DiceNo.new()
	no.foglio = f
	cubo.add_child(no)
	for l: Array in [[Vector3(-0.2, 1.9, -1.2), Color(0.35, 0.95, 0.90), 1.1], [Vector3(0.9, 2.2, -0.8), Color(1, 0.8, 0.56), 0.9]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 3.0
		add_child(o)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	pl.position = Vector3(0.0, 0.02, -0.4)
	add_child(pl)
	await get_tree().physics_frame
	pl.look_at_point(Vector3(0.05, 1.12, -2.1))
	var n := 0
	for t: float in [0.8, 1.7, 2.05, 2.35, 2.65, 2.95, 4.2]:
		while no._t < t:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		Engine.time_scale = 0.01
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/no_%d.jpg" % [fuori, n], 0.9)
		RenderingServer.render_loop_enabled = false
		Engine.time_scale = 1.0
		n += 1
	print("scatti fatti")
	get_tree().quit()
