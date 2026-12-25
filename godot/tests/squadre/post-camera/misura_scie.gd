extends Node
## Le scie quando ci si gira in fretta: si gira a 300 gradi al secondo, si prende il fotogramma, e lo si confronta con la
## stessa posa da fermi. Quello che avanza è scia. Un caso per volta, per sapere chi la fa.
## Uso: xvfb-run ... --script res://tests/run.gd -- res://tests/squadre/post-camera/misura_scie.gd <cartella>

var env: Environment
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	env = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var grigio := StandardMaterial3D.new()
	grigio.albedo_color = Color(0.35, 0.36, 0.4)
	grigio.roughness = 0.35
	for i in 14:
		var ang := TAU * i / 14.0
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.6, 4.0, 0.6)
		m.mesh = b
		m.material_override = grigio
		m.position = Vector3(sin(ang) * 6.0, 1.0, cos(ang) * 6.0)
		add_child(m)
		if i % 3 == 0:
			var l := OmniLight3D.new()
			l.light_color = [Color(1, 0.2, 0.1), Color(1, 0.8, 0.5), Color(0.4, 0.7, 1), Color(1, 0.4, 0.75)][(i / 3) % 4]
			l.light_energy = 5.0
			l.omni_range = 6.0
			l.light_volumetric_fog_energy = 3.0
			l.position = Vector3(sin(ang + 0.2) * 5.0, 2.0, cos(ang + 0.2) * 5.0)
			add_child(l)
	var pav := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	pav.mesh = pm
	pav.material_override = grigio
	pav.position.y = -1.0
	add_child(pav)
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.position.y = 0.6
	cam.current = true
	await _f(10)
	var base := env.volumetric_fog_temporal_reprojection_amount
	await _caso("com'è", a[1])
	env.volumetric_fog_temporal_reprojection_amount = 0.4
	await _caso("nebbia 0,4", a[1])
	env.volumetric_fog_temporal_reprojection_enabled = false
	await _caso("nebbia senza storia", a[1])
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = base
	env.ssil_enabled = false
	await _caso("senza SSIL", a[1])
	env.ssr_enabled = false
	await _caso("senza SSIL e SSR", a[1])
	get_tree().quit()


func _caso(nome: String, cartella: String) -> void:
	cam.rotation.y = 0.0
	await _f(12)
	for i in 14:
		cam.rotation.y += deg_to_rad(5.0)
		await get_tree().process_frame
	var gira := await _scatto()
	await _f(24)
	var ferma := await _scatto()
	var somma := 0.0
	var forti := 0
	var n := 0
	for y in range(0, gira.get_height(), 3):
		for x in range(0, gira.get_width(), 3):
			var d := absf(gira.get_pixel(x, y).get_luminance() - ferma.get_pixel(x, y).get_luminance()) * 255.0
			somma += d
			forti += int(d > 6.0)
			n += 1
	print("SCIA %s: media %.2f, oltre 6 livelli %.1f%%" % [nome, somma / n, 100.0 * forti / n])
	gira.save_png(cartella.path_join("%s_gira.png" % nome.replace(" ", "_").replace("'", "")))
	ferma.save_png(cartella.path_join("%s_ferma.png" % nome.replace(" ", "_").replace("'", "")))


func _scatto() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
