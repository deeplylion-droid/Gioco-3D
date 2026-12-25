extends Node
## Banco veloce del risveglio da terra: un pavimento, una vasca finta, le luci di emergenza. Una posa sola, in 20 s.
## ... scatti_risveglio_banco.gd <cartella> [morti] [acqua: metri, 0 niente]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.save_to_disk = false
	Grafica.applica_preset("alto")
	var m := Node3D.new()
	add_child(m)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.004, 0.006, 0.01)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.25, 0.4, 0.6)
	we.environment.ambient_light_energy = 0.10
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	m.add_child(we)
	var vera := a.size() > 4
	if vera:       # una stanza vera: scena, x,y,z,yaw
		m.add_child((load(a[4]) as PackedScene).instantiate())
	for d in [] if vera else [[Vector3(0, -0.5, 0), Vector3(20, 1, 20)], [Vector3(2.2, 1.5, 0), Vector3(0.2, 3, 20)], [Vector3(-2.2, 1.5, 0), Vector3(0.2, 3, 20)]]:
		var b := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = d[1]
		f.shape = s
		b.add_child(f)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = d[1]
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.30, 0.33, 0.33)
		mat.roughness = 0.45
		mat.uv1_triplanar = true
		var n := NoiseTexture2D.new()
		n.noise = FastNoiseLite.new()
		n.seamless = true
		mat.roughness_texture = n
		mi.material_override = mat
		b.add_child(mi)
		b.position = d[0]
		m.add_child(b)
	for l in [] if vera else [[Vector3(1.2, 2.4, -3.5), Color(1, 0.16, 0.08), 1.6, 7.0], [Vector3(-1.4, 2.3, 1.2), Color(0.75, 0.85, 1.0), 1.3, 6.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.shadow_enabled = true
		m.add_child(o)
	var lontana := float(a[3]) if a.size() > 3 else 4.5
	if lontana > 0.0 and not vera:
		var ar := Area3D.new()
		ar.collision_layer = Layers.WATER_VOLUMES
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(4, 1, 4)
		f.shape = s
		ar.add_child(f)
		ar.position = Vector3(0, -0.5, -lontana - 2.0)
		m.add_child(ar)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	m.add_child(p)
	p.camera.make_current()
	if vera:
		var w := a[5].split_floats(",")
		p.teleport(Vector3(w[0], w[1], w[2]), deg_to_rad(w[3]))
	for i in 40:       # (il riscaldamento degli shader disegna il glitch per un attimo)
		await get_tree().physics_frame
	GameState.morti_totali = int(a[2]) if a.size() > 2 else 1
	Cerotti.aggiorna_tutti()
	var t := TiRimetteAPosto.prepara(p)
	t.alzati(true, 0.0)
	print("TRACCE acqua ", t.acqua, " impronte ", t.strada.size())
	for k in 2:
		var fino: float = [0.4, 1.3][k]
		var x := 0.0
		while x < fino:
			await get_tree().process_frame
			x += get_process_delta_time()
		await RenderingServer.frame_post_draw
		p.get_viewport().get_texture().get_image().save_jpg(a[1].path_join("banco_%d.jpg" % k), 0.93)
	get_tree().quit()
