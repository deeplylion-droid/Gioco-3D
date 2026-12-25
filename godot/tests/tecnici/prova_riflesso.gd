extends Node
## Prova veloce del riflesso della vasca di raccolta: una scatola rossa accesa davanti all'acqua, e una riga per ogni
## modo di accendere i riflessi. Stampa quanto rosso arriva sull'acqua. Uso: prova_riflesso.gd <cartella>

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var cartella := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var r := Node3D.new()
	get_tree().root.add_child(r)
	var tank := (load("res://scenes/props/water_tank.tscn") as PackedScene).instantiate() as Node3D
	tank.set(&"inner_size", Vector3(4.8, 1.7, 3))
	tank.set(&"build_walls", false)
	tank.set(&"fill", 0.9118)
	tank.position = Vector3(0, -1.7, 0)
	r.add_child(tank)
	var link := (load("res://addons/acqua/scenes/acqua_per_vasca.tscn") as PackedScene).instantiate()
	link.set(&"tank", tank)
	link.set(&"style", load("res://scenes/tecnici/acqua_del_cuore.tres"))
	r.add_child(link)
	for b in [[Vector3(0, -1.75, 0), Vector3(4.8, 0.1, 3), Color(0.3, 0.3, 0.3), 0.0], [Vector3(0, 2.0, -4.2), Vector3(1.4, 1.6, 0.1), Color(1, 0.05, 0.03), 2.0]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[1]
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = b[2]
		m.emission_enabled = b[3] > 0.0
		m.emission = b[2]
		m.emission_energy_multiplier = b[3]
		mi.material_override = m
		mi.position = b[0]
		r.add_child(mi)
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.position = Vector3(0, 1.6, 2.1)
	cam.look_at(Vector3(0, 0.0, -3.2))
	cam.current = true
	for caso in ["spento", "sonda_esclusa", "sonda_di_serie"]:
		var env: Environment = AmbienteHorror.crea(false)
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
		if caso == "cielo_nero":
			env.sky = Sky.new()
			env.sky.sky_material = ProceduralSkyMaterial.new()
			env.sky.sky_material.sky_energy_multiplier = 0.0
			env.sky.sky_material.ground_energy_multiplier = 0.0
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		elif caso == "sala":
			env = load("res://assets/env/sala_environment.tres")
		cam.environment = env
		if caso.begins_with("sonda"):
			var sonda := ReflectionProbe.new()
			sonda.size = Vector3(18, 6, 12)
			sonda.box_projection = true
			sonda.interior = true
			sonda.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			sonda.position = Vector3(0, 1.5, 0)
			r.add_child(sonda)
			if caso == "sonda_di_serie":
				sonda.reflection_mask = 0xFFFFF
			print("maschera ", sonda.reflection_mask)
		for f in [3.2, 25.0]:
			for c in [link]:
				c.material.set_shader_parameter("reflection_strength", f)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_jpg(cartella.path_join("%s_%d.jpg" % [caso, int(f)]), 0.9)
			var rosso := 0.0
			for y in range(img.get_height() / 2, img.get_height(), 4):
				for x in range(0, img.get_width(), 4):
					var p := img.get_pixel(x, y)
					rosso = maxf(rosso, p.r - p.g)
			print("caso ", caso, " forza ", f, " rosso sull'acqua ", snappedf(rosso, 0.001))
	print("scatti: fatti")
	OS.kill(OS.get_process_id())
