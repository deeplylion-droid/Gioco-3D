extends Node
## La tua sinistra contro il viso di lei, e lei che la prende. Uso: ... scatti_viso.gd <cartella> [tempi] [preset]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "basso")
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.01, 0.012, 0.016)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.6, 0.8)
	we.environment.ambient_light_energy = 0.35
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	r.add_child(we)
	var pav := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 0.2, 80)
	pav.add_child(cs)
	pav.position.y = -0.1
	r.add_child(pav)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	for i in 5:
		await get_tree().physics_frame
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(Vector3(0, 0.05, 2.5))
	p.find_child("HUD", true, false).set(&"visible", false)
	p.water_pack.set_equipped(true, false)
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	m.bell_material = LeiOblo.CAMPANA
	m.material_map = LeiOblo.MATERIALI.duplicate()
	m.animazioni_inseguimento = true
	m.animazione = &"inseguimento/incombe"
	r.add_child(m)
	m.global_position = Vector3(0, -1.5, 0)
	m.add_to_group(&"medusa_che_prende")
	m.add_to_group(AcquaDiLei.LEI_IN_SCENA)
	p.look_at_point(Vector3(0, 1.6, 0))
	for i in 12:
		await get_tree().physics_frame
	MorteLei.prese_nuove = true
	preload("res://scripts/game/stato_lei.gd").preso_in(Vector3.ZERO)
	print("SALVATO presa ", MorteLei.scegli(m))
	p.input_enabled = false
	var s := (load("res://scenes/ui/death_sequence.tscn") as PackedScene).instantiate()
	s.set(&"cause", &"medusa")
	get_tree().root.add_child(s)
	var c := Corpo.di(p)
	c.prese.comincia(&"medusa")
	for q: float in (a[2] if a.size() > 2 else "0.3,0.7,1.0,1.3,1.7,2.1").split_floats(","):
		while float(s.get(&"elapsed")) < q:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[1].path_join("%.1f.png" % q))
		print("SALVATO %.2f viso %s corto %s" % [float(s.get(&"elapsed")), c.prese._presa_viso != null, c.braccia[0].corto])
	OS.kill(OS.get_process_id())
