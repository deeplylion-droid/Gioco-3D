extends Node
## Colpo 10, «Bussa col tuo ritmo», nella stazione vera (senza schermo): lei ripete il ritmo dello zaino, e all'ultimo la risposta viene
## dalla porta. Chi non tocca niente ha il silenzio intero.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_bussa.gd

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	get_tree().change_scene_to_file("res://scenes/test/sottomarino_prova.tscn")
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _passi(10)
	var g := GameState.player
	var sala := get_tree().current_scene.get_node(^"SalaSottomarino") as SalaSottomarino
	sala.costruisci()
	var st := sala.stazione
	Regista.attivo = true
	Regista.azzera()
	Regista.tempo = 5000.0
	Regista.mente.tempo = 5000.0
	var c := ColpoBussa.new()
	c.stazione = st
	add_child(c)
	c.scena_di_prova(g)
	g.set_physics_process(false)
	g.water_pack.set_physics_process(false)
	g.water_pack.set_process(false)
	await _passi(20)
	st._vai(&"silenzio")
	await _ritmo(g, [0.2])
	await _passi(120)
	check(c.risposte == 0 and c.ultime.is_empty(), "nei primi %d secondi no" % ColpoBussa.NON_PRIMA)
	st._t = 20.0
	await _passi(200)
	check(c.risposte == 0 and not c._invitato and not c.in_corso, "chi non tocca niente ha il silenzio")
	await _passi(320)
	check(c._invitato and not Regista.visto(&"bussa"), "a metà del silenzio un colpo solo, l'invito, che non conta")
	# la prima
	await _ritmo(g, [0.7, 0.15, 0.7])
	await _passi(80)
	check(c.risposte == 0, "ci pensa")
	await _passi(40)
	check(c.risposte == 1 and Regista.visto(&"bussa"), "e risponde")
	await _passi(110)
	check(c.ultime.map(func(u): return u[1]) == [true, false, true], "lunga, corta, lunga")
	check(c.ultime.size() == 3 and absf(c.ultime[1][0] - 1.0) < 0.12 and absf(c.ultime[2][0] - 1.45) < 0.15, "coi tuoi tempi %s" % [c.ultime.map(func(u): return snappedf(u[0], 0.01))])
	check(c.ultime[0][2].x < StazioneTunnel.MX - 2.0, "dal vetro")
	await _passi(500)
	check(c.in_corso and c.risposte == 1 and not c.dalla_porta, "dopo una sola risposta non succede altro")
	# la seconda, più in fretta
	await _ritmo(g, [0.15, 0.15, 0.6])
	await _passi(50)
	check(c.risposte == 2, "la seconda arriva prima della prima")
	await _passi(110)
	# la terza: lo stesso ritmo, e lei finisce per prima
	var parte := c._t
	var fine_lei := [-1.0]
	var finito_lui := false
	g.water_pack.is_sucking = true
	for d: Array in [[9, true], [18, false], [9, true], [18, false], [36, true], [1, false]]:
		g.water_pack.is_sucking = d[1]
		for i in int(d[0]):
			await get_tree().physics_frame
			if c.ultime.size() == 3 and c.risposte == 3 and fine_lei[0] < 0.0 and not finito_lui:
				fine_lei[0] = c._t - parte
	finito_lui = true
	g.water_pack.is_sucking = false
	check(c.risposte == 3 and fine_lei[0] > 0.0 and fine_lei[0] < c._t - parte - 0.2, "la terza finisce prima di te (%.2f s contro %.2f)" % [fine_lei[0], c._t - parte])
	# la quarta
	await _passi(320)
	check(not c.dalla_porta, "poi più niente")
	await _passi(160)
	check(c.dalla_porta and c.ultime[0][2] == ColpoBussa.PORTA, "la quarta la comincia lei, dalla porta")
	check(c.ultime.map(func(u): return u[1]) == [false, false, true] and not c.in_corso, "col tuo ritmo")
	check(st.fase == &"silenzio", "la stazione è dov'era")
	await _ritmo(g, [0.2])
	await _passi(200)
	check(c.risposte == 3 and c.ultime[0][2] == ColpoBussa.PORTA, "una volta sola")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


## Preme e lascia: ogni pressione dura quanto dice, con 0,3 s in mezzo.
func _ritmo(g: Player, durate: Array) -> void:
	for d: float in durate:
		g.water_pack.is_sucking = true
		await _passi(int(d * 60))
		g.water_pack.is_sucking = false
		await _passi(18)


func _passi(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
