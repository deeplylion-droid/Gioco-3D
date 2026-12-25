extends Node
## I gesti nuovi degli interni e la paura nelle mani (0.8.0), senza schermo: la cosa succede una volta sola, la mano la segue
## finché si muove, l'originale torna visibile, il volantino tiene due mani e le lascia, con «meno movimento» non trema niente.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/mani/test_gesti_interni.gd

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


func _cosa(dim: Vector3, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	(m.mesh as BoxMesh).size = dim
	stanza.add_child(m)
	m.position = pos
	return m


func _uso(gesto: StringName, su: Node3D, volte: Array) -> Interactable:
	var o := Interactable.new()
	o.gesto = gesto
	o.mano_su = su
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3.ONE * 0.3
	o.add_child(cs)
	stanza.add_child(o)
	o.global_position = su.global_position
	o.interacted.connect(func(_b: Node) -> void: volte[0] += 1)
	p.teleport(Vector3(0, 0.05, 0))
	await _passi(2)
	p.look_at_point(o.global_position)
	await _passi(4)
	Input.action_press(&"interact")
	await get_tree().physics_frame
	await get_tree().process_frame
	Input.action_release(&"interact")
	return o


func _polso(lato: int) -> Vector3:
	return (c.global_transform * c.braccia[lato].polso).origin


func _libera(cosa: String, sec := 4.0) -> void:
	var t := 0.0
	while (c.gesti.in_corso or not c.mano(Corpo.SINISTRA).libera()) and t < sec:
		await _passi(1)
		t += 1.0 / 60.0
	_check(not c.gesti.in_corso and c.mano(Corpo.SINISTRA).libera(), cosa + ": alla fine la mano torna giù")
	_check(c.gesti._in_mano == null, cosa + ": in mano non resta niente")
	await _passi(30)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GestiMani.forza_nei_test = true
	stanza = Node3D.new()
	get_tree().root.add_child(stanza)
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(40, 1, 40)
	b.add_child(cs)
	b.position.y = -0.5
	stanza.add_child(b)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	stanza.add_child(p)
	await _passi(6)
	c = Corpo.di(p)
	c.tempo_ozio = 9999.0
	await _semplici()
	await _nascosti()
	await _volantino()
	await _paura()
	await _orecchio()
	await _tradisce()
	await _corpo()
	print("test_gesti_interni: ", _ok, " ok, ", _ko, " ko")
	get_tree().quit(1 if _ko else 0)


func _semplici() -> void:
	for nome: StringName in [&"carta", &"maniglia", &"specchio", &"fiocco", &"telo"]:
		var m := _cosa(Vector3(0.12, 0.3, 0.03), Vector3(0, 1.45, -1.0))
		var volte := [0]
		var o := await _uso(nome, m, volte)
		_check(volte[0] == 0, "%s: non prima del contatto" % nome)
		var corto := false
		for i in 45:
			await _passi(1)
			if volte[0] == 1 and c.gesti.in_corso and c.braccia[Corpo.SINISTRA].corto:
				corto = true
		_check(not corto, "%s: il braccio ci arriva davvero" % nome)
		_check(volte[0] == 1, "%s: una volta sola, al contatto (%d)" % [nome, volte[0]])
		if nome == &"carta":
			var q := _polso(Corpo.SINISTRA)
			m.position.y -= 0.12
			await _passi(2)
			_check(q.y - _polso(Corpo.SINISTRA).y > 0.05, "carta: la mano scende con la striscia")
		await _libera(nome)
		o.queue_free()
		m.queue_free()


func _nascosti() -> void:
	var f := _cosa(Vector3(0.07, 0.026, 0.028), Vector3(0, 1.32, -0.8))
	var volte := [0]
	var o := await _uso(&"fischietto", f, volte)
	await _passi(26)
	_check(not f.visible and c.gesti._in_mano != null, "fischietto: è in mano, non più al suo posto")
	_check(volte[0] == 0, "fischietto: non suona prima di arrivare alla bocca")
	await _passi(24)
	_check(volte[0] == 1, "fischietto: suona una volta")
	await _libera("fischietto")
	_check(f.visible, "fischietto: è tornato al suo posto")
	o.queue_free()
	f.queue_free()
	var q := _cosa(Vector3(0.068, 0.078, 0.09), Vector3(0, 0.04, -0.8))
	volte = [0]
	o = await _uso(&"paperella", q, volte)
	o.interacted.connect(func(_b: Node) -> void: q.visible = false)
	await _passi(40)
	_check(volte[0] == 1 and c.gesti._in_mano != null, "paperella: presa, e resta in mano")
	await _libera("paperella")
	_check(not q.visible, "paperella: per terra non c'è più")
	o.queue_free()


func _volantino() -> void:
	for asse: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT]:
		var perno := Node3D.new()
		stanza.add_child(perno)
		perno.position = Vector3(0, 1.1, -0.95)
		if asse == Vector3.RIGHT:
			perno.rotation.y = -PI * 0.5
		var v := Node3D.new()
		perno.add_child(v)
		v.set_meta(&"asse", asse)
		v.set_meta(&"raggio", 0.17)
		var volte := [0]
		var o := await _uso(&"volantino", v, volte)
		o.interacted.connect(func(_b: Node) -> void:
			p.input_enabled = false
			var tw := v.create_tween()
			tw.tween_method(func(a: float) -> void: v.basis = Basis(asse, a), 0.0, TAU * 0.75, 1.5))
		await _passi(60)
		_check(volte[0] == 1, "volantino %s: gira quando le mani ci sono" % asse)
		var peggio := 0.0
		for i in 40:
			await _passi(1)
			for lato in 2:
				var d := c.global_transform * c.braccia[lato].polso
				peggio = maxf(peggio, absf((d * Vector3(0, -0.030, -0.086)).distance_to(v.global_position) - 0.17))
		_check(peggio < 0.02, "volantino %s: le due mani restano sulla corona (%.3f)" % [asse, peggio])
		p.input_enabled = true
		await _libera("volantino")
		_check(c.mano(Corpo.DESTRA).libera() and c.scala._ruota == 0, "volantino %s: anche la destra lascia" % asse)
		o.queue_free()
		perno.queue_free()


