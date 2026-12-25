extends "res://tests/collaudo/scatti_firme.gd"
## I pezzi dei bambini e dello squalo per le zone della 0.8.0 (scripts/creature/zone/), in stanze di prova: la catena nel lampo, l'agnellino
## con la sua ombra al tramonto, i quattro in platea, il cubo al faro, la parete dei peluche con lui in mezzo, il furto, il quadro dell'appello, il
## bagnino di spalle. Uso: ... -- <questo> <cartella> [solo=a,b]


func _luce(pos: Vector3, a: Vector3, col: Color, en: float, angolo := 40.0, portata := 30.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = col
	l.light_energy = en
	l.spot_angle = angolo
	l.spot_range = portata
	l.shadow_enabled = true
	scena.add_child(l)
	l.look_at_from_position(pos, a, Vector3.UP if absf((a - pos).normalized().y) < 0.99 else Vector3.RIGHT)
	return l


func _omni(pos: Vector3, col: Color, en: float, portata := 6.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = en
	l.omni_range = portata
	l.shadow_enabled = true
	l.position = pos
	scena.add_child(l)
	return l


func _vuole(n: String) -> bool:
	return solo.is_empty() or n in Array(solo)


func _svuota() -> void:
	for c in scena.get_children():
		if c != cam and not c is WorldEnvironment:
			c.free()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var args := OS.get_cmdline_user_args()
	cartella = args[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	for a in args:
		if a.begins_with("solo="):
			solo = a.substr(5).split(",")
	scena = Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.environment.ambient_light_energy *= 0.2
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	cam = Camera3D.new()
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	for n: String in ["catena", "ombra", "platea", "faro", "parete", "furto", "appello", "spalle"]:
		if _vuole(n):
			await call("_" + n)
			_svuota()
	get_tree().quit(0)


func _scatta(nome: String, da: Vector3, a: Vector3, fov := 60.0, attesa := 8) -> void:
	cam.fov = fov
	cam.look_at_from_position(da, a, Vector3.UP)
	await _frames(attesa)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cartella.path_join(nome + ".png"))
	print("scatto ", nome)


func _catena() -> void:
	_muro(Vector3(0, -0.05, 0), Vector3(8, 0.1, 8))
	_muro(Vector3(0, 3, -3), Vector3(8, 6, 0.1))
	_luce(Vector3(-2, 2.5, -2.6), Vector3(0, 0.8, 0), Color(0.7, 0.85, 1.0), 40.0, 60.0)
	_omni(Vector3(1.6, 1.6, 2.0), Color(0.7, 0.85, 1.0), 1.2)
	var b := BambinoCatena.new()
	b.rotation.y = PI * 0.5
	scena.add_child(b)
	await _scatta("catena_1_tira", Vector3(0.6, 1.1, 3.0), Vector3(0, 0.9, 0))
	await _frames(14)
	await _scatta("catena_2_tira", Vector3(2.4, 1.1, 1.8), Vector3(0, 0.9, 0))
	b.rotta()
	await _scatta("catena_3_rotta", Vector3(1.4, 1.1, 2.6), Vector3(0, 0.75, 0))


func _ombra() -> void:
	_muro(Vector3(0, -0.05, 5), Vector3(14, 0.1, 30))
	_muro(Vector3(0, 3, -4), Vector3(14, 8, 0.1))
	_luce(Vector3(0, 1.35, -3.6), Vector3(0, 0.35, 6), Color(1.0, 0.45, 0.12), 30.0, 62.0, 48.0)
	var b := Presenze.agnellino_con_ombra(scena)
	b.gesto(&"saluta", 0.1)
	await _frames(20)
	await _scatta("ombra_1", Vector3(0.6, 1.65, 10.0), Vector3(0, 0.3, 2.0), 70.0)
	await _scatta("ombra_2", Vector3(1.6, 1.5, 4.0), Vector3(0, 0.4, 0.0), 65.0)


func _platea() -> void:
	_muro(Vector3(0, -0.45, 0), Vector3(8, 0.1, 6))
	_luce(Vector3(0, 3.0, 5), Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.6), 7.0, 45.0)
	var p := PubblicoVero.new()
	scena.add_child(p)
	var posti := []
	for i in 4:
		var x := -1.05 + 0.7 * i
		_muro(Vector3(x, -0.025, 0), Vector3(0.42, 0.05, 0.40))
		posti.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
	p.metti(posti)
	p.musica(true)
	await _scatta("platea_1", Vector3(0.3, 0.9, 3.0), Vector3(0, 0.4, 0), 55.0, 14)
	p.musica(false)
	cam.look_at_from_position(Vector3(1.4, 0.9, 3.0), Vector3(1.4, 0.9, 8.0), Vector3.UP)
	await _frames(6)
	await _scatta("platea_2_girati", Vector3(1.4, 0.9, 3.0), Vector3(0, 0.4, 0), 55.0, 3)


func _faro() -> void:
	_muro(Vector3(0, -0.05, 0), Vector3(6, 0.1, 6))
	_luce(Vector3(-0.8, 1.6, -2.2), Vector3(0, 0.8, 0.6), Color(1.0, 0.9, 0.7), 14.0, 60.0)
	_omni(Vector3(1.6, 1.8, 1.8), Color(0.8, 0.8, 1.0), 0.8)
	Presenze.crea(scena, &"cubo", &"manovella")
	await _scatta("faro_1", Vector3(1.2, 1.1, 2.3), Vector3(0, 0.75, 0), 50.0)
	await _scatta("faro_2_lato", Vector3(-2.4, 1.1, 0.5), Vector3(0, 0.75, 0.1), 50.0)


func _parete() -> void:
	var p := ParetePeluche.new()
	p.colonne = 19
	p.lui = Vector2i(10, 1)
	p.buco = Rect2i(9, 0, 3, 3)
	scena.add_child(p)
	_muro(Vector3(4.9, -0.05, 3), Vector3(12, 0.1, 9))
	_muro(Vector3(4.9, 2.5, -0.45), Vector3(12, 5, 0.1))
	for f in range(1, p.file):
		_muro(Vector3(5.84, p.quota(f) - 0.012, -0.02), Vector3(11.7, 0.022, 0.42))
	var l := _luce(Vector3(6.6, 1.4, 5.2), Vector3(4.9, 1.6, 0), Color(1.0, 0.93, 0.82), 9.0, 45.0)
	await _scatta("parete_1_prima", Vector3(6.6, 1.6, 5.4), Vector3(5.4, 1.5, 0), 70.0)
	cam.look_at_from_position(Vector3(6.6, 1.6, 5.4), Vector3(6.6, 1.6, 12.0), Vector3.UP)
	await _frames(20)
	await _scatta("parete_2_ti_guardano", Vector3(6.6, 1.6, 5.4), Vector3(5.4, 1.5, 0), 70.0)
	l.light_energy = 2.2
	l.light_color = Color(1.0, 0.25, 0.65)
	await _scatta("parete_3_occhi", Vector3(6.6, 1.6, 5.4), Vector3(5.4, 1.5, 0), 70.0)
	l.light_color = Color(1.0, 0.93, 0.82)
	l.light_energy = 9.0
	await _scatta("parete_4_vicino_prima", Vector3(5.65, 1.55, 2.4), Vector3(5.45, 1.25, 0), 45.0)
	cam.look_at_from_position(Vector3(5.65, 1.55, 2.4), Vector3(5.65, 1.55, 9.0), Vector3.UP)
	await get_tree().create_timer(0.6).timeout
	await _scatta("parete_4b_vicino_dopo", Vector3(5.65, 1.55, 2.4), Vector3(5.45, 1.25, 0), 45.0, 3)
	p.bagna()
	p.chiusi = 60.0
	await get_tree().create_timer(0.5).timeout
	await _scatta("parete_4c_occhi_chiusi", Vector3(5.65, 1.55, 2.3), Vector3(5.46, 1.36, 0), 24.0, 2)
	p.trova(true)
	await _frames(34)
	await _scatta("parete_5_salta", Vector3(6.6, 1.6, 4.2), Vector3(5.4, 0.9, 0), 70.0, 2)
	await _frames(60)
	await _scatta("parete_6_buco", Vector3(6.6, 1.6, 4.2), Vector3(5.4, 0.9, 0), 70.0, 2)


func _furto() -> void:
	_muro(Vector3(0, -0.05, 0), Vector3(12, 0.1, 14))
	_luce(Vector3(0.4, 1.7, 3.5), Vector3(0, 0.6, -1.0), Color(1.0, 0.95, 0.85), 8.0, 45.0)
	var q := LadroTessera.new()
	scena.add_child(q)
	var strada: Array[Vector3] = [Vector3(0.6, 0, -2.0), Vector3(-0.5, 0, -6.0)]
	q.ruba(strada)
	await get_tree().create_timer(0.22).timeout
	await _scatta("furto_1", Vector3(0.7, 1.3, 1.7), Vector3(0, 0.6, 0), 60.0, 1)
	await get_tree().create_timer(0.35).timeout
	await _scatta("furto_2", Vector3(0.7, 1.3, 1.7), Vector3(0, 0.6, 0), 60.0, 1)
	await q.arrivato
	q.corri([Vector3(0.6, 0, -2.0), Vector3(0.2, 0, 0.6)] as Array[Vector3])
	await get_tree().create_timer(0.8).timeout
	await _scatta("furto_3", q.global_position + q.global_basis * Vector3(0.75, 0.75, 0.9), q.global_position + Vector3.UP * 0.6, 60.0, 1)


func _appello() -> void:
	_muro(Vector3(0, 1.5, -0.05), Vector3(5, 3, 0.1))
	_omni(Vector3(0.9, 2.4, 1.8), Color(0.8, 0.9, 1.0), 0.7)
	var q := QuadroAppello.new()
	scena.add_child(q)
	q.position = Vector3(0, 1.55, 0)
	q.secondi = 9999.0
	await _scatta("appello_1_spento", Vector3(0.2, 1.6, 2.0), Vector3(0, 1.55, 0), 60.0)
	q.corrente()
	await _frames(30)
	await _scatta("appello_2_acceso", Vector3(0.2, 1.6, 2.0), Vector3(0, 1.55, 0), 60.0)


func _spalle() -> void:
	_muro(Vector3(0, -0.05, 0), Vector3(4.5, 0.1, 24))
	_muro(Vector3(-2.3, 1.6, 0), Vector3(0.1, 3.3, 24))
	_muro(Vector3(2.3, 1.6, 0), Vector3(0.1, 3.3, 24))
	_luce(Vector3(0, 3.0, 5.0), Vector3(0, 0.0, 2.0), Color(1.0, 0.62, 0.32), 16.0, 50.0)
	var q := SqualoDiSpalle.new()
	scena.add_child(q)
	q._t = 1.8
	await _scatta("spalle_1", Vector3(0.3, 1.65, -7.0), Vector3(0, 1.1, 0), 75.0, 6)
	await _scatta("spalle_2", Vector3(-1.4, 1.65, -1.9), Vector3(0, 1.3, 0.2), 75.0, 6)
	await _scatta("spalle_3_accanto", Vector3(-1.6, 1.65, 0.4), Vector3(0.2, 1.35, 0.3), 75.0, 6)
