extends Node
## Le cabine dietro la porta stagna e la stoffa (docs/visione/reparti/interni.md, interventi 4, 5 e sezione 4), senza schermo:
## - prima di aprire la porta stagna non c'è niente: né modello, né porte, né lampade;
## - la porta si apre col volantino e resta aperta; a piedi si va fino in biancheria, che è in fondo, e si torna nel corridoio;
## - le porte seguono il mare e nessuna va contro il rollio prima del secondo respiro; la storta si apre anche a chi corre;
## - gli scambi della stoffa: il mucchio e il cigno, la testa girata, la mano; mai mentre li si vede; si salvano;
## - una partita salvata con la porta aperta (anche della 0.8, dove il mare la richiudeva) le ritrova.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/interni/test_cabine.gd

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
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _frames(5)
	level = get_tree().current_scene as Node3D
	p = GameState.player
	_niente()
	await _stagna()
	_porte()
	await _strada()
	await _stoffa()
	await _ripresa()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


## Le lampade accese dentro la scatola delle cabine (tolta la punta del corridoio, che ci entra).
func _lampade() -> int:
	var n := 0
	for l in level.find_children("*", "Light3D", true, false):
		var q := level.to_local((l as Node3D).global_position)
		if (l as Light3D).is_visible_in_tree() and CabineARichiesta.DOVE.has_point(q) and (q.x < -0.1 or q.z < -2.7):
			n += 1
	return n


func _niente() -> void:
	print("Prima di aprire")
	var c := level.get_node_or_null(^"CabineARichiesta") as CabineARichiesta
	check(c != null and c.stato == CabineARichiesta.Stato.VIA, "le cabine non sono caricate")
	check(level.get_node_or_null(^"Ambienti/Cabine") == null and level.get_node_or_null(^"PorteMare") == null, "né modello né porte")
	check(_lampade() == 0, "né lampade (%d)" % _lampade())
	check(not ResourceLoader.has_cached(CabineARichiesta.SCENA), "il modello non è in memoria")


func _porte() -> void:
	print("Le porte seguono il mare")
	var vera := level.get_node_or_null(^"PorteMare") as PorteMare
	check(vera != null and vera.porte.size() == 6, "le sei porte ci sono")
	if vera == null:
		return
	vera.set_physics_process(false)
	var finto := Node3D.new()
	level.add_child(finto)
	finto.position = Vector3(5, 0, -5)      # fuori dal corridoio delle cabine
	var contro := 0
	var massimo := 0.0
	var dt := 1.0 / 30.0
	var t := 0.0
	# 200 respiri (periodo 9 s) col giocatore lontano: mai contro il segno, mai la storta
	while t < 200 * 9.0:
		var g := RollioInterni.a_tempo(t)
		vera.passo(dt, g, finto)
		t += dt
		for q in vera.porte:
			massimo = maxf(massimo, q.angolo)
			# contro: una porta di est ben aperta mentre la nave pende da un pezzo a ovest, e viceversa
			if q.angolo > 12.0 and (g < -1.6 if q.est else g > 1.6):
				contro += 1
	check(contro == 0 and vera.stato == 0, "in 200 respiri nessuna porta va contro il rollio (%d casi)" % contro)
	check(massimo > 15.0 and massimo <= PorteMare.APERTURA + 0.01, "si aprono di un palmo (%.0f gradi al più)" % massimo)
	# prima del secondo respiro niente, anche col giocatore lì davanti
	vera.respiri = 0
	vera.set(&"_segno", 0)
	finto.position = Vector3(-0.95, 0, -4.6)
	t = 0.0
	var prima := false
	while t < 40.0 and vera.stato == 0:
		vera.passo(dt, RollioInterni.a_tempo(t), finto)
		if vera.stato == 1 and vera.respiri < 2:
			prima = true
		t += dt
	check(vera.stato == 1 and not prima, "la storta si apre dal secondo respiro (a %.0f s)" % t)
	var ferma := vera.porte[0].angolo
	for i in 60:
		vera.passo(dt, 3.0, finto)
	check(is_equal_approx(ferma, vera.porte[0].angolo), "e le altre si fermano")
	check(absf(vera.porta_storta().angolo - PorteMare.STORTA) < 0.5, "lei resta aperta di 40 gradi")
	# chi corre: l'ha già superata, la nave non è mai dalla parte giusta
	vera.stato = 0
	vera.set(&"_oltre", false)
	vera.respiri = 2
	finto.position = Vector3(-0.95, 0, -9.2)
	for i in 5:
		vera.passo(dt, 2.0, finto)
	check(vera.stato == 1, "chi corre e la supera se la sente aprire alle spalle")
	finto.queue_free()
	vera.set_physics_process(true)


