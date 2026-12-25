extends Node3D
## Foglio delle animazioni di lei: tante copie in fila, ferme ognuna al suo istante.
## Uso (xvfb, vulkan): run.gd -- res://tests/show/vetrina_lei.gd <uscita.png> <vista fronte|lato> anim:t [anim:t ...]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_tree().root.scaling_3d_scale = 1.0
	var lato := a[2] == "lato"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.27, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sole)
	var voci := a.slice(3)
	var col := mini(voci.size(), 6)
	for i in voci.size():
		var p := voci[i].split(":")
		var l := MedusaAffacciata.new()
		l.model = LeiOblo.MODELLO
		l.bell_material = LeiOblo.CAMPANA
		l.material_map = LeiOblo.MATERIALI.duplicate()
		l.animazioni_inseguimento = true
		l.position = Vector3((i % col) * 6.0, -(i / col) * 8.5, 0)
		l.rotation_degrees.y = 90.0 if lato else 0.0
		add_child(l)
		var ap := l.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for lib in ["spot", "show"]:
			var f := "res://assets/models/medusa/medusa_%s.res" % lib if lib == "spot" else "res://assets/show/medusa_show.res"
			if not ap.has_animation_library(lib) and ResourceLoader.exists(f):
				ap.add_animation_library(lib, load(f))
		if i == 0:
			for n in ap.get_animation_list():
				print("ANIM %s %.2f" % [n, ap.get_animation(n).length])
		ap.play(p[0])
		ap.seek(float(p[1]), true)
		ap.pause()
		var t := Label3D.new()
		t.text = voci[i]
		t.font_size = 96
		t.position = l.position + Vector3(0, -3.6, 2)
		add_child(t)
		var riga := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(4, 0.03, 0.03)
		riga.mesh = b
		riga.position = l.position + Vector3(0, 0, 1.5)
		add_child(riga)
	var righe := (voci.size() - 1) / col + 1
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(8.5 * righe, col * 6.0 * 9.0 / 16.0)
	cam.position = Vector3((col - 1) * 3.0, 0.6 - (righe - 1) * 4.25, 20)
	add_child(cam)
	cam.make_current()
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
