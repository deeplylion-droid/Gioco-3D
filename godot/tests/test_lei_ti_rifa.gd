extends Node
## La scena all'oblò del personale (LeiTiRifa): l'ordine delle cose, la mano sul petto prima di voltarsi, una volta sola,
## e niente scena per chi è rimasto fermo.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lei_ti_rifa.gd

const SCATTI := preload("res://tests/scatti_lei_ti_rifa.gd")
var _ok := 0
var _ko := 0
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _oblo(x: float) -> ObloLei:
	var o := ObloLei.new()
	o.name = LeiTiRifa.OBLO
	o.posa = "sbircia"
	o.vicino = 0.9
	o.position = Vector3(x, 1.5, 0)
	o.zona = AABB(Vector3(x - 6, -1, 0), Vector3(12, 4, 12))
	var su := Node3D.new()
	add_child(su)
	su.add_child(o)
	p.teleport(Vector3(x, 0, 5), PI)
	await _f(30)
	return o


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	LeiTiRifa.acceso = true
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(200, 0.2, 60)
	suolo.add_child(cs)
	add_child(suolo)
	suolo.position.y = -0.1
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await _f(10)
	RegistroGesti.azzera()
	var o := await _oblo(0.0)
	check((o.get_node(^"LeiTiRifa") as LeiTiRifa).fase == LeiTiRifa.Fase.ASPETTA and o.lei.posa == "sbircia", "chi non si è mosso vede l'oblò di prima")
	RegistroGesti.clip.append(SCATTI.clip_finta())
	o = await _oblo(30.0)
	var s := o.get_node(^"LeiTiRifa") as LeiTiRifa
	check(s.fase == LeiTiRifa.Fase.DI_SPALLE, "si è messa di spalle mentre non la guardavi")
	var verso_te := func() -> float: return o.lei.lei.global_basis.z.normalized().dot(o.normale())
	check(verso_te.call() < -0.5, "di spalle davvero (%.2f)" % verso_te.call())
	p.teleport(Vector3(30.1, 0, 1.6), 0.0)
	p.look_at_point(Vector3(30, 1.5, 0))
	await _f(60)
	check(s.fase == LeiTiRifa.Fase.RIFA, "la guardi: comincia")
	var peggio := -1.0
	var t := 0
	while s.fase == LeiTiRifa.Fase.RIFA and t < 900:
		await get_tree().process_frame
		t += 1
		if s._im.peso > 0.02:
			peggio = maxf(peggio, verso_te.call())
	check(peggio < -0.5, "finché rifà i tuoi secondi resta di spalle (%.2f)" % peggio)
	while s.fase != LeiTiRifa.Fase.COPIA and t < 1200:
		await get_tree().process_frame
		t += 1
	check(s.fase == LeiTiRifa.Fase.COPIA and verso_te.call() > 0.95, "poi si volta e ti sta di fronte")
	await _f(40)
	# dal vivo: giro lo sguardo e lei lo fa mezzo secondo dopo, allo specchio
	var base := p.yaw
	for i in 12:
		p.set_look(base + 0.4 * (i + 1) / 12.0, 0.0)
		await _f(1)
	await _f(8)
	var subito := absf(s._im._y)
	await _f(24)
	var dopo := s._im._y
	check(subito < 0.08 and absf(dopo) > 0.25, "ti copia mezzo secondo dopo (%.2f, poi %.2f)" % [subito, dopo])
	var lontano: float = (o.lei.lei.global_transform * Vector3.ZERO - o.centro_vetro()).dot(-o.normale())
	p.look_at_point(Vector3(30, 1.5, 0))
	var spari := [0]
	s._im.spruzzo.connect(func(si: bool) -> void: spari[0] += int(si))
	t = 0
	while s.fase == LeiTiRifa.Fase.COPIA and t < 900:
		await get_tree().process_frame
		t += 1
	var prima: int = spari[0]
	while s.fase == LeiTiRifa.Fase.PRIMA and t < 1200:
		await get_tree().process_frame
		t += 1
	check(prima == 0 and spari[0] == 2, "stai fermo, e lo fa prima lei, una volta sola (%d colpi; a %.2f m dal vetro)" % [spari[0], lontano])
	while s.fase != LeiTiRifa.Fase.AL_VETRO and t < 1600:
		await get_tree().process_frame
		t += 1
	check(s.fase == LeiTiRifa.Fase.AL_VETRO and verso_te.call() > 0.99 and o.lei.lei.transform.is_equal_approx(Transform3D.IDENTITY), "poi viene al vetro e ti guarda")
	p.set_look(PI, 0.0)
	await _f(260)
	check(s.fase == LeiTiRifa.Fase.FINITA and (o.lei == null or o.lei.posa == ""), "ti volti: non c'è più")
	check(bool(s.save_state().finita), "e non si ripete")

	# «Continua» e la ripartenza dopo una morte: l'oblò è già nella scena quando nasce il giocatore, e lo stato torna
	var stato := s.save_state()
	p.free()
	var tutto := Node3D.new()
	var o2 := ObloLei.new()
	o2.name = LeiTiRifa.OBLO
	o2.posa = "sbircia"
	tutto.add_child(o2)
	tutto.add_child(load("res://scenes/player/player.tscn").instantiate())
	add_child(tutto)
	var s2 := o2.get_node_or_null(^"LeiTiRifa") as LeiTiRifa
	check(s2 != null and s2.is_in_group(&"persist"), "con «Continua» e dopo una morte c'è, da subito")
	s2.load_state(stato)
	check(s2.fase == LeiTiRifa.Fase.FINITA, "se l'avevi già vista, non si ripete")
	var o3 := ObloLei.new()
	o3.name = "ObloFiume"
	tutto.add_child(o3)
	check(o3.get_node_or_null(^"LeiTiRifa") == null, "gli altri oblò restano com'erano")
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
