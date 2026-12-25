extends Node
## Seduti sulla ciambella (build di stupore, docs/visione/reparti/risalita_fiume.md, 1 e 2), nel fiume vero:
## 1. salendo gli occhi scendono in 1,8 s a 0,75 m dal pelo e ci restano per tutto il giro giusto; la camera non pende
##    mai più di 10 gradi; le gambe si vedono solo a bordo;
## 2. il getto dà il rinculo; con l'oscillazione della camera spenta il rollio è un quarto;
## 3. la lucina corre da sola, avanti, nel ramo dove porta la corrente, e all'indietro quando glielo si chiede;
## 4. una fermata di scena ferma la ciambella dove deve, poi si riparte;
## 5. all'approdo si torna in piedi, gli occhi a 1,6 m.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_seduto.gd

const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
const F := preload("res://scripts/risalita/fiume_gioco.gd")
var _ok := 0
var _ko := 0
var p: Player
var fl: FiumeLento
var casa: Node3D


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FAIL ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _occhi_sul_pelo() -> float:
	return casa.to_local(p.get_eye_position()).y - F.ACQUA


func _rollio() -> float:
	return absf(rad_to_deg(p._roll))


func _run() -> void:
	GameState.save_to_disk = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	p = GameState.player
	casa = get_tree().current_scene.get_node(^"Fiume")
	fl = casa.get_node(^"FiumeLento")
	fl.squalo_attivo = false
	casa.ninna.attiva = false      # (sdraiati con lei: test_ninna_nanna)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 3:
		(fl.get_node("Paratia%d" % (i + 1)) as ParatiaFiume).a_destra = false
	var giostra: FiumeGiostra = casa.giostra
	await _passi(10)

	print("1. Ci si siede")
	check(not fl.gambe.visible, "a terra le gambe non si vedono")
	fl.sali(p)
	await _passi(30)
	check(_occhi_sul_pelo() > 0.9, "dopo mezzo secondo si sta ancora scendendo (%.2f)" % _occhi_sul_pelo())
	await _passi(100)
	check(absf(_occhi_sul_pelo() - 0.75) < 0.06, "gli occhi a %.2f m dal pelo" % _occhi_sul_pelo())
	check(fl.gambe.visible and p.seduto, "seduto, le gambe si vedono")

	print("2. Il rinculo e l'oscillazione")
	await _passi(60)
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(20.0)
	fl.spingi(p.get_aim_basis().x, 6.0)
	var mx := 0.0
	for i in 40:
		await get_tree().physics_frame
		mx = maxf(mx, _rollio())
	check(mx > 3.0 and mx < 9.0, "un colpo di lato fa pendere l'orizzonte di %.1f gradi" % mx)
	await _passi(150)
	p.head_bob_enabled = false
	fl.spingi(p.get_aim_basis().x, 6.0)
	var mn := 0.0
	for i in 40:
		await get_tree().physics_frame
		mn = maxf(mn, _rollio())
	p.head_bob_enabled = true
	check(mn < mx * 0.4, "con l'oscillazione spenta solo %.1f" % mn)

	print("3. La lucina")
	var corse := [0]
	var davanti := true
	giostra.filo.arrivata.connect(func() -> void: corse[0] += 1)
	for i in 60 * 14:
		await get_tree().physics_frame
		if giostra.filo.in_corsa:
			var q := giostra.filo.testa()
			davanti = davanti and (q - fl.ciambella()).length() < 32.0
	check(corse[0] >= 2 and davanti, "corre da sola, %d volte in 14 s" % corse[0])
	fl.tratto = fl.get_node(^"Giusto1")
	fl.s = 30.0
	var strada := giostra.strada_davanti(1.0, 26.0)
	check(strada.size() == 2 and strada[1][0] == &"Giusto2", "passa il bivio nel ramo giusto (%s)" % str(strada))
	(fl.get_node(^"Paratia2") as ParatiaFiume).a_destra = true
	check(giostra.strada_davanti(1.0, 26.0)[1][0] == &"Sbagliato2", "e in quello sbagliato, se la corrente porta lì")
	(fl.get_node(^"Paratia2") as ParatiaFiume).a_destra = false
	giostra.filo.ferma()
	giostra.lucina_di = &"prova"
	giostra.corri_indietro()
	await _passi(12)
	var prima := fl.ciambella().distance_to(giostra.filo.testa())
	await _passi(40)
	check(fl.ciambella().distance_to(giostra.filo.testa()) < prima - 2.0, "all'indietro viene verso di te")
	giostra.lucina_di = &""

	print("4. La fermata")
	fl.fermate.append({"id": &"prova", "tratto": &"Giusto2", "s": 12.0, "durata": 2.0})
	var ev := []
	fl.fermata.connect(func(id: StringName, inizio: bool) -> void:
		if id == &"prova":      # (dalla 0.7.0 anche i teatrini hanno la loro sosta)
			ev.append([id, inizio, fl.s]))
	fl.tratto = fl.get_node(^"Giusto2")
	fl.s = 2.0
	var alto := [INF, -INF, 0.0]
	for i in 60 * 14:
		await get_tree().physics_frame
		alto[0] = minf(alto[0], _occhi_sul_pelo())
		alto[1] = maxf(alto[1], _occhi_sul_pelo())
		alto[2] = maxf(alto[2], _rollio())
		if ev.size() == 2:
			break
	check(ev.size() == 2 and absf(ev[0][2] - 12.0) < 0.1 and absf(ev[1][2] - 12.0) < 0.1, "si ferma a 12 m e riparte (%s)" % str(ev))

	print("5. L'approdo")
	var fuori := [false]
	fl.uscito.connect(func() -> void: fuori[0] = true)
	for i in 60 * 90:
		await get_tree().physics_frame
		if fuori[0]:
			break
		alto[0] = minf(alto[0], _occhi_sul_pelo())
		alto[1] = maxf(alto[1], _occhi_sul_pelo())
		alto[2] = maxf(alto[2], _rollio())
	check(fuori[0], "si arriva all'approdo")
	check(alto[0] > 0.66 and alto[1] < 0.84, "per tutto il giro gli occhi fra %.2f e %.2f m dal pelo" % [alto[0], alto[1]])
	check(alto[2] < 10.0, "il rollio al massimo %.1f gradi" % alto[2])
	await _passi(120)
	check(not p.seduto and absf(p.get_eye_position().y - p.global_position.y - 1.6) < 0.03 and not fl.gambe.visible, "di nuovo in piedi")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
