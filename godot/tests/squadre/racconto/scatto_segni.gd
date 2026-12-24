extends Node3D
## Scatti veri dei segni: contorno e orme sotto un neon, targhette a un metro, contrassegni a tre metri, disegni sul muro.
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_segni.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _scatola(misura: Vector3, dove: Vector3, ricetta: String, zona := "interni") -> void:
	var m := MeshInstance3D.new()
	m.mesh = Superfici.scatola(misura)
	m.position = dove
	var mat: Material = Superfici.materiale(ricetta, zona)
	m.material_override = mat
	add_child(m)


func _run() -> void:
	var fuori := OS.get_cmdline_user_args()[-1]
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color.BLACK
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.35, 0.45, 0.6)
	amb.environment.ambient_light_energy = 0.12
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment.ssr_enabled = true
	add_child(amb)
	_scatola(Vector3(9, 0.2, 9), Vector3(0, -0.1, 0), "cemento")
	_scatola(Vector3(9, 3, 0.2), Vector3(0, 1.5, -2.1), "vernice")
	var neon := SpotLight3D.new()
	neon.position = Vector3(1.2, 2.6, -1.2)
	neon.rotation_degrees = Vector3(-80, 200, 0)
	neon.spot_angle = 62
	neon.spot_range = 8
	neon.light_energy = 5.0
	neon.light_color = Color(0.86, 0.95, 1.0)
	neon.shadow_enabled = true
	add_child(neon)
	# la lampada in fondo: si specchia nelle orme
	var fondo := OmniLight3D.new()
	fondo.position = Vector3(3.6, 1.6, -1.4)
	fondo.omni_range = 7
	fondo.light_energy = 1.6
	fondo.light_color = Color(0.8, 0.92, 1.0)
	add_child(fondo)
	var c := Contrassegni.contorno()
	c.position += Vector3(-0.2, 0, 0.2)
	add_child(c)
	Contrassegni.orme(self, Vector3(0.6, 0, 0.5), Vector3(3.2, 0, 1.6))
	Contrassegni.orme(self, Vector3(0.7, 0, 0.95), Vector3(3.1, 0, 2.0), true, true)
	var muro := Node3D.new()
	muro.position = Vector3(0, 0, -2.0)
	add_child(muro)
	for i in 8:
		var s := Contrassegni.segno(Contrassegni.ID[i], 0.24)
		s.position += Vector3(-1.05 + i * 0.3, 1.95, 0)
		muro.add_child(s)
	for i in 12:
		var t := Contrassegni.targhetta(i)
		t.position += Vector3(-0.55 + i * 0.1, 1.5, 0)
		muro.add_child(t)
	var o := Contrassegni.omino()
	o.position = Vector3(-0.55 + 0.6 - 0.014, 1.496, 0.004)
	o.rotation.z = 0.06
	muro.add_child(o)
	for d: Array in [[&"bianco_otto", -1.3, 0.8], [&"colori_sei", 1.1, 0.8]]:
		var q := Contrassegni.quadro(Contrassegni.texture_disegno(d[0]), Contrassegni.misura_disegno(d[0]), Rect2(0, 0, 1, 1), "D")
		q.position += Vector3(d[1], d[2], 0)
		muro.add_child(q)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	for v: Array in [["segni_terra", Vector3(0.4, 1.6, 1.9), Vector3(0.6, 0, 0.2)], ["segni_muro", Vector3(0, 1.6, 1.0), Vector3(0, 1.25, -2)],
			["segni_targhette", Vector3(0.0, 1.55, -1.35), Vector3(0.0, 1.5, -2)], ["segni_orme", Vector3(0.9, 1.6, 2.6), Vector3(2.0, 0, 1.0)]]:
		cam.look_at_from_position(v[1], v[2])
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [fuori, v[0]], 0.9)
	print("scatti fatti")
	get_tree().quit()
