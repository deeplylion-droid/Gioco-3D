extends Node
## Test del cucù dell'agnellino (visione «bambini e squalo», 4) e dell'ombra vera (2):
## 1. lo scambio fra travestito e aperto avviene solo a muso coperto, con gli zoccoli vicini ai bottoni;
## 2. a distanze (BambinoSfuggita.cucu): saluta, si copre, resta coperto finché non arrivi, apre, scappa; aperto lo si vede fermo
##    meno di due secondi;
## 3. mezzo cucù (la scala): si riscopre coi due bottoni; 4. con l'ombra vera si vede un modello e fa ombra l'altro.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_cucu.gd

var _ok := 0
var _ko := 0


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


func _anim(b: Bambino) -> StringName:
	return b._player_anim[0].current_animation


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	scena.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.player = p
	await _frames(3)
	p.camera.make_current()
	print("Il cucù a distanze")
	var s := BambinoSfuggita.new()
	s.scena = load("res://scenes/creature/bambino_agnello.tscn")
	s.via = PackedVector3Array([Vector3(1, 0, 0), Vector3(3, 0, 0)])
	s.cucu = true
	scena.add_child(s)
	s.stato = BambinoSfuggita.Stato.ATTESA
	var metti := func(d: float) -> void:
		p.global_position = Vector3(0, 0, d)
		p.look_at_point(Vector3(0, 0.9, 0))
		p.camera.global_transform = p.get_aim_transform()
	metti.call(40.0)
	await _frames(2)
	if s.stato == BambinoSfuggita.Stato.ATTESA:
		s._mostra()
	var b := s.bambino
	var cambi := []
	b.rivelato.connect(func():
		var sk := b._piedi[0][1] as Skeleton3D
		var testa := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
		var mani := INF
		for m in ["LeftHand", "RightHand"]:
			mani = minf(mani, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(m)).origin).y - testa.y)
		cambi.append([_anim(b), mani]))
	await _frames(20)
	check(_anim(b) in [&"fermo", &"fermo_vivo", &"inclina_testa", &"inclina_testa_viva"], "a 40 m sta fermo (%s)" % _anim(b))
	metti.call(30.0)
	await _frames(20)
	check(_anim(b) == &"saluta", "a 30 m saluta (%s)" % _anim(b))
	metti.call(24.0)
	await _frames(70)
	check(_anim(b) == &"coperto" and not b.e_rivelato, "a 24 m si è coperto e ride (%s)" % _anim(b))
	await _frames(180)
	check(_anim(b) == &"coperto" and not b.e_rivelato, "e resta coperto finché non arrivi")
	metti.call(15.0)
	var aperto := 0
	var scappato := false
	for i in 300:
		await get_tree().process_frame
		if b.e_rivelato and s.stato == BambinoSfuggita.Stato.GUARDA:
			aperto += 1
		if s.stato == BambinoSfuggita.Stato.SCAPPA:
			scappato = true
			break
	check(cambi.size() == 1 and cambi[0][0] == &"coperto", "si apre una volta sola, a muso coperto (%s)" % str(cambi))
	check(cambi.size() == 1 and cambi[0][1] > -0.06, "con le zampe all'altezza degli occhi (%.2f m dalla base della testa)" % (cambi[0][1] if cambi.size() else -9.0))
	check(scappato and aperto > 40 and aperto < 120, "l'occhio si vede per %.2f s, poi scappa" % (aperto / 60.0))
	s.load_state({"finito": false})
	check(not b.e_rivelato and s.stato == BambinoSfuggita.Stato.ATTESA, "ripartendo è di nuovo travestito, in attesa")
	s.queue_free()
	print("Mezzo cucù")
	var m := (load("res://scenes/creature/bambino_agnello.tscn") as PackedScene).instantiate() as Bambino
	m.modalita = Bambino.Modalita.STATUA
	m.reazione = Bambino.Reazione.CUCU
	m.distanza_fuga = 0.0
	scena.add_child(m)
	metti.call(8.0)
	var viste := {}
	for i in 260:
		await get_tree().process_frame
		viste[_anim(m)] = true
	check(viste.has(&"si_copre") and viste.has(&"coperto") and viste.has(&"si_scopre"), "guardato, si copre, ride, si scopre")
	check(not m.e_rivelato, "e sotto ci sono i due bottoni")
	m.queue_free()
	print("L'ombra vera")
	var c := (load("res://scenes/creature/bambino_cubo.tscn") as PackedScene).instantiate() as Bambino
	c.modalita = Bambino.Modalita.OSSERVA
	c.ombra_vera = true
	c.distanza_fuga = 0.0
	scena.add_child(c)
	await _frames(3)
	var om := func(nome: String) -> Array:
		return c.get_node(nome).find_children("*", "GeometryInstance3D", true, false).map(func(g): return (g as GeometryInstance3D).cast_shadow)
	var on := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	check((c.get_node(^"Calmo") as Node3D).visible and not om.call("Calmo").has(on), "il travestito si vede e non fa ombra")
	check((c.get_node(^"Rivelato") as Node3D).visible and om.call("Rivelato").all(func(x): return x == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY),
			"l'aperto fa solo ombra")
	c.lampo_di_verita(0.1)
	check(c.e_rivelato and om.call("Rivelato").all(func(x): return x == on), "nel lampo si vede l'aperto")
	await get_tree().create_timer(0.3).timeout
	check(not c.e_rivelato and om.call("Rivelato").all(func(x): return x == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY), "poi torna travestito")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
