extends Node
## Lo squalo del fiume in quattro modi e la chiusa in faccia (FiumeArrivi; docs/visione/reparti/risalita_fiume.md, 5 e 6), nel
## fiume vero: 1. al primo giro SOTTO, MANO, DIETRO, DAVANTI, in quest'ordine, mai due insieme e con almeno 2 s fra l'uno e
## l'altro; 2. SOTTO: i fari si spengono e la ciambella si alza e torna giù; 3. MANO: pende, si stacca con 0,5 s di getto;
## senza, artiglia (due volte, 4 cm) e poi morde; 4. DIETRO: si respinge col getto; 5. la chiusa del bivio 3 cade in 0,7 s e
## la ciambella, al caso peggiore, non le arriva a meno di 2,5 m; 6. dal secondo giro mai due uguali di fila.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_squalo_arrivi.gd

const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
var _ok := 0
var _ko := 0
var p: Player
var fl: FiumeLento
var casa: Node3D
var ar: FiumeArrivi
var _eventi := []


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


func _fino(cond: Callable, secondi: float) -> bool:
	for i in int(secondi * 60.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _run() -> void:
	seed(7)
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	p = GameState.player
	casa = get_tree().current_scene.get_node(^"Fiume")
	fl = casa.fiume
	ar = casa.giostra.arrivi
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 2:
		(fl.get_node("Paratia%d" % (i + 1)) as ParatiaFiume).a_destra = false
	await _passi(10)
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(20.0)
	ar.comincia_arrivo.connect(func(c: int) -> void: _eventi.append([c, true, Engine.get_physics_frames() / 60.0]))
	ar.finito_arrivo.connect(func(c: int, r: bool) -> void: _eventi.append([c, false, Engine.get_physics_frames() / 60.0, r]))

	print("1-5. Il primo giro")
	fl.sali(p)
	fl.tratto = fl.get_node(^"Imbarco")
	fl.s = fl.tratto.lunghezza() - 3.0
	check(await _fino(func() -> bool: return ar.in_corso == FiumeArrivi.Arrivo.SOTTO, 8.0), "dopo il bivio 1 arriva da sotto")
	var alto := 0.0
	var buio := 1.0
	for i in 330:
		await get_tree().physics_frame
		alto = maxf(alto, fl._alza)
		for f: Array in casa.acqua.fari:
			buio = minf(buio, f[4])
	check(buio < 0.1, "i fari si spengono (%.2f)" % buio)
	check(alto > 0.03 and alto < 0.1 and absf(fl._alza) < 0.02, "ti alza di %.0f cm e ti posa" % (alto * 100.0))
	check(await _fino(func() -> bool: return ar.in_corso == FiumeArrivi.Arrivo.MANO, 12.0), "poi la mano")
	await _passi(60)
	check(fl.pendenza() > 6.5 and fl.pendenza() < 10.0, "la ciambella pende di %.1f gradi" % fl.pendenza())
	var t0 := Engine.get_physics_frames()
	Input.action_press(&"spray")
	await _fino(func() -> bool:
		p.look_at_point(ar.bordo())
		return ar.in_corso != FiumeArrivi.Arrivo.MANO, 4.0)
	Input.action_release(&"spray")
	check(_eventi[-1][3] == true and fl.artigliate == 0, "col getto lascia, in %.1f s" % ((Engine.get_physics_frames() - t0) / 60.0))
	check(await _fino(func() -> bool: return ar.in_corso == FiumeArrivi.Arrivo.DIETRO, 25.0), "poi da dietro")
	check(casa.giostra.filo.in_corsa, "la lucina corre all'indietro")
	var sq: SqualoFiume = fl.squalo
	check(await _fino(func() -> bool: return sq.stato == SqualoFiume.Stato.ATTACCO, 8.0), "la testa esce")
	Input.action_press(&"spray")
	await _fino(func() -> bool:
		p.look_at_point(sq._muso.global_position)
		return ar.in_corso != FiumeArrivi.Arrivo.DIETRO, 5.0)
	Input.action_release(&"spray")
	check(_eventi[-1][3] == true, "col getto sul muso torna sotto")
	check(await _fino(func() -> bool: return ar.in_corso == FiumeArrivi.Arrivo.DAVANTI, 25.0), "poi davanti, prima del bivio 3")
	var p3 := fl.get_node(^"Paratia3") as ParatiaFiume
	p3.a_destra = true
	await _fino(func() -> bool: return fl.tratto.lunghezza() - fl.s < 3.2, 12.0)
	fl.v = 3.2
	p3.a_destra = false
	var ch: Node3D = casa._chiuse[2][2]
	var giu := float(ch.get_meta(&"y_chiusa"))
	var tc := Engine.get_physics_frames()
	var vicino := INF
	var caduta := -1.0
	for i in 60 * 6:
		await get_tree().physics_frame
		var d := ch.global_position - fl.ciambella()
		d.y = 0.0
		vicino = minf(vicino, d.length())
		if caduta < 0.0 and ch.position.y <= giu + 0.001:
			caduta = (Engine.get_physics_frames() - tc) / 60.0
	check(caduta > 0.4 and caduta < 0.85, "la chiusa cade in %.2f s" % caduta)
	check(vicino > 2.5, "la ciambella non le arriva a meno di %.1f m" % vicino)
	check(fl.tratto.name == &"Uscita" or fl.arrivato, "e si va all'uscita")
	var ordine := _eventi.filter(func(e: Array) -> bool: return e[1]).map(func(e: Array) -> int: return e[0])
	check(ordine == [0, 1, 2, 3], "in quest'ordine: %s" % str(ordine))
	var stretto := INF
	for i in range(2, _eventi.size(), 2):
		stretto = minf(stretto, _eventi[i][2] - _eventi[i - 1][2])
	check(stretto > 2.0, "fra l'uno e l'altro almeno %.1f s" % stretto)

	print("3b. Chi non reagisce alla mano")
	fl.arrivato = false
	fl.load_state({"arrivato": false})
	await _passi(5)
	fl.sali(p)
	fl.giri = 1
	fl.tratto = fl.get_node(^"Giusto1")
	var basso := []
	for k in 3:
		fl.s = 3.0
		ar.in_corso = -1
		ar.comincia(FiumeArrivi.Arrivo.MANO)
		await _fino(func() -> bool: return ar.in_corso < 0 or fl._nel_nero or sq.stato == SqualoFiume.Stato.MORSO, 7.0)
		basso.append(fl.aria_persa)
	check(absf(basso[0] - 0.04) < 0.001 and absf(basso[1] - 0.08) < 0.001, "due artigliate, più giù di 4 cm l'una (%s)" % str(basso))
	check(await _fino(func() -> bool: return fl.morsi == 1, 4.0), "alla terza morde")
	check(await _fino(func() -> bool: return not fl._nel_nero, 6.0) and fl.aria_persa == 0.0 and fl.a_bordo(), "e si riparte sulla ciambella, gonfia")

	print("3c. La mano del bagnino")
	fl.tratto = fl.get_node(^"Giusto1")
	fl.s = 6.0
	ar.in_corso = -1
	ar.comincia(FiumeArrivi.Arrivo.MANO)
	await _passi(40)
	var osso := sq._scheletro.find_bone("mano.L")
	var stacco := [INF, -INF]
	for i in 200:
		await get_tree().process_frame
		var punta := sq._scheletro.global_transform * sq._scheletro.get_bone_global_pose(osso) * SqualoFiume.ARTIGLIO
		var l := fl._ciambella.global_transform.affine_inverse() * punta
		stacco = [minf(stacco[0], l.y - 0.33), maxf(stacco[1], l.y - 0.33)]
	check(sq.squalo.visible and sq._posa == &"mano", "la mano si vede")
	check(stacco[0] > -0.03 and stacco[1] < 0.005, "l'artiglio resta sul vinile mentre la ciambella pende e va (da %.0f a %.0f mm)" % [stacco[0] * 1000.0, stacco[1] * 1000.0])
	ar.lascia(true)
	await _passi(40)
	check(not sq.squalo.visible, "lascia, e scivola giù")

	print("6. Dal secondo giro")
	var fila := []
	ar.comincia_arrivo.connect(func(c: int) -> void: fila.append(c))
	fl.squalo_letale = false
	for k in 9:
		fl.tratto = fl.get_node(^"Giusto1")
		fl.s = 4.0
		fl.giri = 1
		ar.in_corso = -1
		ar._pausa = 0.0
		await _passi(3)
		ar._smetti()
	var doppi := 0
	for i in range(1, fila.size()):
		doppi += 1 if fila[i] == fila[i - 1] else 0
	check(fila.size() == 9 and doppi == 0, "mai due uguali di fila: %s" % str(fila))
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
