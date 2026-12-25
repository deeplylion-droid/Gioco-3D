extends Node
## Lei rifà i tuoi gesti all'oblò: scatti in fila, dal corridoio, e la clip finta di un giocatore nervoso.
## Uso: come scatti_lancia.gd: ... -- res://tests/scatti_lei_ti_rifa.gd <cartella> [prova]   (prova: niente scatti, solo controlli)

var _cart := ""


func _ready() -> void:
	_cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(_cart)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


static func clip_finta() -> Dictionary:
	var n := 180
	var c := {"nome": "primo_zaino", "dt": 1.0 / 30.0, "n": n, "mossa": 1.0}
	for k in RegistroGesti.CAMPI:
		var a := PackedFloat32Array()
		a.resize(n)
		c[String(k)] = a
	for i in n:
		var t := i / 30.0
		c.yaw[i] = 0.55 * sin(t * 1.5)
		c.pitch[i] = 0.3 * sin(t * 1.9 + 0.8) + (0.5 if t > 4.6 else 0.0) * minf((t - 4.6) * 2.0, 1.0)
		c.getto[i] = 1.0 if (t > 2.6 and t < 2.8) or (t > 3.05 and t < 3.25) else 0.0
	return c


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	LeiTiRifa.acceso = true
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("gi", 0)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var e := AmbienteHorror.crea(false)
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_energy = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	r.add_child(we)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 0.2, 20)
	suolo.add_child(cs)
	r.add_child(suolo)
	suolo.position.y = -0.1
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	r.add_child(p)
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(false, false)
	RegistroGesti.azzera()
	RegistroGesti.clip.append(clip_finta())
	p.teleport(Vector3(0.2, 0, 6.0), PI)
	var o := ObloLei.new()
	o.name = LeiTiRifa.OBLO
	o.posa = "sbircia"
	for k in {"vasca_larga": 2.56, "vasca_fonda": 5.6, "vasca_sotto": 7.0, "vicino": 0.9}:
		o.set(k, {"vasca_larga": 2.56, "vasca_fonda": 5.6, "vasca_sotto": 7.0, "vicino": 0.9}[k])
	o.position = Vector3(0, 1.5, 0)
	o.zona = AABB(Vector3(-6, -1, 0), Vector3(12, 4, 12))
	r.add_child(o)
	await _f(30)
	var s := o.get_node(^"LeiTiRifa") as LeiTiRifa
	p.teleport(Vector3(0.15, 0, 1.45), 0.0)
	p.look_at_point(Vector3(0, 1.5, 0))
	RenderingServer.render_loop_enabled = false
	for t: float in [5.2, 10.2, 11.5, 13.0, 15.0, 15.8]:
		while _tempo(o) < t:
			# (di fronte: giri lo sguardo, e lei lo rifà)
			if s.fase == LeiTiRifa.Fase.COPIA and s._t < 3.5:
				p.set_look(0.45 * sin(s._t * 1.8), 0.06)
			await _f(1)
			_passati += 1
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(_cart.path_join("t%04.1f.jpg" % t), 0.92)
		print("salvato %.1f fase %d stato %d peso %.2f" % [t, s.fase, o.stato, s._im.peso if is_instance_valid(s._im) else -1.0])
	get_tree().quit()


var _passati := 0


func _tempo(_o: ObloLei) -> float:
	return _passati / 60.0
