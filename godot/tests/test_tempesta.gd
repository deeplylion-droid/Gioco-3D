extends Node
## La tempesta sola (TempestaNave), chi la disegna (Tempesta, FinestraTempesta), il lumino da notte e la sua guida.
## godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_tempesta.gd

var _male := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cosa: String, vero: bool) -> void:
	print(("  ok  " if vero else "  MALE  ") + cosa)
	if not vero:
		_male += 1


func _aspetta(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().process_frame


func _run() -> void:
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var t: TempestaNave = RegiaLuce.tempesta
	t.automatica = false
	var mondo := Node3D.new()
	get_tree().root.add_child(mondo)
	get_tree().current_scene = mondo
	var cam := Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()

	print("La tempesta")
	var a := Tempesta.new()
	a.automatica = false
	a.energia_luna = 1.2
	a.energia_lampo = 7.0
	var b := Tempesta.new()
	b.automatica = false
	mondo.add_child(a)
	mondo.add_child(b)
	var f := FinestraTempesta.new()
	mondo.add_child(f)
	var quando := [-1.0, 0]
	a.tuono.connect(func(_f: float, _km: float) -> void: quando[0] = float(Engine.get_process_frames()))
	b.lampo.connect(func(_f: float) -> void: quando[1] += 1)
	var piu_a := 0.0
	var piu_f := 0.0
	var fermo := f.luce.light_energy
	var da := Engine.get_process_frames()
	a.lampo_ora(1.0, 1.0, 0.5)
	var uguali := true
	for i in 60:
		await get_tree().process_frame
		uguali = uguali and is_equal_approx(a.intensita, b.intensita)
		piu_a = maxf(piu_a, a.luce.light_energy)
		piu_f = maxf(piu_f, f.luce.light_energy)
	_ok("lo stesso lampo in tutte le zone", uguali and quando[1] == 1)
	_ok("la direzionale si accende (%.1f)" % piu_a, piu_a > 3.0)
	_ok("e la finestra anche (da %.1f a %.1f)" % [fermo, piu_f], piu_f > fermo * 2.0)
	await _aspetta(2.6)
	_ok("il tuono dopo 2,9 s per chilometro (%.2f)" % ((quando[0] - da) / 60.0), absf((quando[0] - da) / 60.0 - 2.9) < 0.1)
	var su := 0.0
	var giu := 1.0
	var prima := t.luna
	for i in 60 * 11:
		await get_tree().process_frame
		su = maxf(su, t.respiro)
		giu = minf(giu, t.respiro)
	_ok("la luna respira (da %.2f a %.2f) e gira di %.0f gradi" % [giu, su, rad_to_deg(prima.angle_to(t.luna))],
			su > 0.7 and giu < 0.05 and prima.angle_to(t.luna) > deg_to_rad(3.0))
	t.ferma(true)
	var r := t.respiro
	await _aspetta(1.0)
	_ok("ferma, resta com'è", is_equal_approx(r, t.respiro))
	t.ferma(false)
	Nave.attiva = true
	Nave.imposta_forza(1.0, 0.0)
	await _aspetta(1.0)
	Nave._prossimo = 1.0
	t.automatica = true
	quando[1] = 0
	await _aspetta(60.0)
	_ok("vicina: un lampo ogni 7 s (%d in un minuto)" % quando[1], quando[1] >= 6 and quando[1] <= 11)
	t.automatica = false
	Nave.attiva = false

	print("Il lumino")
	LuminoNotte.attivi = true
	var pavimento := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(40, 1, 40)
	cs.position.y = -0.5
	pavimento.add_child(cs)
	mondo.add_child(pavimento)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	mondo.add_child(p)
	GameState.player = p
	var lumi: Array[LuminoNotte] = []
	for i in 3:
		var l := LuminoNotte.new()
		l.ordine = i
		l.position = Vector3(2.0 + i * 12.0, 0.45, 0)
		mondo.add_child(l)
		lumi.append(l)
	GameState.luci = GameState.Luci.PRIMA_DEL_RISVEGLIO
	RegiaLuce.lumini.azzera()
	await _aspetta(10.0)
	_ok("prima del blackout non si accende niente", not lumi[0].acceso)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _aspetta(6.0)
	_ok("prima degli otto secondi no", not lumi[0].acceso)
	await _aspetta(3.5)
	_ok("fermo al buio otto secondi: clic", lumi[0].acceso and not lumi[1].acceso)
	await _aspetta(1.0)
	_ok("la luce è piccola e rosa", lumi[0]._luce.visible and lumi[0]._luce.light_energy <= LuminoNotte.ENERGIA + 0.01 and LuminoNotte.ENERGIA < 0.7 and lumi[0]._luce.light_color == ColoriLuce.LEI)
	await _aspetta(12.0)
	_ok("mai due in quattro minuti", not lumi[1].acceso and not RegiaLuce.lumini.chiedi(100.0))
	for i in 30:
		(lumi[0].find_children("*", "WaterHitbox", true, false)[0] as WaterHitbox).receive_water(0.1, Vector3.ZERO, Vector3.FORWARD)
		await get_tree().physics_frame
	_ok("il getto lo spegne", not lumi[0].acceso and lumi[0].spenta_da_te)
	cam.look_at_from_position(Vector3(0, 1.6, 0), Vector3(-5, 1.6, 0.1))
	cam.make_current()
	await _aspetta(0.3)
	_ok("il prossimo è già acceso, col cerotto", lumi[1].acceso and lumi[1].col_cerotto)
	var d := lumi[1].save_state()
	lumi[2].load_state(d)
	_ok("si salva e si rilegge", lumi[2].acceso and lumi[2].col_cerotto)
	LuminoNotte.attivi = false
	lumi[2].spegni()
	lumi[2].accendi()
	_ok("con l'interruttore spento restano spenti", not lumi[2].acceso)
	LuminoNotte.attivi = true
	GameState.luci = GameState.Luci.PRIMA_DEL_RISVEGLIO
	print("TEMPESTA E LUMINO: %s" % ("tutto bene" if _male == 0 else "%d controlli falliti" % _male))
	get_tree().quit(1 if _male else 0)
