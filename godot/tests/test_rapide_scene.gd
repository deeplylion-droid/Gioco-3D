extends Node
## Le scene di mezzo delle rapide, col giocatore vero:
## - la riga del sale: le dita di lei si fermano sotto la riga (mai oltre, finché il pallone non cade) e la scena finisce da sola;
## - il traghetto: arriva a R5, chi sale da punti diversi viene portato di là, e dal gommone si raggiunge il bivio a piedi;
## - la gola: ogni pozza svuotata si chiude, la prima si riapre una volta sola, alla quarta cade il sole;
## - l'agnellino non è fra i «bambini» che tengono lontana lei;
## - il sole scende solo col progresso: fermi per dieci secondi non si muove.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_scene.gd

var _ok := 0
var _ko := 0
var z: RapideGioco
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	p.set_physics_process(false)
	z = (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate()
	r.add_child(z)
	await z.pronta
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.set_physics_process(true)
	print("La vacanza, poi la riga del sale")
	p.teleport(z.to_global(Vector3(10.0, 0.7, 0.4)))
	await passi(60 * 30)
	check(z.lezione.t < 0.0 and AcquaDiLei.chi_la_usa() == null, "per trenta secondi sulla pedana non c'e' nessuno")
	z._t_vacanza = RapideGioco.VACANZA - 2.0
	p.teleport(z.to_global(Vector3(10.8, 0.7, 0.4)))
	await passi(60)
	var q := z.sole.quota
	await passi(120)
	check(z.lezione.t >= 0.0, "parte da sola affacciandosi dalla pedana")
	var riga := -0.95 + 0.5
	var alto := -INF
	var t := 0.0
	while z.lezione.t >= 0.0 and t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if z.lezione.t > 5.6 and z.lezione.t < 8.7:
			alto = maxf(alto, z.to_local(z.lei.braccia.dove[&"R"]).y + 0.14)
	check(z.lezione.fatta, "finisce da sola")
	check(alto > riga - 0.10 and alto < riga + 0.05, "le punte delle dita arrivano a %.2f, la riga e' a %.2f" % [alto, riga])
	await passi(420)
	check(is_equal_approx(z.sole.quota, q), "fermi, il sole non scende (%.2f)" % z.sole.quota)
	print("L'agnellino")
	check(not z.agnellino.bambino.is_in_group(&"bambini"), "non e' fra quelli che la tengono lontana")
	print("Il traghetto")
	for prova in 3:
		z.progresso = 3
		z.traghetto.fase = TraghettoRapide.Fase.FERMO
		z.traghetto._k = 1.0
		z.traghetto._t = 0.0
		z._in_scena = false
		var a := AcquaDiLei.chi_la_usa()
		if a:
			a.lascia()
		p.teleport(z.to_global(PiantaRapide.scoglio("R5") + Vector3.UP * 0.1))
		t = 0.0
		while z.traghetto.fase != TraghettoRapide.Fase.OFFRE and t < 25.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		check(z.traghetto.fase == TraghettoRapide.Fase.OFFRE, "arriva a R5 in %.1f s" % t)
		var g := z.traghetto.gommone
		p.teleport(g.global_position + Vector3([0.0, 0.5, -0.4][prova], 0.9, [0.0, -0.3, 0.5][prova]))
		t = 0.0
		while z.traghetto.fase != TraghettoRapide.Fase.FINITO and t < 14.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		check(z.traghetto.fase == TraghettoRapide.Fase.FINITO and g.a_bordo(p.global_position), "di la' in %.1f s, ancora a bordo" % t)
	var f0 := PiantaRapide.scoglio("F0")
	t = 0.0
	while t < 8.0 and Vector2(z.piedi().x - f0.x, z.piedi().z - f0.z).length() > 0.8:
		var d := f0 - z.piedi()
		d.y = 0.0
		p.look_at_point(p.get_eye_position() + d.normalized() * 4.0)
		Input.action_press(&"move_forward")
		if p.is_on_floor() and int(t * 2.0) % 2 == 1:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	check(t < 8.0, "dal gommone si sale sul bivio (%s)" % z.piedi().snapped(Vector3.ONE * 0.1))
	print("La gola")
	z.progresso = 6
	p.teleport(z.to_global(Vector3(31.0, -1.6, 24.2)))
	for k in GolaRapide.ORDINE.slice(0, 2):
		(z.vasche[k] as WaterTank).take_water(1.7)
		await passi(3)
		check(z.gola.stato[k] == &"chiusa" and not (z.specchi[k] as AcquaDiLei).abilitata, "%s svuotata: lei non esce piu' di li'" % k)
	await passi(60 * 9 + 20)
	check(z.gola.stato[&"S1"] == &"piena" and (z.vasche[&"S1"] as WaterTank).fill > 0.6, "la prima si riapre")
	check(z.giro.fase == GiroRapide.Fase.NIENTE, "ancora giorno")
	for k in [&"S1", &"S3", &"S4"]:
		(z.vasche[k] as WaterTank).take_water(1.8)
		await passi(3)
	await passi(5)
	var bello := z.giro.fase == GiroRapide.Fase.BELLO
	await passi(int(GiroRapide.BELLO * 60.0) + 4)
	check(z.gola.chiuse() == 4 and bello and z.giro.fase == GiroRapide.Fase.NOTTE, "alla quarta cade il sole")
	print("TEST rapide scene: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
