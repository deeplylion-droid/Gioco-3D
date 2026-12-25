extends Node
## La caduta dal moncone e lei che scende con l'ombrello, nella sala delle condotte (solo i pezzi intorno alla vasca 3).
## Uso: ... --script res://tests/run.gd -- res://tests/serpentone/scatti_ombrello.gd <cartella> [secondi]...


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/test/inseguimento_prova.tscn")
	_vai.call_deferred()


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	for i in 200:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	var p := GameState.player
	var sala: SalaInseguimento = get_tree().current_scene.get_node("SalaInseguimento")
	sala.comparsa = PackedFloat32Array([999, 999, 999])
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = false
	env.volumetric_fog_enabled = false
	(get_tree().current_scene.get_node("Ambiente") as WorldEnvironment).environment = env
	if OS.has_environment("PRESET"):
		Grafica.applica_preset(OS.get_environment("PRESET"))
		# (il preset si salva da solo in settings.cfg: dopo lo scatto va tolto)
		print("scatto preset ", OS.get_environment("PRESET"), " glow ", env.glow_enabled, " scala ", get_viewport().scaling_3d_scale)
	var c := Vector3(70.5, -23, -5)
	for m: GeometryInstance3D in sala.find_children("*", "GeometryInstance3D", true, false):
		if not sala.serp.is_ancestor_of(m) and not (m.global_transform * m.get_aabb()).abs().intersects(AABB(c - Vector3(7, 7, 6), Vector3(14, 14, 12))):
			m.visible = false
	for l: Light3D in sala.find_children("*", "Light3D", true, false):
		if not sala.serp.is_ancestor_of(l) and l.global_position.distance_to(c) > 9.0:
			l.visible = false
	p.input_enabled = false
	p.water_pack.set_equipped(false, false)
	sala.serp.ora = sala.serp.tubi["ins_A_tubo_2"]
	sala.serp._cadi(sala.serp.ora)
	sala.serp.ora = {}
	var o := sala.serp.ombrello
	o.set_physics_process(false)
	p.set_physics_process(false)
	RenderingServer.render_loop_enabled = true
	for x in a.slice(2):
		while o.t < float(x):
			var tt := o.t
			var y := maxf(-19.7 - 4.9 * tt * tt, -28.58)
			p.global_position = Vector3(maxf(71.2 - 2.4 * tt, 68.6), y, -5.0)
			p.reset_physics_interpolation()
			o.aggiorna(0.02)
		p.look_at_point(sala.serp.strozza.posto * Vector3(0, 3.2, 0) if o.t > 0.4 else o._bocca)
		p._update_head(1.0)
		for i in 3:
			await get_tree().process_frame
			p._update_head(1.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/o_%05.2f.png" % [a[1], float(x)])
		print("scatto %d ms %s" % [Time.get_ticks_msec(), x])
	get_tree().quit()
