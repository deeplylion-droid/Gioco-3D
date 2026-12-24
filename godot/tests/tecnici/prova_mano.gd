extends Node
## Prova veloce della mano di lei: una stanza vuota con le misure della sala pompe, la luce dal fondo e la mano, nelle pose
## della tabella; per ogni posa il soffitto come lo vede il giocatore e la mano da vicino. Uso: prova_mano.gd <cartella>
const POSE := [["apre", 0.72, 1.0, 1.0, 0.0], ["meta", 0.6, 0.55, 0.4, 0.0], ["scende", 0.40, 0.75, 0.6, 0.0], ["pugno", 0.34, 0.0, 0.0, 0.0], ["ciao", 0.72, 1.0, 1.0, 1.0]]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var cartella := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.58, 0.55)
	for b in [[Vector3(37.3, 5.6, -2.2), Vector3(18, 0.2, 12)], [Vector3(37.3, 2.7, -8.3), Vector3(18, 5.6, 0.2)], [Vector3(28.2, 2.7, -2.2), Vector3(0.2, 5.6, 12)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[1]
		mi.mesh = bm
		mi.material_override = m
		mi.position = b[0]
		r.add_child(mi)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	r.add_child(env)
	var regia := RegiaRisveglio.new()
	r.add_child(regia)
	var finto := Node3D.new()
	finto.add_child(Node3D.new())
	finto.get_child(0).name = "Acqua"
	r.add_child(finto)
	regia.prepara(finto, null)
	regia.set_process(false)
	var mano := regia.mano
	mano.visible = true
	print("mesh ", mano.mesh().get_aabb(), " layers ", mano.mesh().layers, " caster ", regia._su.shadow_caster_mask, " sk ", mano._sk.get_bone_count())
	regia._su.visible = true
	regia._su.light_energy = RegiaRisveglio.E_SU
	regia._rimbalzo.visible = true
	regia._rimbalzo.light_energy = 0.5
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.current = true
	for q in POSE:
		mano.position = RegiaRisveglio.VASCA + Vector3(-0.24, RegiaRisveglio.LUCE_Y + float(q[1]), 0.0)
		mano.apertura = q[2]
		mano.ventaglio = q[3]
		mano.saluto = q[4]
		for vista in 2:
			if vista == 0:
				cam.fov = 75.0
				cam.position = Vector3(43.6, 1.6, -1.4)
				cam.look_at(Vector3(37.0, 5.0, 0.6))
			else:
				cam.fov = 45.0
				cam.position = mano.position + Vector3(0.9, 0.9, 1.1)
				cam.look_at(mano.position + Vector3(0.12, 0, 0))
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%s_%s.jpg" % [q[0], ["soffitto", "vicino"][vista]]), 0.9)
	print("scatti: fatti")
	get_tree().quit()
