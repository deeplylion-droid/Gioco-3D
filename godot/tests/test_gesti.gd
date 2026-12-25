extends Node
## I gesti delle mani, senza schermo: interact() parte una volta sola e al contatto, un gesto interrotto non lascia tracce,
## la foto si guarda in mano e si abbassa, con i gesti spenti tutto è subito come prima.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_gesti.gd

var _ko := 0
var _ok := 0
var p: Player
var c: Corpo
var stanza: Node3D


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


func _scatola(dim: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = dim
	b.add_child(cs)
	stanza.add_child(b)
	b.position = pos


func _oggetto(o: Interactable, pos: Vector3, lato := 0.2) -> Interactable:
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3.ONE * lato
	o.add_child(cs)
	stanza.add_child(o)
	o.position = pos
	return o


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GestiMani.forza_nei_test = true
	stanza = Node3D.new()
	get_tree().root.add_child(stanza)
	_scatola(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	stanza.add_child(p)
	await _passi(6)
	c = Corpo.di(p)
	await _contatto()
	await _interrotto()
	await _spenti()
	await _da_terra()
	await _maniglione()
	await _muro()
	await _scala()
	print("test_gesti: ", _ok, " ok, ", _ko, " ko")
	get_tree().quit(1 if _ko else 0)


func _davanti(o: Interactable, da: Vector3) -> void:
	p.teleport(da)
	await _passi(2)
	p.look_at_point(o.global_position)
	await _passi(4)


func _premi() -> void:
	Input.action_press(&"interact")
	await get_tree().physics_frame
	await get_tree().process_frame
	Input.action_release(&"interact")


func _contatto() -> void:
	var volte := [0]
	var o := _oggetto(Interactable.new(), Vector3(0, 1.3, -1.4))
	o.interacted.connect(func(_b: Node) -> void: volte[0] += 1)
	await _davanti(o, Vector3.ZERO)
	_check(p.interactor.current == o, "l'oggetto si vede")
	await _premi()
	_check(volte[0] == 0 and c.gesti.in_corso, "premuto E parte la mano, non la cosa")
	var t := 0.0
	while volte[0] == 0 and t < 1.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_check(t > 0.12 and t < 0.40, "la cosa succede al contatto (%.2f s)" % t)
	var punta := c.global_transform * c.braccia[Corpo.SINISTRA].polso.origin
	_check(punta.distance_to(o.global_position) < 0.32, "e la mano è lì (%.2f m)" % punta.distance_to(o.global_position))
	await _passi(90)
	_check(volte[0] == 1, "una volta sola")
	_check(not c.gesti.in_corso and c.mano(Corpo.SINISTRA).libera(), "poi la mano è libera")
	_check(p.global_position.distance_to(Vector3.ZERO) < 1.0, "il passo è mezzo passo")
	o.queue_free()
	await _passi(2)


func _interrotto() -> void:
	var volte := [0]
	var o := _oggetto(Interactable.new(), Vector3(0, 1.3, -1.4))
	o.interacted.connect(func(_b: Node) -> void: volte[0] += 1)
	await _davanti(o, Vector3.ZERO)
	await _premi()
	Input.action_press(&"move_back")
	await _passi(6)
	Input.action_release(&"move_back")
	await _passi(60)
	_check(volte[0] == 0, "interrotto prima del contatto: non è successo niente")
	_check(not c.gesti.in_corso and c.mano(Corpo.SINISTRA).libera() and c.camera_corpo.china == 0.0, "e non lascia tracce")
	# sparito mentre la mano arriva
	await _davanti(o, Vector3.ZERO)
	await _premi()
	o.queue_free()
	await _passi(60)
	_check(not c.gesti.in_corso, "se l'oggetto sparisce il gesto finisce")


func _spenti() -> void:
	GestiMani.attivi = false
	var volte := [0]
	var o := _oggetto(Interactable.new(), Vector3(0, 1.3, -1.4))
	o.interacted.connect(func(_b: Node) -> void: volte[0] += 1)
	await _davanti(o, Vector3.ZERO)
	await _premi()
	await get_tree().process_frame
	_check(volte[0] == 1, "coi gesti spenti è subito")
	GestiMani.attivi = true
	o.queue_free()
	await _passi(2)


func _da_terra() -> void:
	c.gesti._volte.clear()
	var k := Pickup.new()
	k.item_id = &"prova_mano"
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = Vector3(0.1, 0.02, 0.06)
	k.add_child(m)
	_oggetto(k, Vector3(0, 0.1, -0.9))
	await _davanti(k, Vector3.ZERO)
	await _premi()
	_check(c.camera_corpo.china > 0.3, "per terra ci si china (%.2f m)" % c.camera_corpo.china)
	await _passi(40)
	_check(p.has_item(&"prova_mano"), "raccolto")
	_check(c.gesti._in_mano != null, "e resta in mano per un attimo")
	await _passi(120)
	_check(c.gesti._in_mano == null and not is_instance_valid(k), "poi se ne va")
	_check(absf(p.camera.position.y) < 0.03, "e ci si è rialzati (%.3f)" % p.camera.position.y)


func _maniglione() -> void:
	c.gesti._volte.clear()
	var o := Interactable.new()
	o.gesto = &"maniglione"
	_oggetto(o, Vector3(0, 1.1, -1.2), 0.3)
	await _davanti(o, Vector3.ZERO)
	await _premi()
	await _passi(28)
	_check(not c.mano(Corpo.DESTRA).libera() and not c.mano(Corpo.SINISTRA).libera(), "il maniglione vuole due mani")
	_check(c.stato_lancia == Corpo.Lancia.APPESA, "e la lancia si appende")
	await _passi(120)
	_check(c.mano(Corpo.DESTRA).libera() and c.stato_lancia != Corpo.Lancia.APPESA, "poi la riprende")
	o.queue_free()
	await _passi(2)


## Vicino a un muro, piano: la mano ci si appoggia e non ci entra mai.
func _muro() -> void:
	_scatola(Vector3(0.2, 3, 20), Vector3(9.4, 1.5, 0))
	await _passi(3)
	p.teleport(Vector3(10.0, 0, 6), 0.0, 0.0)
	c._fermo = 5.0
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	var appoggi := 0
	var peggio := 1.0
	var attaccata := false
	var staccata := 0.0
	for i in 260:
		await get_tree().process_frame
		var s: ManiStrada = c.strada
		if s._attaccata and not attaccata:
			appoggi += 1
		attaccata = s._attaccata
		if attaccata and c.mano(Corpo.SINISTRA).quanto >= 1.0:
			var vicina := 1.0
			for k in 5:
				var qui := (c.global_transform * c.braccia[Corpo.SINISTRA].punta(k)).x - 9.5
				peggio = minf(peggio, qui)
				vicina = minf(vicina, qui)
			staccata = maxf(staccata, vicina)
	Input.action_release(&"move_forward")
	Input.action_release(&"crouch")
	_check(appoggi >= 1 and appoggi <= 4, "la mano si appoggia al muro, e non saltella (%d volte in 4,3 s)" % appoggi)
	_check(staccata < 0.03, "e lo tocca davvero (%.1f mm)" % (staccata * 1000.0))
	_check(peggio > -0.006, "e le dita non ci entrano (%.1f mm)" % (peggio * 1000.0))


## Sulla scala: le mani stanno sui pioli (il palmo entro 1 cm), una tiene sempre, mai tutte e due sullo stesso.
func _scala() -> void:
	var l := Ladder.new()
	l.height = 5.0
	stanza.add_child(l)
	l.position = Vector3(-10, 0, 0)
	await _passi(3)
	p.teleport(Vector3(-10, 0, 0.75), 0.0, 0.0)
	await _passi(3)
	Input.action_press(&"move_forward")
	var prese := {}
	var peggio := 0.0
	var tiene := true
	for i in 90:
		await get_tree().process_frame
		if not p.is_on_ladder():
			continue
		var s: ManiScala = c.scala
		prese[s._piolo.duplicate()] = true
		if s._piolo[0] == s._piolo[1] and s._piolo[0] >= 0:
			tiene = false
		if prese.size() > 3 and c.mano(0).quanto < 0.85 and c.mano(1).quanto < 0.85:
			tiene = false
		for lato in 2:
			if c.mano(lato).quanto >= 1.0 and s._piolo[lato] >= 0:
				var q := c.global_transform * (c.braccia[lato].polso * Vector3(0.0, -0.030, -0.086))
				var piolo := l.global_transform * Vector3(0.0, s._quota(s._piolo[lato]), ManiScala.Z_PIOLO)
				peggio = maxf(peggio, Vector2(q.y - piolo.y, q.z - piolo.z).length())
	Input.action_release(&"move_forward")
	_check(prese.size() >= 4, "le mani salgono (%d prese)" % prese.size())
	_check(tiene, "una mano tiene sempre")
	_check(peggio < 0.01, "stanno sui pioli (%.1f mm)" % (peggio * 1000.0))
	_check(c.stato_lancia == Corpo.Lancia.APPESA, "e la lancia è appesa")
