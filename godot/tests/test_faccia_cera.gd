extends Node
## Test della faccia di cera (visione «bambini e squalo», 6) e delle statue (7).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_faccia_cera.gd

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


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	FacciaCera.azzera()
	var d: Array[float] = []
	for i in 5:
		FacciaCera.incontro()
		d.append(FacciaCera.distanza())
	check(str(d) == str([9.0, 7.5, 6.0, 4.5, 4.5]), "si fida un poco di più a ogni incontro (%s m)" % str(d))
	FacciaCera.azzera()
	var viste := {}
	for i in 4:
		FacciaCera.incontro()
		viste[FacciaCera.quale] = true
	check(viste.size() == 4 and viste.has(0), "ogni volta una faccia diversa, la prima è quella di sempre (%s)" % str(viste.keys()))
	FacciaCera.azzera()
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	scena.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.player = p
	await _frames(2)
	p.camera.make_current()
	p.global_position = Vector3(0, 0, 12)
	p.look_at_point(Vector3(0, 0.9, 0))
	var s := BambinoSfuggita.new()
	s.scena = load("res://scenes/creature/bambino_cubo.tscn")
	s.via = PackedVector3Array([Vector3(1.5, 0, 0), Vector3(3, 0, 0)])
	s.tempo_visto = 99.0
	scena.add_child(s)
	await _frames(3)
	if s.stato == BambinoSfuggita.Stato.ATTESA:
		s._mostra()
	await _frames(5)
	var c := s._cera()
	check(FacciaCera.quale == 0 and c.scioglie == 0.0 and c.bersaglio != null, "al primo incontro la faccia approvata, asciutta, col bersaglio sulla testa")
	check(c.bersaglio.global_position.distance_to(s.bambino.punto_testa()) < 0.25, "il bersaglio segue la testa")
	var n := 0
	while n < 60 and s.stato == BambinoSfuggita.Stato.GUARDA:
		c.bersaglio.receive_water(0.1, c.bersaglio.global_position, Vector3.FORWARD)
		await get_tree().process_frame
		n += 1
	check(c.scioglie > 0.9 and n >= 20 and n <= 32, "la faccia cola in %.2f s di getto" % (n / 60.0))
	check(s.bambino._player_anim[0].current_animation == &"si_tocca_la_faccia" and s.bambino.modalita == Bambino.Modalita.OSSERVA, "si ferma e si tocca dove c'era il sorriso")
	await _frames(170)
	check(s.bambino.modalita == Bambino.Modalita.CAMMINA and s.bambino._vel < 1.0, "se ne va camminando, non correndo")
	check(not s.bambino.e_rivelato, "e non si apre")
	await _frames(300)
	check(s.stato == BambinoSfuggita.Stato.FINITO, "finché non c'è più")
	check(FacciaCera.lavaggi == 1 and FacciaCera.distanza() > 9.0, "adesso si fida meno (scappa a %.1f m)" % FacciaCera.distanza())
	var salvato := s.save_state()
	FacciaCera.azzera()
	s.load_state(salvato)
	check(FacciaCera.lavaggi == 1, "e se lo ricorda ripartendo da un checkpoint")
	FacciaCera.incontro()
	check(FacciaCera.quale >= FacciaCera.STORTA, "la volta dopo la faccia è storta, rifatta in fretta")
	s.queue_free()
	FacciaCera.azzera()

	print("Le statue")
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	var m := MascotteSala.new()
	scena.add_child(m)
	var t := m.get_node(^"Tifo") as StatueTifo
	var st := m.get_node(^"StatuaPolpoB") as Node3D
	await _frames(2)
	check(not t._giu.visible and t._su[0].visible, "con la luce il pollice è in su")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	t.verso = func(): return Vector3(0, 0, 10)
	check(t._giu.visible and not t._su[0].visible and t._polvere.visible, "al buio è in giù, con la polvere sotto")
	check(t._polvere.position.y > 0.03 and t._polvere.position.y < 0.36, "la polvere è sul piedistallo (%.3f m)" % t._polvere.position.y)
	var g0 := st.rotation.y
	p.global_position = st.global_position + Vector3(8, 0, 0)
	p.look_at_point(st.global_position + Vector3.UP)
	p.camera.global_transform = p.get_aim_transform()
	var mosse := false
	for i in 300:
		await get_tree().process_frame
		for x in t._statue:
			if StatueTifo.in_vista(x[0], p.camera) and absf(angle_difference((x[0] as Node3D).rotation.y, x[1])) > 0.001:
				mosse = true
	check(not mosse and is_equal_approx(st.rotation.y, g0), "guardate non si muovono mai")
	p.look_at_point(st.global_position + Vector3(20, 1, 0))
	p.camera.global_transform = p.get_aim_transform()
	await _frames(1500)
	var giri := t._statue.map(func(x): return absf(rad_to_deg(angle_difference((x[0] as Node3D).rotation.y, x[1]))))
	check(giri.any(func(x): return x > 8.0) and giri.all(func(x): return x < 35.5), "di spalle si voltano verso di lei, al più 35 gradi (%s)" % str(giri.map(func(x): return snappedf(x, 0.1))))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