func _stagna() -> void:
	print("La porta stagna")
	var ps := level.get_node_or_null(^"PortaStagnaOvest") as PortaStagnaInterni
	check(ps != null, "c'è la porta stagna")
	if ps == null:
		return
	p.teleport(Vector3(0.85, 0, -1.3), PI / 2.0, 0.0)
	await _frames(5)
	p.look_at_point(ps.global_position)
	await _frames(3)
	check(p.interactor.current == ps, "il raggio trova il volantino")
	var stoffa := level.get_node(^"Stoffa") as StoffaInterni
	var visto := [false]
	stoffa.scambiato.connect(func(n: StringName) -> void:
		if n == &"cigno":
			visto[0] = VistaInterni.vede(p, (level.find_child("cigno", true, false) as Node3D).global_position))
	ps.interact(p)
	for i in 60 * 40:
		await get_tree().physics_frame
		if ps.is_open:
			break
	check(ps.is_open, "tre quarti di giro e il battente è aperto")
	var c := level.get_node(^"CabineARichiesta") as CabineARichiesta
	check(c.ci_sono() and level.get_node_or_null(^"Ambienti/Cabine") != null and _lampade() == 4, "e dietro ci sono le cabine, con le loro lampade (%d)" % _lampade())
	check(stoffa.fatti.has(&"cigno") and not visto[0], "alle spalle il mucchio è diventato un cigno, senza farsi vedere")
	check(not (level.find_child("asciugamano_corridoio", true, false) as Node3D).visible, "il mucchio non c'è più")
	check(p.input_enabled and p.global_position.x > 1.3, "il giocatore ha fatto un passo indietro e ha i comandi (x %.2f)" % p.global_position.x)


## A piedi dal corridoio dello scafo alla biancheria e ritorno: il corpo vero del giocatore, coi comandi.
func _strada() -> void:
	print("Fino in biancheria, e ritorno")
	var andata := [Vector3(0.6, 0, -1.3), Vector3(-0.95, 0, -1.3), Vector3(-0.95, 0, -5.0), Vector3(-0.95, 0, -9.0), Vector3(-0.95, 0, -11.95), Vector3(0.6, 0, -11.95),
		Vector3(1.7, 0, -11.95)]
	var ritorno := andata.duplicate()
	ritorno.reverse()
	for m: Vector3 in andata + ritorno.slice(1) + [Vector3(3.0, 0, -1.3)]:
		var arrivato := await _vai(m, 5.0)
		check(arrivato, "si arriva a (%.1f; %.1f)%s" % [m.x, -m.z, "" if arrivato else ", fermo a %s" % p.global_position])
		if not arrivato:
			p.teleport(m, 0.0, 0.0)
			await _frames(3)
	RollioInterni.fermo = -1.0
	await _frames(90)
	check((level.get_node(^"PortaStagnaOvest") as PortaStagnaInterni).is_open, "la porta stagna è rimasta aperta")
	RollioInterni.fermo = 0.0
	# in fondo alla biancheria non si passa: gli spogliatoi sono di là dal muro
	var q := PhysicsRayQueryParameters3D.create(level.to_global(Vector3(1.9, 1.2, -12.1)), level.to_global(Vector3(3.6, 1.2, -12.1)), Layers.WORLD)
	check(not level.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "la biancheria è in fondo: niente varco verso le docce")


func _vai(m: Vector3, tempo: float) -> bool:
	Input.action_press(&"move_forward")
	var t := 0.0
	while t < tempo:
		var d := (m - p.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.25:
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release(&"move_forward")
	return ((m - p.global_position) * Vector3(1, 0, 1)).length() < 0.35


func _stoffa() -> void:
	print("I grandi di asciugamano")
	var s := level.get_node(^"Stoffa") as StoffaInterni
	var pm := level.get_node(^"PorteMare") as PorteMare
	pm.spalanca()
	await _frames(60 * 3)
	var testa := level.find_child("testa_lui", true, false) as Node3D
	check(testa != null and level.find_child("grande_lei", true, false) != null, "i grandi sono a letto")
	if testa == null:
		return
	p.teleport(Vector3(-0.95, 0, -7.4), 0.0, 0.0)
	await _frames(3)
	check(await _vai(Vector3(0.35, 0, -7.4), 4.0), "dalla porta spalancata si entra nella cabina")
	await _vai(Vector3(1.0, 0, -7.75), 3.0)
	p.look_at_point(testa.global_position)
	await _frames(20)
	check(not s.fatti.has(&"testa"), "finché lo guardi non si muove")
	var riposo := testa.global_basis
	await _vai(Vector3(0.3, 0, -7.45), 3.0)
	p.set_look(PI / 2.0, 0.0)
	await _frames(20)
	check(s.fatti.has(&"testa"), "quando te ne vai ha girato la testa")
	# il davanti della faccia (su, nel letto) adesso guarda verso la porta: sud (+z) e un po' in alto
	var davanti := (testa.global_basis * riposo.inverse()) * Vector3.UP
	check(davanti.z > 0.6 and davanti.y > 0.2, "verso la porta (%s)" % davanti)
	var stato := s.save_state()
	s.fatti = {}
	s.load_state(stato)
	check(s.fatti.has(&"testa") and s.fatti.has(&"cigno"), "e si salva")


## Una partita salvata con la porta aperta: le cabine tornano subito, e la porta è aperta anche se nella 0.8 il mare l'aveva richiusa.
func _ripresa() -> void:
	print("Una partita ripresa")
	for stato: Dictionary in [{"aperta": true}, {"aperta": false, "mare": true}]:
		get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
		await _frames(20)
		level = get_tree().current_scene as Node3D
		var ps := level.get_node(^"PortaStagnaOvest") as PortaStagnaInterni
		ps.load_state(stato)
		await _frames(3)
		check(ps.is_open and (level.get_node(^"CabineARichiesta") as CabineARichiesta).ci_sono(), "salvata %s: porta aperta e cabine al loro posto" % stato)
