extends Node
## Disegna i semi dello spot (festa_spot.gd) su sfondo trasparente, un PNG per fotogramma, con le camere vere dello spot
## (scenes/spot/spot_inquadrature.json). Li monta tools/spot/semi_spot.py, che lancia anche questo.
## Uso: run.gd -- res://tests/apertura/regia_semi.gd <festa|voltati|bagnino> <A|B> <cartella> [un fotogramma ogni n]

const DATI := "res://scenes/spot/spot_inquadrature.json"
const RIS := Vector2i(1280, 720)
## [inquadratura dello spot da cui prende la camera, numero per festa_spot, primo fotogramma dentro l'inquadratura, quanti, camera ferma]
const PEZZI := {"festa": [5, 5, 0, 210, false], "voltati": [5, 71, 209, 4, true], "bagnino": [3, 41, 30, 72, true]}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var pezzo: Array = PEZZI[a[1]]
	var ogni := int(a[4]) if a.size() > 4 else 1
	DirAccess.make_dir_recursive_absolute(a[3])
	RegiaLuce.attiva = false
	Grafica.salva_su_disco = false
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATI))
	var inq: Dictionary
	for s in dati["segmenti"]:
		for q in s["inquadrature"]:
			if int(q["n"]) == pezzo[0]:
				inq = q
	var vp := SubViewport.new()
	vp.size = RIS
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.68)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	we.environment = e
	vp.add_child(we)
	# il sole dello spot (sala_pulita.gd)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-58.0, -150.0, 0.0)
	sole.light_color = Color(1.0, 0.96, 0.88)
	sole.light_energy = 1.7
	sole.shadow_enabled = true
	vp.add_child(sole)
	var festa := Node3D.new()
	festa.set_script(load("res://scripts/spot/festa_spot.gd"))
	festa.settima = a[2] == "B"
	vp.add_child(festa)
	var cam := Camera3D.new()
	cam.set_meta(&"grafica_fov_fisso", true)
	cam.attributes = CameraAttributesPractical.new()
	vp.add_child(cam)
	cam.current = true
	var regia: Node = (load("res://scripts/spot/regia_spot.gd") as GDScript).new()
	regia.set(&"_cam", cam)
	for i in 12:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	for f in range(0, pezzo[3], ogni):
		var t: float = (pezzo[2] + (0 if pezzo[4] else f)) / 30.0
		regia.call(&"_camera", inq["camera"], t, null)
		festa.a_tempo(f / 30.0, pezzo[1])
		if not is_inside_tree():
			return
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(a[3].path_join("%04d.png" % f))
	print("SEMI fatto ", a[1], " ", a[2])
	regia.free()
	get_tree().quit()
