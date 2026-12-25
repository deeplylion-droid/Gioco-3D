extends Node
## Le mani del giocatore, senza schermo: il polso arriva dove deve, le ossa restano lunghe uguali, la lancia torna in mira
## in tempo, il guanto resta sull'impugnatura, il segno sta nei suoi limiti.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_mani.gd

var _ko := 0
var _ok := 0


func _ready() -> void:
	_run.call_deferred()


func _check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
		printerr("KO  ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var stanza := Node3D.new()
	get_tree().root.add_child(stanza)
	var suolo := StaticBody3D.new()
	suolo.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(40, 1, 40)
	suolo.add_child(cs)
	suolo.position.y = -0.5
	stanza.add_child(suolo)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	stanza.add_child(p)
	await _passi(5)
	var c := Corpo.di(p)
	_check(c != null, "il corpo c'è")
	if c == null:
		get_tree().quit(1)
		return
	_braccio(c)
	await _lancia(p, c)
	await _guide(p, c)
	await _segno(c)
	_pose()
	print("test_mani: ", _ok, " ok, ", _ko, " ko")
	get_tree().quit(1 if _ko else 0)


## 400 bersagli a caso: errore del polso sotto 1 mm, ossa sempre della loro lunghezza, niente numeri rotti.
func _braccio(c: Corpo) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in c.braccia:
		var peggio := 0.0
		var ossa := 0.0
		var corti := 0
		for i in 200:
			var o := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.6, 0.4), rng.randf_range(-0.9, 0.0))
			b.polso = Transform3D(Basis(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(-1.2, 1.2)), o)
			b.passo(0.016)
			var s := b.skel
			var m := s.get_bone_global_pose(b.osso(&"mano"))
			# (troppo lontano: la mano si ferma prima, e la spalla resta fuori dalla vista)
			if b.corto:
				corti += 1
				_check(not b._si_vede(b.spalla_vera), "braccio corto: la spalla non si vede")
			else:
				peggio = maxf(peggio, m.origin.distance_to(o))
			var g := s.get_bone_global_pose(b.osso(&"avambraccio")).origin
			var q := s.get_bone_global_pose(b.osso(&"braccio")).origin
			ossa = maxf(ossa, maxf(absf(g.distance_to(q) - BraccioMano.L_BRACCIO), absf(m.origin.distance_to(g) - BraccioMano.L_AVAMBRACCIO)))
			if not m.is_finite():
				peggio = INF
		_check(corti < 110, "bersagli dove il braccio non arriva: %d su 200" % corti)
		_check(peggio < 0.001, "polso %s: errore %.2f mm" % ["sinistro" if b.sinistra else "destro", peggio * 1000.0])
		_check(ossa < 0.0015, "ossa %s: si allungano di %.2f mm" % ["sinistre" if b.sinistra else "destre", ossa * 1000.0])


func _lancia(p: Player, c: Corpo) -> void:
	var pack := p.water_pack
	pack.set_equipped(true, false)
	pack.set_tank_amount(20.0)
	c.lancia(Corpo.Lancia.MIRA)
	await _passi(120)
	var mira := pack.view_model.transform
	# a schermo la lancia in mira è quella di sempre: stessa direzione dall'occhio per la punta
	var attesa: Vector3 = pack.get(&"_vm_base")
	_check(mira.origin.normalized().angle_to(attesa.normalized()) < deg_to_rad(1.6), "in mira la punta si vede dov'era (%.2f gradi)" % rad_to_deg(mira.origin.normalized().angle_to(attesa.normalized())))
	for s in [Corpo.Lancia.RIPOSO, Corpo.Lancia.CORSA, Corpo.Lancia.UNA_MANO, Corpo.Lancia.APPESA]:
		c.lancia(s)
		await _passi(90)
		var via := pack.view_model.transform
		_check(via.origin.distance_to(mira.origin) > 0.05, "la posizione %d è diversa dalla mira" % s)
		if s != Corpo.Lancia.APPESA:
			var polso := c.braccia[Corpo.DESTRA].polso.origin
			var imp := via * PoseMani.base_oggetto(&"lancia").origin
			_check(polso.distance_to(imp) < 0.001, "il guanto resta sull'impugnatura (posizione %d: %.1f mm)" % [s, polso.distance_to(imp) * 1000.0])
	# dal riposo, col grilletto premuto: in mira entro 0,1 s
	c.lancia(Corpo.Lancia.RIPOSO)
	await _passi(60)
	c.lancia(Corpo.Lancia.AUTO)
	Input.action_press(&"spray")
	var t := 0.0
	while t < 0.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		if c._peso[Corpo.Lancia.MIRA] >= 1.0:
			break
	Input.action_release(&"spray")
	_check(t <= 0.115, "dal riposo alla mira in %.3f s" % t)
	# i venti litri si sentono: la molla piena è più lenta della vuota
	await _passi(3)
	var pieno := c._molla.hz
	pack.set_tank_amount(0.0)
	await _passi(3)
	_check(c._molla.hz > pieno + 0.8, "vuota è più svelta che piena")


func _guide(p: Player, c: Corpo) -> void:
	var g := c.mano(Corpo.SINISTRA)
	var n := Node3D.new()
	p.get_parent().add_child(n)
	n.global_transform = Transform3D(Corpo.base_mano(Vector3.UP, Vector3.BACK), p.get_eye_position() + Vector3(-0.1, -0.15, -0.5))
	var arrivi := [0]
	g.arrivata.connect(func() -> void: arrivi[0] += 1)
	g.vai(n, &"aperta", 0.3)
	_check(not g.libera(), "la mano è impegnata")
	await _passi(40)
	var mondo := c.global_transform * g.braccio.polso
	_check(arrivi[0] == 1, "arriva una volta sola")
	_check(mondo.origin.distance_to(n.global_position) < 0.001, "e sta sul nodo")
	n.global_position += Vector3(0.05, 0.02, 0.0)
	await _passi(2)
	mondo = c.global_transform * g.braccio.polso
	_check(mondo.origin.distance_to(n.global_position) < 0.001, "lo segue se si muove")
	n.queue_free()
	await _passi(3)
	g.lascia(0.2)
	await _passi(30)
	_check(g.libera(), "e poi è libera")


func _segno(c: Corpo) -> void:
	c.segno_vai(5.0, 0.05)
	await _passi(40)
	_check(c.segno_forza() <= 1.2, "il segno non passa 1,2")
	c.segno_riposo()
	await _passi(240)
	_check(absf(c.segno_forza() - Corpo.SEGNO_RIPOSO) < 0.01, "a riposo dorme (%.3f)" % c.segno_forza())


func _pose() -> void:
	for k in PoseMani.POSE:
		var q := PoseMani.posa(k)
		_check(q.size() == PoseMani.NUMERI, "posa %s: 21 numeri" % k)
		# anatomia: nessuna falange piegata all'indietro o oltre il possibile
		for d in 4:
			var i := 5 + d * 4
			_check(q[i] > -25.0 and q[i] < 95.0 and q[i + 2] >= 0.0 and q[i + 2] < 112.0 and q[i + 3] >= -2.0 and q[i + 3] < 80.0, "posa %s: dito %d possibile" % [k, d])
