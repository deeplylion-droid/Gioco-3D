extends Node
## Test dei pezzi dei bambini e dello squalo per le zone della 0.8.0 (scripts/creature/zone/):
## 1. nessuno è nel gruppo «bambini» (lei non viene fermata) e ogni animazione esiste; 2. la catena passa nel pugno; 3. la platea si ferma con la musica e
## si volta solo se non la guardi; 4. nella parete nessuna testa si muove dentro l'inquadratura; lui
## prima è uguale agli altri, poi ha gli occhi spenti, col getto li chiude, si trova guardandolo in faccia, e se te ne vai se ne va; 5. il ladro arriva in
## fondo alla strada con la tessera e non sparisce mai in vista; 6. l'appello: sette e una, per tre secondi; 7. il bagnino di spalle non si volta, non attacca,
## lascia il passaggio, e se ne va solo se non lo si vede.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_presenze_zone.gd

var _ok := 0
var _ko := 0
var scena: Node3D
var cam: Camera3D


func check(c: bool, che: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", che)
	else:
		_ko += 1
		printerr("  FALLITO ", che)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _occhi(da: Vector3, a: Vector3) -> void:
	cam.look_at_from_position(da, a, Vector3.UP)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	scena = Node3D.new()
	cam = Camera3D.new()
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	await _frames(2)

	print("1. Le presenze")
	for v: Array in [[&"cubo", &"manovella"], [&"cubo", &"tira_catena"], [&"cubo", &"catena_rotta"], [&"rosso", &"seduto_dondola"], [&"blu", &"manovella"],
			[&"agnellino", &"seduto"], [&"agnellino", &"corre_stretto"]]:
		var b := Presenze.crea(scena, v[0], v[1])
		await _frames(2)
		check(b._player_anim[0].current_animation == v[1] and not b.is_in_group(&"bambini"), "%s: %s, e lei può venire" % v)
		b.queue_free()
	var o := Presenze.agnellino_con_ombra(scena)
	await _frames(2)
	check((o.get_node(^"Calmo") as Node3D).visible and (o.get_node(^"Rivelato") as Node3D).visible and not o.e_rivelato, "l'agnellino con l'ombra dell'altro")
	o.queue_free()

	print("2. La catena")
	var c := BambinoCatena.new()
	scena.add_child(c)
	var storto := 0.0
	var su := [INF, -INF]
	await _frames(2)
	for i in 150:
		await get_tree().process_frame
		var m := c.to_local(Presenze.mano(c.bambino))
		storto = maxf(storto, Vector2(m.x, m.z).distance_to(Vector2(c._maglie.position.x, c._maglie.position.z)))
		su = [minf(su[0], c._maglie.position.y), maxf(su[1], c._maglie.position.y)]
	check(storto < 0.09 and su[1] - su[0] > 0.06, "passa nel pugno (al più a %.0f mm dal polso) e scorre di %.0f cm" % [storto * 1000.0, (su[1] - su[0]) * 100.0])
	c.rotta()
	await _frames(10)
	check(c.bambino._player_anim[0].current_animation == &"catena_rotta", "poi è in piedi con la catena in mano")
	c.queue_free()

	print("3. La platea")
	var pl := PubblicoVero.new()
	scena.add_child(pl)
	pl.metti([Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), Transform3D(Basis.IDENTITY, Vector3(1, 0, 0)), Transform3D(Basis.IDENTITY, Vector3(2, 0, 0)), Transform3D(Basis.IDENTITY, Vector3(3, 0, 0))])
	_occhi(Vector3(1.5, 1.2, 5), Vector3(1.5, 0.4, 0))
	pl.musica(true)
	await _frames(20)
	var t0 := pl.quattro[0]._player_anim[0].current_animation_position
	pl.musica(false)
	await _frames(20)
	var t1 := pl.quattro[0]._player_anim[0].current_animation_position
	await _frames(20)
	check(t0 > 0.1 and is_equal_approx(t1, pl.quattro[0]._player_anim[0].current_animation_position), "ferma la musica, fermi tutti")
	check(pl.quattro[2]._fisso == Vector3.INF, "finché li guardi non si voltano")
	_occhi(Vector3(1.5, 1.2, 5), Vector3(1.5, 1.2, 12))
	await _frames(3)
	check(pl.quattro.all(func(b: Bambino) -> bool: return b._fisso != Vector3.INF), "girato di là, si sono voltati tutti e quattro")
	pl.queue_free()

	print("4. La parete")
	var pa := ParetePeluche.new()
	pa.lui = Vector2i(9, 1)
	pa.buco = Rect2i(8, 0, 3, 3)
	scena.add_child(pa)
	var in_vista := {"n": 0}
	_occhi(Vector3(4.9, 1.6, 5.5), Vector3(4.9, 1.5, 0))
	await _frames(30)
	var prima := pa.peluche.map(func(q: Array) -> float: return q[1])
	for i in 60:
		_occhi(Vector3(4.9 + 0.02 * i, 1.6, 5.5), Vector3(4.9 + 0.01 * i, 1.5, 0))
		await get_tree().process_frame
		for k in pa.peluche.size():
			var q: Array = pa.peluche[k]
			if not is_equal_approx(q[1], prima[k]):
				if Vista.scatola_inquadrata(cam, pa._scatola(q[0]), 0.0):
					in_vista.n += 1
				prima[k] = q[1]
	check(in_vista.n == 0, "nessuna testa si muove dentro l'inquadratura")
	_occhi(Vector3(6.5, 1.6, 5.5), Vector3(6.5, 1.6, 12))
	await _frames(20)
	var storti := 0
	for q: Array in pa.peluche:
		var v := pa.to_local(cam.global_position) - (q[0] as Vector3 + Vector3(0, 0.5, 0))
		storti += 1 if absf(wrapf(atan2(v.x, v.z) - q[5] - q[1], -PI, PI)) > 0.08 else 0
	check(pa.peluche.size() == pa.colonne * pa.file and storti == 0, "girato di là, %d guardano te" % (pa.peluche.size() - storti))
	check(not pa.spento and not pa.bambino.visible, "da lontano ha gli occhi accesi come gli altri")
	var testa := pa.to_global(pa.posto(9, 1)) + Vector3.UP * 0.5
	_occhi(testa + Vector3(0.2, 0.3, 1.2), testa)
	await _frames(120)
	check(not pa.spento and not pa.preso, "la prima volta, anche da vicino, è uguale agli altri")
	var fatti := {"trovato": false, "scappato": false, "aperto": []}
	pa.trovato.connect(func() -> void: fatti.trovato = true)
	pa.scappato.connect(func() -> void: fatti.scappato = true)
	pa.aperto.connect(func(solo: bool) -> void: fatti.aperto.append(solo))
	_occhi(testa + Vector3(0.2, 0.3, 1.2), testa + Vector3(0, 0, 9))
	await _frames(30)
	check(pa.spento and pa.bambino.visible, "ti volti, e i suoi sono spenti")
	_occhi(testa + Vector3(0.8, 0.3, 1.2), testa + Vector3(1.6, 0, 0))
	await _frames(80)
	check(not fatti.trovato, "guardandone un altro non succede niente")
	(pa.get_node(^"Lui") as WaterHitbox).water_hit.emit(0.1, testa, Vector3.FORWARD)
	await _frames(20)
	check(pa._chiude == 1.0 and not pa.preso, "col getto addosso chiude gli occhi, e non scappa")
	await _frames(180)
	check(pa._chiude == 0.0, "poi li riapre")
	check(pa.get_node_or_null(^"PelucheDavantiAlBuco") != null, "il buco è ancora chiuso")
	_occhi(testa + Vector3(0.2, 0.3, 1.2), testa)
	await _frames(75)
	check(fatti.trovato, "guardandolo in faccia per un secondo sì")
	await _frames(260)
	check(fatti.scappato and absf(pa.bambino.position.y) < 0.01, "respira, salta giù ed è a terra")
	await _frames(180)
	var giu := pa.peluche.filter(func(q: Array) -> bool: return q[3] < 0).size()
	check(giu == 9 and pa._cadono.is_empty() and pa.get_node_or_null(^"PelucheDavantiAlBuco") == null and fatti.aperto == [false], "cadono gli otto peluche del buco, e si passa")
	pa.free()

	print("4b. Se te ne vai")
	pa = ParetePeluche.new()
	pa.lui = Vector2i(9, 1)
	pa.buco = Rect2i(8, 0, 3, 3)
	scena.add_child(pa)
	fatti.aperto = []
	pa.aperto.connect(func(solo: bool) -> void: fatti.aperto.append(solo))
	_occhi(testa + Vector3(0, 0.3, 12), testa + Vector3(0, 0, 30))
	await _frames(120)
	check(not pa.preso, "chi non si è mai avvicinato lo lascia lì")
	_occhi(testa + Vector3(0, 0.3, 3), testa)
	await _frames(10)
	_occhi(testa + Vector3(0, 0.3, 9), testa + Vector3(0, 0, 30))
	await _frames(90)
	check(fatti.aperto == [true] and not pa.bambino.visible and pa._cadono.is_empty(), "visto da vicino e lasciato solo, se ne va: il buco è aperto e i peluche sono già a terra")
	pa.free()

	print("4c. Se lo fissi e basta")
	pa = ParetePeluche.new()
	pa.lui = Vector2i(9, 1)
	pa.buco = Rect2i(8, 0, 3, 3)
	scena.add_child(pa)
	_occhi(testa + Vector3(0.2, 0.3, 1.2), testa)
	await _frames(165)
	check(not pa.preso and not pa.spento, "per quasi tre secondi resta un peluche come gli altri")
	await _frames(25)
	check(pa.preso and pa.spento and pa.bambino.visible, "poi non resiste: gli occhi gli si spengono mentre lo guardi")
	await _frames(400)
	check(pa.get_node_or_null(^"PelucheDavantiAlBuco") == null, "e il buco si apre")
	pa.free()

	print("5. Il ladro")
	var l := LadroTessera.new()
	scena.add_child(l)
	var arr := {"si": false}
	l.arrivato.connect(func() -> void: arr.si = true)
	_occhi(Vector3(0, 1.6, 4), Vector3(0, 0.6, 0))
	l.ruba([Vector3(1, 0, -3), Vector3(-1, 0, -7)] as Array[Vector3])
	await _frames(20)
	check(l.tessera.is_visible_in_tree(), "ha la tessera in mano")
	await _frames(60 * 4)
	check(arr.si and l.global_position.distance_to(Vector3(-1, 0, -7)) < 0.2, "arriva in fondo alla strada")
	l.via()
	await _frames(30)
	check(is_instance_valid(l), "in vista non sparisce")
	_occhi(Vector3(0, 1.6, 4), Vector3(0, 1.6, 12))
	await _frames(3)
	check(not is_instance_valid(l), "girato di là non c'è più")

	print("6. L'appello")
	var q := QuadroAppello.new()
	scena.add_child(q)
	await _frames(2)
	check(q.find_children("LucinaRossa*", "", true, false).size() == 7 and q.find_children("LucinaVerde*", "", true, false).size() == 1, "sette rosse e una verde")
	q.corrente()
	await _frames(60)
	check(q._luci[7].emission_energy_multiplier > 0.5, "accese")
	await _frames(150)
	check(q._luci.all(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier == 0.0) and not q.e_acceso, "dopo tre secondi buio")
	q.queue_free()

	print("7. Il bagnino di spalle")
	var b := SqualoDiSpalle.new()
	scena.add_child(b)
	await _frames(3)
	var posa0 := b.squalo.squalo.global_transform
	_occhi(Vector3(0.2, 1.6, -9), Vector3(0, 1.2, 0))
	await _frames(300)
	check(b._t > 4.0, "da lontano respira")
	_occhi(Vector3(-1.4, 1.6, -1.2), Vector3(0, 1.4, 0))
	await _frames(300)
	var fermo := b._t
	await _frames(120)
	check(is_equal_approx(fermo, b._t) and b.fiato() > 0.85, "da vicino trattiene il fiato, con le branchie accese")
	var spazio := cam.get_world_3d().direct_space_state
	var fq := PhysicsShapeQueryParameters3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.40
	fq.shape = sf
	fq.transform = Transform3D(Basis.IDENTITY, Vector3(-(SqualoDiSpalle.RAGGIO + SqualoDiSpalle.VARCO * 0.5), 1.0, 0))
	check(spazio.intersect_shape(fq).is_empty(), "di fianco ci si passa")
	(b.get_node(^"Pelle") as WaterHitbox).water_hit.emit(0.1, Vector3(0, 1, 0), Vector3.FORWARD)
	var t2 := b._t
	await _frames(120)
	check(b._t - t2 > 3.0 and b.squalo.squalo.global_transform.is_equal_approx(posa0), "bagnato respira più forte (%.1f s di fiato in 2 s), e non si muove" % (b._t - t2))
	_occhi(Vector3(-1.2, 1.6, 7), Vector3(0, 1.2, 0))
	await _frames(120)
	check(is_instance_valid(b) and b.squalo.squalo.global_transform.is_equal_approx(posa0) and b.squalo.stato == SqualoFiume.Stato.ASSENTE, "passato, e voltandosi è ancora lì: non si è mosso")
	_occhi(Vector3(-1.2, 1.6, 7), Vector3(-1.2, 1.6, 20))
	await _frames(90)
	check(not is_instance_valid(b), "poi, senza guardarlo, non c'è più")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
