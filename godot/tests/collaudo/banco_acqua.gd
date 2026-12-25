extends Node3D
## Banco minuscolo dell'acqua: una stanza, una vasca, due lampade e la luce di lei. Parte in pochi secondi: per provare
## gli shader prima della sala vera.
## Uso: RISOLUZIONE=640x360 tools/scatto_sicuro.sh res://tests/collaudo/banco_acqua.gd <cartella> [stati,...]

var _luce: OmniLight3D
var _acqua: WaterBody


func _ready() -> void:
	_run.call_deferred()


func _scatola(s: Vector3, p: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = m
	mi.position = p
	add_child(mi)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[1]
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	_stanza(3.3)
	_giro(a, out)


func _camera(da: Vector3, a: Vector3) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 66.0
	cam.near = 0.05
	add_child(cam)
	cam.position = da
	cam.look_at(a)
	return cam


func _stanza(alta: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.002, 0.003, 0.004)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.06, 0.1, 0.11)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var muro := load("res://addons/acqua/materials/piastrelle_vasca.tres")
	_scatola(Vector3(8.4, 0.2, 7.4), Vector3(0, alta, 0), muro)
	_scatola(Vector3(8.4, alta + 1.7, 0.2), Vector3(0, (alta - 1.7) * 0.5, -3.6), muro)
	_scatola(Vector3(0.2, alta + 1.7, 7.4), Vector3(4.1, (alta - 1.7) * 0.5, 0), muro)
	_scatola(Vector3(0.2, alta + 1.7, 7.4), Vector3(-4.1, (alta - 1.7) * 0.5, 0), muro)
	_scatola(Vector3(8.0, 1.5, 1.9), Vector3(0, -0.75, 2.55), muro)
	_scatola(Vector3(8.2, 0.2, 7.2), Vector3(0, -1.4, 0), muro)
	for l in [[Vector3(1.6, 2.35, -3.3), Color(1, 0.05, 0.03), 3.0], [Vector3(-1.8, 2.6, -3.3), Color(0.7, 1.0, 0.9), 1.5]]:
		var o := OmniLight3D.new()
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 7.0
		o.position = l[0]
		add_child(o)
		var g := StandardMaterial3D.new()
		g.emission_enabled = true
		g.emission = l[1]
		g.emission_energy_multiplier = 8.0
		_scatola(Vector3(0.14, 0.14, 0.05), l[0] - Vector3(0, 0, 0.17), g)
	_acqua = WaterBody.new()
	_acqua.size = Vector2(8.0, 5.1)
	_acqua.bottom = -1.3
	_acqua.max_level = -0.02
	_acqua.level = -0.12
	_acqua.style = load("res://addons/acqua/presets/stile_3_scura.tres")
	_acqua.capture_env_cubemap = false
	_acqua.position = Vector3(0, 0, -0.95)
	add_child(_acqua)
	_luce = OmniLight3D.new()
	_luce.light_color = Color(1.0, 0.45, 0.75)
	_luce.light_energy = 2.6
	_luce.omni_range = 4.5
	_luce.position = Vector3(0.8, -0.72, -0.9)
	_luce.visible = false
	add_child(_luce)


func _giro(a: PackedStringArray, out: String) -> void:
	_camera(Vector3(-1.7, 1.55, 2.9), Vector3(0.6, 0.4, -1.6)).make_current()
	var modo := a[3] if a.size() > 3 else ""
	if modo == "oro":
		_acqua.luce_ricordo = Color(0.35, 0.26, 0.13)
	if modo in ["canale", "bassa"]:
		_acqua.visible = false
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(8.0, 5.1)
		pm.subdivide_width = 80
		pm.subdivide_depth = 50
		mi.mesh = pm
		var mat: ShaderMaterial = load("res://addons/acqua/materials/%s.tres" % ("acqua_canale" if modo == "canale" else "acqua_bassa_veloce")).duplicate()
		mat.set_shader_parameter(&"uv_metri", Vector2(8.0, 5.1))
		if modo == "canale":
			mat.set_shader_parameter(&"corrente", Vector2(-1.5, 0.0))
			mat.set_shader_parameter(&"miccia", -1.0)
		mi.material_override = mat
		mi.position = Vector3(0, -0.12 if modo == "canale" else -1.24, -0.95)
		add_child(mi)
		WaterManager.unregister_body(_acqua)
	var l: LinguaAcqua = WaterManager.lingua
	l.set_process(false)
	for q in (a[2] if a.size() > 2 else "calma,ce,arriva,specchio,esce").split(","):
		_luce.visible = not q in ["calma", "esce"]
		if _luce.visible:
			l.registra_luce(_luce)
		else:
			l.lascia_luce(_luce)
		LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)
		for i in 600:
			l.avanza(1.0 / 60.0)
		var giro: Array = {"ce": [[1, 3.0]], "arriva": [[2, 3.0]], "specchio": [[2, 3.0], [3, 0.4]],
				"esce": [[2, 3.0], [3, 0.4], [4, 0.25]]}.get(q, [])
		for g in giro:
			LinguaAcqua.segno(g[0], _luce.global_position)
			for i in int(g[1] * 60.0):
				l.avanza(1.0 / 60.0)
		l._scrivi()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("banco_%s.jpg" % q), 0.92)
		print("salvato %s a %d ms" % [q, Time.get_ticks_msec()])
	print("memoria massima del processo")
	# (di netto: col renderer software la chiusura normale a volte resta appesa)
	OS.kill(OS.get_process_id())
