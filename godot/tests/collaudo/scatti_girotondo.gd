extends Node
## Il girotondo del finale in una stanza grande come la camera stagna (visione «bambini e squalo», 5): buio, lanterna, foglio, per
## mano, la settima ombra. Uso: ... -- res://tests/collaudo/scatti_girotondo.gd <cartella> [solo=nome]

var cartella := ""
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatto(nome: String, xf: Transform3D, fov := 75.0, attesa := 6) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo=") and not nome.begins_with(a.substr(5)):
			return
	cam.global_transform = xf
	cam.fov = fov
	await _frames(attesa)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
	print("scatto ", nome)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	var scena := Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	cam = Camera3D.new()
	scena.add_child(cam)
	# la camera stagna: 2,75 m di soffitto; il primo tratto largo 2,8 fino a 0,8 m davanti al giocatore, poi la stanza larga 6,4 m e
	# lunga fino a 7,3 m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.40, 0.42, 0.40)
	mat.roughness = 0.5
	for m in [[Vector3(0, -0.05, -3), Vector3(7, 0.1, 10)], [Vector3(0, 2.8, -3), Vector3(7, 0.1, 10)], [Vector3(-3.25, 1.4, -4.05), Vector3(0.1, 2.8, 6.5)],
			[Vector3(3.25, 1.4, -4.05), Vector3(0.1, 2.8, 6.5)], [Vector3(0, 1.4, -7.35), Vector3(6.6, 2.8, 0.1)], [Vector3(-2.3, 1.4, 0.2), Vector3(1.8, 2.8, 2.0)], [Vector3(2.3, 1.4, 0.2), Vector3(1.8, 2.8, 2.0)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = m[1]
		mi.mesh = b
		mi.position = m[0]
		mi.material_override = mat
		scena.add_child(mi)
	var g := Girotondo.new()
	g.ombra_di_lei = true
	scena.add_child(g)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	var occhi := Vector3(0, 1.62, 0)
	var ai_bambini := Transform3D(Basis.looking_at(Vector3(0, 0.85, -2.3) - occhi, Vector3.UP), occhi)
	g.guarda(occhi)
	await _frames(10)
	await _scatto("1_buio", ai_bambini, 75.0, 3)
	g.accendi()
	await get_tree().create_timer(0.7).timeout
	await _scatto("2_lanterna", ai_bambini)
	g.per_mano(0.0)
	g.guarda(occhi)
	g._lei.visible = true
	g._apri_braccia(1.0)
	g.bambini[5].gesto(&"zoccolo_teso", 0.0)
	await _frames(4)
	for i in 5:
		print("mani %d-%d: %.3f m" % [i, i + 1, g.distanza_mani(i)])
	await _scatto("3_girotondo", g.camera_finale(occhi), 75.0, 10)
	await _scatto("4_mani", Transform3D(Basis.looking_at(Vector3(0.75, 0.62, -2.4) - Vector3(0.0, 1.35, -0.7), Vector3.UP), Vector3(0.0, 1.35, -0.7)), 42.0)
	if OS.get_cmdline_user_args().has("alto"):
		# (la sagoma da vicino, resa visibile: per controllare le braccia e i nastri)
		for m: GeometryInstance3D in g._lei.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		await _scatto("5_dall_alto", Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.FORWARD), Vector3(0, 0.75, -1.8)).looking_at(Vector3(0, 0, -1.8001), Vector3.FORWARD), 75.0)
	get_tree().quit(0)
