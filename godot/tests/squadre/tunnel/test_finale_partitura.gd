extends Node
## La partitura del finale (PartituraFinale): ogni riga comincia al suo istante (±0,1 s); ogni riga si spegne da sola e il
## finale arriva in fondo lo stesso; nessun bambino si vede finché lei si vede; la mano arriva anche se non premi niente;
## finale_050 rimette le fasi del 15 novembre.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tunnel/test_finale_partitura.gd
const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")
var _ok := 0
var _no := 0


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  ok    " if v else "  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	Engine.max_fps = 0
	await _giro("tutte accese", [])
	var nomi: Array = PartituraFinale.RIGHE.map(func(r): return r[0])
	nomi.erase(&"fine")
	await _giro("tutte spente", nomi)
	await _giro("dispari spente", nomi.filter(func(n): return nomi.find(n) % 2 == 1))
	await _giro("pari spente", nomi.filter(func(n): return nomi.find(n) % 2 == 0))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _giro(come: String, spente: Array) -> void:
	print(come)
	PartituraFinale.accese.clear()
	for n in spente:
		PartituraFinale.accese[n] = false
	var sala := SCENA.costruisci(get_tree())
	for i in 10:
		await get_tree().physics_frame
	var p := sala.partitura
	var fasi: Array = []
	var finita := [false]
	var insieme := [false]
	sala.fase_finale_cambiata.connect(func(f): fasi.append(f))
	sala.fine_demo.connect(func(): finita[0] = true)
	sala._perno.global_transform.basis = sala._perno_chiuso
	GameState.player.input_enabled = false
	sala.finito = true
	sala._finale()
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	while not finita[0] and Time.get_ticks_msec() - t0 < 60000:
		if sala.lei and sala.lei.is_visible_in_tree():
			for b in p.bambini:
				if b.visible:
					insieme[0] = true
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(finita[0], "%s: si arriva alla fine" % come)
	check(p.istanti.size() == PartituraFinale.RIGHE.size(), "%s: tutte le righe hanno il loro istante" % come)
	var peggio := 0.0
	for r in PartituraFinale.RIGHE:
		peggio = maxf(peggio, absf(float(p.istanti.get(r[0], -99.0)) - float(r[1])))
	check(peggio <= 0.1, "%s: istanti giusti (scarto al più %.3f s)" % [come, peggio])
	check(not insieme[0], "%s: mai un bambino visibile insieme a lei" % come)
	if spente.is_empty():
		check(fasi == ["schianto", "stacca", "silenzio", "girata", "fermi", "porge", "foglio", "nero"], "le fasi di sempre, in ordine: %s" % [fasi])
		check(p.bambini.size() == 6 and p.quanti_disegni() >= 150, "sei bambini, %d disegni bianchi" % p.quanti_disegni())
	get_tree().current_scene.queue_free()
	GameState.player = null
	await get_tree().process_frame
	await get_tree().process_frame
