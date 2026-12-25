extends Node
## Le docce che suonano, lo specchio, il regalo, la vaschetta, la saracinesca (docs/visione/reparti/interni.md, 6-10), senza schermo.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/interni/test_docce_note.gd

var level: Node3D
var p: Player
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, t: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", t)
	else:
		_no += 1
		printerr("  FALLITO ", t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	RollioInterni.fermo = 0.0
	# (le parti spente di serie si accendono qui)
	var scena := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate()
	for k in [&"regalo_attivo", &"vaschetta_muore", &"serranda_cade"]:
		scena.set(k, true)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _frames(5)
	level = get_tree().current_scene as Node3D
	p = GameState.player
	await _docce()
	await _specchio()
	await _regalo()
	await _vaschetta()
	await _serranda()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


func _docce() -> void:
	print("Cinque docce, cinque note")
	var d := level.get_node_or_null(^"DocceNote") as DocceNote
	check(d != null, "ci sono")
	if d == null:
		return
	var chiusi: Array[int] = []
	var note: Array = []
	var t := [0.0]
	d.rubinetto_chiuso.connect(func(k: int) -> void: chiusi.append(k))
	d.nota.connect(func(i: int, n: StringName, _q: float) -> void: note.append([i, n, t[0]]))
	p.teleport(Vector3(1.5, 0, -11.95), -PI / 2.0, 0.0)
	await _frames(10)
	check(d.stato == DocceNote.Stato.SCORRONO, "dalla biancheria si sentono scorrere")
	p.teleport(Vector3(4.0, 0, -12.1), -PI / 2.0, 0.0)
	for i in 60 * 32:
		await get_tree().physics_frame
		t[0] += 1.0 / 60.0
	check(chiusi == [4, 3, 2, 1, 0], "i rubinetti si chiudono uno per volta, verso di te (%s)" % [chiusi])
	check(note.size() >= 12, "le gocce suonano (%d note)" % note.size())
	if note.size() >= 12:
		var nomi: Array = note.slice(0, 6).map(func(n: Array) -> StringName: return n[1])
		check(nomi == [&"mi", &"sol", &"do", &"si", &"la", &"stonata"], "mi sol do si la, e l'ultima stona (%s)" % [nomi])
		var peggio := 0.0
		for i in 6:
			peggio = maxf(peggio, absf(float(note[i][2]) - float(note[0][2]) - float(DocceNote.SPARTITO[i][0])))
		check(peggio < 0.035, "a tempo di spartito (al più %.0f ms)" % (peggio * 1000.0))
		check(absf(float(note[6][2]) - float(note[0][2]) - DocceNote.BATTUTA) < 0.04, "poi una battuta di silenzio e da capo")
	# tutti i suoni ci sono
	var mancano: Array = DocceNote.SPARTITO.filter(func(n: Array) -> bool: return Audio.stream_di(StringName("goccia_" + n[2])) == null)
	check(mancano.is_empty(), "i sei campioni intonati ci sono")
	var a := d.get_node(^"PrendiPaperella") as Interactable
	note.clear()
	a.interact(p)
	await _frames(60 * 7)
	check(note.size() >= 6 and note[0][1] == &"mi" and note[5][1] == &"stonata", "presa la paperella ricominciano da capo, e stonano ancora")
	# si va via e si torna: le docce non ripartono, le gocce sì
	p.teleport(Vector3(-0.95, 0, -2.0), 0.0, 0.0)
	await _frames(20)
	check(d.stato == DocceNote.Stato.FERMA, "lontano tacciono")


func _specchio() -> void:
	print("Lo specchio")
	var s := level.get_node_or_null(^"Specchio") as SpecchioAppannato
	check(s != null, "c'è")
	if s == null:
		return
	p.teleport(Vector3(8.6, 0, -4.05), PI, 0.0)
	await _frames(5)
	p.look_at_point(s.global_position)
	await _frames(4)
	check(p.interactor.current == s, "il raggio trova lo specchio")
	s.interact(p)
	await _frames(30)
	check(not s.si_sono_girati, "finché guardi stanno di schiena")
	p.set_look(0.0, 0.0)
	await _frames(30)
	check(s.si_sono_girati, "ti volti, e si girano")


func _regalo() -> void:
	print("Il regalo")
	var r := level.get_node_or_null(^"Regalo") as RegaloZaino
	check(r != null and not r.aperto, "c'è, incartato")
	if r == null:
		return
	var zaino := level.get_node(^"Zaino") as Node3D
	check(not zaino.visible, "lo zaino è sotto il telo")
	p.teleport(Vector3(13.55, 0, -8.43), -PI / 2.0, 0.0)
	p.look_at_point(r.global_position)
	await _frames(4)
	check(p.interactor.current == r, "il primo gesto trova il fiocco (%s)" % p.interactor.current)
	Input.action_press(&"interact")
	await _frames(2)
	Input.action_release(&"interact")
	await _frames(90)
	check(r.aperto and zaino.visible and not p.water_pack.equipped, "il telo è caduto e la pompa è lì")
	p.look_at_point(zaino.global_position + Vector3(0, 0.35, 0))
	await _frames(4)
	Input.action_press(&"interact")
	await _frames(2)
	Input.action_release(&"interact")
	await _frames(4)
	check(p.water_pack.equipped, "il secondo gesto la prende")


func _vaschetta() -> void:
	print("La vaschetta è l'unica luce")
	var v := level.get_node_or_null(^"VaschettaLuce") as VaschettaLuce
	check(v != null and not v.spenta, "al primo passaggio la lampada è accesa")
	if v == null:
		return
	p.teleport(Vector3(9.7, 0, -11.7), 0.0, 0.0)
	await _frames(60)
	check(v.spenta, "con la pompa in spalla la lampada muore")
	var m := level.get_node_or_null(^"MedusinaVaschetta") as Medusine
	check(m != null and m.in_acqua() == 1, "nell'acqua resta una medusina accesa")
	p.water_pack.set_tank_amount(0.0)
	for i in 8:
		if m == null or m.in_acqua() == 0:
			break
		p.look_at_point((m.posizioni()[0]) if m.in_acqua() > 0 else Vector3(9.7, -0.1, -13.2))
		Input.action_press(&"suck")
		await _frames(50)
		Input.action_release(&"suck")
	check(m != null and m.in_acqua() == 0, "si aspira, e la luce lascia l'acqua")


func _serranda() -> void:
	print("Le dita sotto la saracinesca")
	var s := level.get_node(^"Meccanismi/Saracinesca") as Saracinesca
	var turbina := level.get_node(^"Meccanismi/TurbinaSaracinesca") as Turbine
	p.teleport(Vector3(9.7, 0, -19.0), 0.0, 0.0)
	var t := 0.0
	turbina.set_physics_process(false)
	while s.fase == Saracinesca.Fase.SALE and t < 12.0:
		turbina.powered = true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	check(s.fase != Saracinesca.Fase.SALE, "sale e si inceppa (%.1f s)" % t)
	turbina.powered = false
	await _frames(100)
	var alto: float = s.global_position.y + s.open_offset.y * float(s.call(&"_ease", s.open_amount))
	check(s.fase == Saracinesca.Fase.TENUTA and absf(alto - 1.15) < 0.02, "si ferma a %.2f m" % alto)
	var mani := level.find_child("mani_serranda", true, false) as Node3D
	check(mani != null and mani.visible, "sotto il bordo ci sono le dita")
	var via := {"z": -22.2}
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	p.set_look(0.0, 0.0)
	await _frames(60 * 3)
	Input.action_release(&"move_forward")
	Input.action_release(&"crouch")
	check(p.global_position.z < -21.4 or s.fase >= Saracinesca.Fase.CADE, "accovacciati si passa (z %.2f)" % p.global_position.z)
	p.teleport(Vector3(9.7, 0, via["z"]), 0.0, 0.0)
	await _frames(60)
	check(s.fase == Saracinesca.Fase.INCASTRATA, "con le Polaroid ancora di là resta incastrata a 1,15")
	for c in level.get_node(^"Polaroid").get_children():
		GameState.mark_removed(c)
	s.fase = Saracinesca.Fase.TENUTA
	await _frames(60)
	check(s.fase == Saracinesca.Fase.GIU and not s.is_open and s.open_amount < 0.01, "prese quelle, viene giù")
	check(not mani.visible, "e le dita non ci sono più")
	var st := s.save_state()
	s.load_state(st)
	check(s.fase == Saracinesca.Fase.GIU, "si salva chiusa")
