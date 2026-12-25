extends Node
## Un palco leggero per guardare lei da vicino in pochi secondi (le prese e le scene da sola), senza la sala: una vasca di
## 7 m, piastrelle, il buio, una luce azzurra e una rossa. Le pose e i tempi sono quelli del gioco; le luci no.
## Uso: scatti_lei_palco.gd <cartella> [momenti separati da virgole: sola:io_e_te:5/10, morte:pupilla:0.4/1.2/2.2]
##   preset basso, un processo solo, qualche minuto sul renderer software.

const P := -0.22
var _r: Node3D
var _p: Player
var _a: AcquaDiLei
var _m: Marker3D
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _lastra(da: Vector3, a: Vector3, mat: Material) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = a - da
	cs.shape = f
	b.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = a - da
	m.mesh = bm
	m.material_override = mat
	b.add_child(m)
	b.position = (a + da) * 0.5
	_r.add_child(b)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[1]
	DirAccess.make_dir_recursive_absolute(_out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	RenderingServer.render_loop_enabled = false
	_r = Node3D.new()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.004, 0.006, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.35, 0.5)
	e.ambient_light_energy = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	_r.add_child(we)
	get_tree().root.add_child(_r)
	get_tree().current_scene = _r
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/ambiente/sala/sala_architettura_malta_col.jpg")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.5
	mat.roughness = 0.35
	for l in [[Vector3(-14, -0.4, -14), Vector3(14, 0, -5)], [Vector3(-14, -0.4, 5), Vector3(14, 0, 14)], [Vector3(-14, -0.4, -5), Vector3(-3.5, 0, 5)],
			[Vector3(3.5, -0.4, -5), Vector3(14, 0, 5)], [Vector3(-3.6, -1.5, -5.1), Vector3(3.6, -1.1, 5.1)], [Vector3(-14, 0, -14.3), Vector3(14, 6, -14)],
			[Vector3(-14.3, 0, -14), Vector3(-14, 6, 14)], [Vector3(14, 0, -14), Vector3(14.3, 6, 14)], [Vector3(-14, 0, 14), Vector3(14, 6, 14.3)]]:
		_lastra(l[0], l[1], mat)
	var acq := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(7, 10)
	acq.mesh = pm
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.02, 0.05, 0.06, 0.82)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.roughness = 0.08
	acq.material_override = am
	acq.position.y = P
	_r.add_child(acq)
	for d in [[Vector3(-9, 4.5, 7), Color(0.45, 0.65, 1.0), 5.0], [Vector3(10, 3.5, -8), Color(1.0, 0.16, 0.08), 6.0]]:
		var o := OmniLight3D.new()
		o.position = d[0]
		o.light_color = d[1]
		o.light_energy = d[2]
		o.omni_range = 16.0
		_r.add_child(o)
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	_r.add_child(_p)
	await _fisica(5)
	_p.camera.make_current()
	if OS.has_environment("FOV"):
		Grafica.imposta("fov", float(OS.get_environment("FOV")))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	_a = AcquaDiLei.new()
	_a.pelo = P
	_a.portata = 0.0
	_m = Marker3D.new()
	_a.add_child(_m)
	_m.position = Vector3(0, -1.1, 2.6)
	var l2: Array[Node3D] = [_m]
	_a.punti_uscita = l2
	_r.add_child(_a)
	await _fisica(3)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.has_method(&"mostra_suggerimento") or String(n.name).to_lower().contains("hud") or String(n.name).to_lower().contains("mani") or n.is_in_group(&"hud"):
			(n as CanvasLayer).visible = false
	for che in a[2].split(","):
		await _momento(che)
	get_tree().quit()


func _momento(che: String) -> void:
	var d := che.split(":")
	var scena: ScenaSola
	var presa: MorteLei
	var conta: ContaLei
	_p.set_physics_process(true)
	if d[0] == "sola":
		_p.teleport(Vector3(-6.2, 0.05, 5.6))
		await _fisica(3)
		_p.look_at_point(Vector3(0, 0.35, 2.6))
		_p.water_pack.view_model.visible = false
		_p.camera.fov = 32.0
		scena = ScenaSola.crea(_a, _m, StringName(d[1]), 60.0)
	elif d[0] == "conta":
		_p.camera.fov = 60.0
		_p.teleport(Vector3(-0.6, 0.05, 7.8))
		await _fisica(3)
		_p.look_at_point(Vector3(0, 0.6, 2.6))
		_p.water_pack.view_model.visible = false
		conta = ContaLei.crea(_a, _m, [] as Array[Node3D])
		conta.comincia()
	elif d[0] == "cerca":
		_p.camera.fov = 60.0
		_p.water_pack.view_model.visible = false
		_p.teleport(Vector3(-0.8, 0.05, 7.2))
		await _fisica(3)
		_p.look_at_point(Vector3(0, 0.4, 2.6))
		_a.affiora(_m, _p.global_position)
	else:
		_p.camera.fov = 75.0
		_p.water_pack.view_model.visible = true
		_p.teleport(Vector3(0, 0.05, 6.6))
		await _fisica(3)
		_p.look_at_point(Vector3(0, 2.6, 2.6) if d[1] != "abbraccio" else Vector3(0, 1.5, 13))
		_a.chiama(_m)
		for i in 700:
			await get_tree().physics_frame
			if _a.fase == AcquaDiLei.Fase.SU:
				break
		_a.set_physics_process(false)
		_p.set_physics_process(false)
		_p.set_process(false)
		presa = MorteLei.new()
		add_child(presa)
		presa.tocco = d[1] in ["tocco", "spalle"]
		presa.comincia(AcquaDiLei._lei, _p.camera.global_transform, {"tocco": &"polso", "spalle": &"abbraccio"}.get(d[1], StringName(d[1])), P)
	var t := 0.0
	for s in d[2].split("/"):
		while t < float(s):
			if presa:
				RegiaCamera.scena(&"palco", presa.passo(t))
			await get_tree().process_frame
			t += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		for i in 3:
			if presa:
				RegiaCamera.scena(&"palco", presa.passo(t))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s_%s.png" % [d[0], d[1], s]))
		RenderingServer.render_loop_enabled = false
		print("SCATTO %s %s occhio %s distanza %.2f" % [che, s, AcquaDiLei._lei.get_eye_position().snapped(Vector3.ONE * 0.01), _p.camera.global_position.distance_to(AcquaDiLei._lei.get_eye_position())])
	if conta:
		conta.smetti()
		conta.queue_free()
		await _fisica(140)
	if d[0] == "cerca":
		_a.immergi()
		await _fisica(140)
	if scena:
		scena.finisci()
		await _fisica(140)
	if presa:
		RegiaCamera.lascia(&"palco", 0.01)
		presa.queue_free()
		_a.set_physics_process(true)
		_p.set_process(true)
		_a._scendi(false)
		await _fisica(400)
