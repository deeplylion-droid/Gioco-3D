extends Node
## Foglio del lumino da notte su un muro vero (scala di servizio finta): spento, acceso, col cerotto, turchese che vira.
## xvfb-run ... --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd -- res://tests/scatti_lumino.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var cart: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	RegiaLuce.tempesta.posa(0.0, 0.0)
	var m := Node3D.new()
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/interni/ambiente_interni.tres") as Environment).duplicate()
	m.add_child(we)
	var muro := StandardMaterial3D.new()
	muro.albedo_color = Color(0.42, 0.41, 0.36)
	muro.roughness = 0.6
	var terra := StandardMaterial3D.new()
	terra.albedo_color = Color(0.20, 0.21, 0.22)
	terra.roughness = 0.22
	for q in [[Vector3(0, 1.4, -0.05), Vector3(6, 2.8, 0.1), muro], [Vector3(0, -0.05, 2), Vector3(6, 0.1, 4), terra],
			[Vector3(1.6, 0.09, 1), Vector3(2.4, 0.18, 2.0), terra], [Vector3(2.0, 0.27, 1), Vector3(1.6, 0.18, 2.0), terra]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		mi.mesh = b
		mi.material_override = q[2]
		mi.position = q[0]
		m.add_child(mi)
	m.add_child(ZonaLuce.nuova(&"tecnici", AABB(Vector3(-5, -1, -5), Vector3(10, 6, 12))))
	GameState.luci = GameState.Luci.BLACKOUT
	var l := LuminoNotte.new()
	l.position = Vector3(0.2, 0.46, 0.0)
	m.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 40.0
	m.add_child(cam)
	cam.make_current()
	var vicino := [Vector3(0.30, 0.56, 0.36), Vector3(0.2, 0.47, 0.0)]
	var lontano := [Vector3(-0.9, 1.6, 2.6), Vector3(0.7, 0.25, 0.3)]
	for q in [["a_spento", vicino, false], ["b_acceso", vicino, true], ["c_il_gradino", lontano, true], ["d_cerotto", vicino, true],
			["e_turchese", vicino, true], ["f_vira", vicino, true]]:
		if q[2]:
			l.accendi(true)
		if q[0] == "a_spento":
			# (spento lo si vede solo se c'è un filo di luce)
			RegiaLuce.imposta_fattore(&"foglio", 3.0)
		else:
			RegiaLuce.imposta_fattore(&"foglio", 1.0)
		if q[0] == "d_cerotto":
			l.con_cerotto()
		if q[0] == "e_turchese":
			l._cerotto.hide()
			l.colore = ColoriLuce.BAMBINI
		if q[0] == "f_vira":
			l.colore = ColoriLuce.LEI_FERITA.lerp(ColoriLuce.LEI, 0.3)
		cam.look_at_from_position(q[1][0], q[1][1])
		for i in 8:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cart.path_join(q[0] + ".jpg"), 0.92)
		print("salvato ", q[0])
	get_tree().quit()
