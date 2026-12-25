extends "res://tests/collaudo/scatti_firme.gd"
## Le otto facce di cera a 3 m, la faccia che cola, e la statua del bagnino prima e dopo il blackout (visione «bambini e squalo», 6 e 7).
## Uso: ... -- res://tests/collaudo/scatti_cera_statua.gd <cartella>


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	scena = Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	cam = Camera3D.new()
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	_muro(Vector3(0, -0.1, 0), Vector3(14, 0.2, 14))
	_muro(Vector3(0, 1.6, -1.2), Vector3(14, 3.4, 0.2))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.55)
	l.light_energy = 3.2
	l.omni_range = 9.0
	l.shadow_enabled = true
	l.position = Vector3(-1.2, 2.3, 3.0)
	scena.add_child(l)
	var c: Array[Bambino] = []
	for i in 8:
		var b := _bimbo(CUBO, Vector3((i - 3.5) * 0.62, 0, 0))
		c.append(b)
	await _frames(4)
	for i in 8:
		c[i].fissa(Vector3(0, 1.5, 4.0))
		(c[i].get_node(^"Cera") as FacciaCera).metti(i)
	await _scatto("1_otto_facce", Vector3(0, 1.45, 3.4), Vector3(0, 0.85, 0), 46.0)
	for i in 8:
		var f := c[i].get_node(^"Cera") as FacciaCera
		f.set_process(false)
		f.metti(0)
		(c[i].get_node(^"Firma") as FirmaLuce).imposta(&"scioglie", i / 7.0)
	c[7].gesto(&"si_tocca_la_faccia", 0.0)
	await _scatto("2_cola", Vector3(0, 1.45, 3.4), Vector3(0, 0.85, 0), 46.0)
	for b in c:
		b.queue_free()
	var m := MascotteSala.new()
	m.position = Vector3(-10.0, 0, -1.5)
	m.rotation.y = 0.0
	scena.add_child(m)
	var st := m.get_node(^"StatuaSqualo") as Node3D
	st.rotation.y = 0.0
	await _scatto("3_statua_prima", Vector3(-0.6, 1.62, 3.0), Vector3(-0.1, 1.35, 0), 55.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	l.light_color = Color(0.55, 0.65, 1.0)
	l.light_energy = 2.0
	await _scatto("4_statua_dopo", Vector3(-0.6, 1.62, 3.0), Vector3(-0.1, 1.35, 0), 55.0)
	await _scatto("5_polvere", Vector3(-0.9, 1.3, 1.4), Vector3(-0.35, 0.4, 0.25), 60.0)
	get_tree().quit(0)
