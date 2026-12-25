extends Node
## L'àncora (MareEntra): 200 corse a passi diversi (anche con soste e ritorni). Batte una volta sola, mai a meno di 5 m da te,
## sempre prima del portello; prima si ferma a un metro dal vetro; con mare_entra spento non tocca mai; dopo una ripartenza
## oltre il vetro è già rotto; l'acqua sta sotto il ginocchio e sotto la soglia del portello.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/tunnel/test_ancora.gd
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
	Audio.set_process(false)
	var sala := SalaSottomarino.new()
	get_tree().root.add_child(sala)
	sala._coda = sala._passi()
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		if c.get_method() == &"_mare_fuori" or c.get_object() is MareFuori or c.get_object() is MareEntra:
			c.call()
	sala.costruita = true
	sala.attivo = true
	sala.set_process(false)
	var e := sala.entra
	e.set_process(false)
	MareEntra.ancora_c_e = true
	MareEntra.mare_entra = true                  # (nella 0.7.0 sono spente: si provano lo stesso)
	var quanti := [0]
	e.batte.connect(func() -> void: quanti[0] += 1)
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var vicino := INF
	var tardi := 0.0
	var sbagliate := 0
	var troppo := INF
	for giro in 200:
		e.azzera(400.0)
		e._fi = caso.randf() * TAU
		quanti[0] = 0
		var s := 400.0
		var passo := caso.randf_range(2.6, 5.6)
		var sosta := caso.randf_range(486.0, 515.0) if giro % 3 == 0 else -1.0
		var ferma := 0.0
		var prima := 0.0
		for k in 4000:
			var dt := 1.0 / 30.0
			var v := passo * (1.0 + 0.25 * sin(k * 0.05))
			if sosta > 0.0 and s > sosta and ferma < 6.0:
				ferma += dt
				v = -0.8 if giro % 2 == 0 and ferma < 1.5 else 0.0
			s = minf(s + v * dt, sala.lunghezza())
			sala._s_bersaglio = s
			sala._v_bersaglio = maxf(v, 0.0)
			var n: int = quanti[0]
			e._process(dt)
			if quanti[0] > n:
				vicino = minf(vicino, s - MareEntra.VETRO.y)
				tardi = maxf(tardi, s)
			elif quanti[0] == 0:
				var x := MareEntra.PERNO.x + sin(e._ang) * MareEntra.FUNE
				prima = maxf(prima, e._punto().x - x)
				if s < MareEntra.BATTE_DA:
					troppo = minf(troppo, x - e._punto().x)
			if s >= sala.lunghezza():
				break
		if quanti[0] != 1:
			sbagliate += 1
	check(sbagliate == 0, "200 corse: batte una volta sola in ognuna (%d sbagliate)" % sbagliate)
	check(vicino >= 5.0, "mai a meno di 5 m da te (la più vicina %.1f)" % vicino)
	check(tardi < sala.lunghezza() - 6.0, "sempre prima della scala del portello (la più tarda a s %.0f)" % tardi)
	check(troppo > 0.8, "prima di 506 si ferma almeno a un metro dal vetro (%.2f)" % troppo)
	MareEntra.mare_entra = false
	e.azzera(400.0)
	quanti[0] = 0
	for k in 3000:
		sala._s_bersaglio = 508.0
		e._process(1.0 / 30.0)
	check(quanti[0] == 0, "con mare_entra spento l'àncora sfiora e basta")
	MareEntra.mare_entra = true
	e.azzera(535.0)
	sala._s_bersaglio = 535.0
	e._process(0.03)
	check(e.fase == &"entra" and e._marea.visible, "ripartendo oltre il vetro è già rotto, e l'acqua è già alta")
	check(e.alta(535.0) > 0.12 and e.alta(535.0) < 0.35, "l'acqua sopra le banchine: %.2f m, sotto il ginocchio" % e.alta(535.0))
	# l'acqua che sale si vede da sopra (nella 0.8.0 i triangoli erano al contrario), e non frena
	var f := e._marea.mesh.get_faces()
	var storti := 0
	for i in range(0, f.size(), 3):
		if (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).y >= 0.0:
			storti += 1
	check(f.size() > 0 and storti == 0, "l'acqua che sale guarda in su (%d triangoli al contrario)" % storti)
	check(e._passi.velocita_guado == 0.0 and not e._passi.suckable and not e._passi.senza_salto and not e._passi.nuotabile, "i suoi passi si sentono e basta: non frena, non si beve, si salta")
	# rompendosi: prima i gradini, poi le banchine
	e.azzera(400.0)
	e._rompi()
	var quando := -1.0
	for k in 300:
		sala._s_bersaglio = minf(507.0 + 5.2 * k / 30.0, 551.0)
		sala.lei_s = sala._s_bersaglio - 9.0
		sala.lei_stato = SalaSottomarino.Lei.INSEGUE
		e._process(1.0 / 30.0)
		if quando < 0.0 and e.alta(500.0) > 0.0:
			quando = k / 30.0
	check(quando > 3.0 and quando < 7.0, "sulle banchine arriva dopo %.1f s" % quando)
	var m := e._marea.material_override as ShaderMaterial
	var d: Vector3 = m.get_shader_parameter(&"lei_dove")
	check(d.y > sala.lei_s and d.y < sala._s_bersaglio and sala._s_bersaglio - d.y < 2.5 and d.z > 0.4 and d.z < 0.7, "al portello il rosa è a %.1f m da te" % (sala._s_bersaglio - d.y))
	sala.finito = true
	for k in 45:
		e._process(1.0 / 30.0)
	check((m.get_shader_parameter(&"lei_dove") as Vector3).z < 0.01 and not e._luce.visible, "chiuso il portello, il buio")
	sala.finito = false
	# i passi, col giocatore vero: nell'acqua sulla banchina, asciutti sulla scala del portello
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	get_tree().root.add_child(pl)
	pl.set_physics_process(false)
	pl.set_process(false)
	GameState.player = pl
	for q: Array in [[540.0, 0.02, true], [549.0, 1.5, false]]:
		pl.global_position = sala.to_global(sala._al(sala.punto(q[0]), sala.destra(q[0]), Vector2(-5.0, sala.piano + float(q[1]))))
		pl.reset_physics_interpolation()
		sala._s_bersaglio = q[0]
		for k in 6:
			e._process(1.0 / 60.0)
			await get_tree().physics_frame
		check((pl.get_surface_under_feet()[0] == Player.SURFACE_WATER) == bool(q[2]), "a s %.0f i passi sono %s" % [q[0], "nell'acqua" if q[2] else "asciutti, sulla scala"])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