func _paura() -> void:
	_check(c.tremore() == 0.0, "paura: a riposo non trema niente")
	c.spavento(0.75, 2.0)
	await _passi(3)
	_check(c.tremore() > 0.6, "paura: dopo una presa le mani tremano")
	await _passi(130)
	_check(c.tremore() == 0.0, "paura: e poi passa")
	c.timore._canta = true
	c.timore._guarda = 99.0
	await _passi(60)
	_check(c.timore.stretta > 0.5, "paura: quando canta la mano stringe")
	c.timore._canta = false
	c.timore._guarda = 0.0
	await _passi(200)
	_check(c.timore.stretta == 0.0, "paura: quando smette, molla")
	c.timore.si_spegne()
	await _passi(12)
	_check(c.timore.cede() > 0.01, "paura: al buio la presa cede")
	await _passi(200)
	Preferenze.imposta(&"meno_movimento", true)
	c.spavento(1.0, 3.0)
	c.timore.si_spegne()
	await _passi(6)
	_check(c.tremore() == 0.0 and c.timore.cede() == 0.0, "paura: con «meno movimento» le mani stanno ferme")
	Preferenze.imposta(&"meno_movimento", false)


func _corpo() -> void:
	var o := CorpoOmbra.new()
	o.con_lancia = true
	stanza.add_child(o)
	for nome: StringName in [&"fermo", &"seduto", &"sdraiato", &"mira"]:
		o.posa(nome, 0.3, 1.0)
	_check(o.find_children("*", "GeometryInstance3D", true, false).all(func(g: GeometryInstance3D) -> bool:
		return g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY), "corpo: solo ombra, lancia compresa")
	o.segue = p
	o.posa(&"fermo")
	await _passi(3)
	var giu := o.mano_sinistra()
	o.tende = 1.0
	o.solleva = 0.3
	await _passi(70)
	_check(o.mano_sinistra().y > giu.y + 0.4, "corpo: la sinistra si tende (%.2f -> %.2f)" % [giu.y, o.mano_sinistra().y])
	o.queue_free()


func _orecchio() -> void:
	var storia := preload("res://scripts/game/stato_storia.gd")
	storia.mano_orecchio = false
	var t := c.timore
	var g := c.mano(Corpo.SINISTRA)
	Lei.set_process(false)
	for giro in 2:
		t._ascolta = 0.0
		for i in 480:
			t._canta = true
			t._guarda = 9.0
			Lei.vicinanza = 0.9
			await _passi(1)
			if i == 300:
				_check(g.libera(), "orecchio: non subito")
		if giro == 0:
			_check(not g.libera() and storia.mano_orecchio, "orecchio: dopo sette secondi di canto vicino la mano sale")
			_check(not c.braccia[Corpo.SINISTRA].corto, "orecchio: il braccio ci arriva")
		else:
			_check(g.libera(), "orecchio: una volta sola nella partita")
		t._canta = false
		await _passi(200)
		_check(g.libera(), "orecchio: poi torna giù")
	_check(bool(t.save_state()["orecchio"]), "orecchio: si salva")
	t._guarda = 0.0
	Lei.vicinanza = 0.0
	Lei.set_process(true)


func _tradisce() -> void:
	var t := c.tradisce
	var g := c.mano(Corpo.SINISTRA)
	Lei.set_process(false)
	t._avvisa_tra = 0.0
	t._armato = true
	Lei.vicinanza = 0.6
	await _passi(30)
	_check(t.fa == &"segno" and c.segno_forza() > 0.3, "corpo: il segno si accende prima che lei si veda (%s %.2f)" % [t.fa, c.segno_forza()])
	await _passi(160)
	_check(t.fa == &"" and g.libera(), "corpo: e la mano torna giù")
	_check(t._avvisa_tra > 30.0, "corpo: non lo rifà subito")
	Lei.vicinanza = 0.0
	t.scrolla()
	await _passi(30)
	_check(not g.libera(), "corpo: le dita scrollate")
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(14.0)
	Input.action_press(&"spray")
	await _passi(6)
	Input.action_release(&"spray")
	_check(t.fa == &"" and g.libera(), "corpo: sparando si salta")
	await _passi(60)
	p.water_pack.set_tank_amount(0.0)
	Input.action_press(&"spray")
	await _passi(3)
	Input.action_release(&"spray")
	_check(t._scuote >= 0.0, "corpo: a vuoto la destra scuote la lancia")
	await _passi(40)
	_check(t._scuote < 0.0 and t.scossa() == Vector3.ZERO, "corpo: una volta sola")
	Lei.set_process(true)
