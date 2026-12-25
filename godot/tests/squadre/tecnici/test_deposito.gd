extends Node
## Il deposito dei premi nella sala vera, a piedi coi comandi (0.8.0, tappa 1): il furto della tessera davanti al lettore, lo
## scivolo, l'anello fino al covo, la tessera, il canyon nord, il montacarichi e il lettore; e dopo ogni ripartenza la
## tessera è una sola: mai due, mai nessuna.
## CI: {"nome": "Il deposito dei premi a piedi: furto, scivolo, anello, montacarichi, ripartenze"}

const LEVEL := "res://scenes/sala_principale.tscn"
const F := DepositoPremi.PIANO
var _ok := 0
var _ko := 0
var p: Player
var d: DepositoARichiesta
var let: LettoreTessera


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok  " if cond else "FALLITO", msg])


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sala() -> void:
	for i in 1500:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			break
	await _passi(10)
	p = GameState.player
	d = get_tree().current_scene.get_node(^"Risalita/Deposito") as DepositoARichiesta
	let = get_tree().current_scene.get_node(^"Tecnici/Logica/LettoreTessera") as LettoreTessera


func _pronto() -> bool:
	for i in 1500:
		if AttesaZone.e_pronta(DepositoARichiesta.ZONA):
			return true
		await get_tree().process_frame
	return false


func _vai(t: Vector3, massimo := 700) -> bool:
	Input.action_press(&"move_forward")
	var arrivato := false
	for i in massimo:
		var q := t - p.global_position
		if Vector2(q.x, q.z).length() < 0.3:
			arrivato = true
			break
		p.set_look(atan2(-q.x, -q.z), 0.0)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	if not arrivato:
		print("    fermo in ", p.global_position, " andando a ", t)
	return arrivato


func _guarda(q: Vector3) -> void:
	var v := q - p.global_position - Vector3.UP * p.stand_eye_height
	p.set_look(atan2(-v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length()))


func _verso_atteso(w: ParetePeluche, i: int) -> float:
	var v := p.global_position - (w._dati[i]["dove"] as Vector3)
	return wrapf(atan2(v.x, v.z) - float(w._dati[i]["verso"]), -PI, PI)


func _aspetta(c: ContaLei, s: ContaLei.Stato) -> void:
	for i in 60 * 30:
		if c.stato == s:
			return
		await get_tree().physics_frame
	print("    non arriva lo stato ", s, ", è ", c.stato)


func _tessere() -> int:
	return int(p.inventory.get(&"keycard", 0))


func _riparti() -> void:
	GameState.respawn()
	await _passi(5)
	await _sala()
	await _pronto()
	await _passi(5)


func _strada(punti: Array, cosa: String) -> void:
	var ok := true
	for q: Vector3 in punti:
		ok = ok and await _vai(q)
	check(ok, cosa)


func _run() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(LEVEL)
	await _sala()
	check(d != null and d.stanza == null, "all'inizio il deposito non c'è")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.add_item(&"keycard", 1, "Keycard")
	p.teleport(Vector3(-15.0, 0.03, 29.0), 0.0, 0.0)
	GameState.capture_snapshot("Tecnici/Logica/Checkpoint/CheckpointMagazzino", 150, Transform3D(Basis.IDENTITY, Vector3(-15.0, 0.03, 29.0)))
	check(await _pronto(), "si costruisce mentre si gioca")
	await _passi(20)
	check(d.tessera.stato == TesseraRubata.Stato.DA_RUBARE and _tessere() == 1 and not let.enabled, "prima del furto: una tessera, lettore che aspetta")
	check(not d.scivolo.aperto, "la bocca dello scivolo è chiusa")
	for i in 600:
		if p.input_enabled and p.is_on_floor():
			break
		await get_tree().physics_frame
	check(await _vai(Vector3(-17.2, 0, 28.8)), "si arriva davanti alla bocca")
	await _vai(Vector3(-19.5, 0, 28.8), 90)
	check(p.global_position.x > -18.0 and p.global_position.x < -17.4, "e le ante fermano chi ci va contro (x %.2f)" % p.global_position.x)

	print("Il furto")
	await _strada([Vector3(-15.1, 0, 28.0), Vector3(-15.1, 0, 23.5), Vector3(-15.8, 0, 21.6)], "fino al lettore")
	await _passi(5)
	check(d.tessera.stato == TesseraRubata.Stato.RUBATA and _tessere() == 0, "la tessera non c'è più")
	check(let.enabled and not let.aperto, "il lettore si può provare, e la chiede")
	await _passi(300)
	check(d.scivolo.aperto and d.tessera._corpo == null, "l'agnellino è sparito nella bocca")
	await _riparti()
	check(d.tessera.stato == TesseraRubata.Stato.DA_RUBARE and _tessere() == 1, "ripartendo da prima del furto: di nuovo una, da rubare")
	await _strada([Vector3(-15.1, 0, 23.5), Vector3(-15.8, 0, 21.6)], "di nuovo al lettore")
	await _passi(200)
	check(_tessere() == 0, "e di nuovo rubata")

	print("Giù")
	await _strada([Vector3(-15.1, 0, 24.0), Vector3(-15.1, 0, 28.3), Vector3(-17.2, 0, 28.8)], "fino alla bocca")
	await _vai(Vector3(-19.0, 0, 28.8), 200)
	check(p.binario != null or p.global_position.y < -1.0, "si scivola")
	var t := 0
	while p.binario != null and t < 600:
		t += 1
		await get_tree().physics_frame
	await _passi(40)
	check(absf(p.global_position.y - F) < 0.1 and p.global_position.x < -24.0, "in fondo in %.1f s, in piedi sui bancali (%s)" % [t / 60.0, p.global_position])
	await _passi(10)
	await _vai(Vector3(-26.1, 0, 28.8))
	await _passi(3)
	check(int(GameState.snapshot.get("order", 0)) == 162, "checkpoint del canyon")
	await _riparti()
	check(d.tessera.stato == TesseraRubata.Stato.RUBATA and _tessere() == 0 and absf(p.global_position.y - F) < 0.1, "ripartendo da qui: rubata, nessuna in tasca, in piedi")
	check(get_tree().current_scene.get_node(^"Risalita").get(&"fiume") == null, "le stanze del fiume non ci sono, mentre si è giù")
	await _strada([Vector3(-26.1, 0, 26.0), Vector3(-28.8, 0, 26.0), Vector3(-28.8, 0, 29.1), Vector3(-33.0, 0, 29.3), Vector3(-35.7, 0, 29.1)], "canyon e sala fino alla parete")
	check(int(GameState.snapshot.get("order", 0)) == 164, "checkpoint dei premi")

	print("La parete")
	var w := d.stanza.parete
	check(w._dati.size() == 240, "240 peluche (%d)" % w._dati.size())
	await _vai(Vector3(-35.7, 0, 27.2))
	_guarda(Vector3(-32.0, F + 1.5, 25.0))
	await _passi(30)
	var prima: Array = w._dati.map(func(q: Dictionary) -> float: return q["giro"])
	var girati := prima.filter(func(g: float) -> bool: return absf(g) > 0.05).size()
	check(girati > 100, "girato di spalle, le teste si voltano verso di te (%d)" % girati)
	var iv := w._indice_vero()
	check(signf(prima[iv]) != signf(_verso_atteso(w, iv)) , "tranne una")
	_guarda(Vector3(-36.6, F + 1.5, 27.6))
	await _passi(6)
	prima = w._dati.map(func(q: Dictionary) -> float: return q["giro"])
	await _passi(60)
	var cam := get_viewport().get_camera_3d()
	var mosse := 0
	for i in w._dati.size():
		if cam.is_position_in_frustum(w._dati[i]["dove"]) and absf(float(w._dati[i]["giro"]) - float(prima[i])) > 0.001:
			mosse += 1
	check(mosse == 0, "nessuna testa si muove dentro l'inquadratura")
	await _vai(Vector3(-36.0, 0, 26.0), 60)
	await _vai(Vector3(-38.0, 0, 26.0), 60)
	check(p.global_position.x > -36.6, "il buco è chiuso dalla tenda di peluche")
	var qv := w.dove_vero()
	await _vai(Vector3(-35.55, 0, clampf(qv.z, 23.6, 29.4)))
	for i in 200:
		_guarda(qv)
		await get_tree().physics_frame
	if not w.risolta:
		var cam2 := get_viewport().get_camera_3d()
		print("    vero ", w.vero, " a ", qv, ", occhi ", cam2.global_position, ", angolo %.1f" % rad_to_deg((qv - cam2.global_position).angle_to(-cam2.global_basis.z)), ", guardato ", w._guardato, " scatta ", w._scatta)
	check(w.risolta, "davanti a quello vero, guardandolo: salta giù")
	await _strada([Vector3(-35.7, 0, 26.0), Vector3(-38.6, 0, 26.0)], "la tenda è caduta, si entra nel covo")
	check(int(GameState.snapshot.get("order", 0)) == 166, "checkpoint del covo")

	print("Il covo")
	var presa := d.stanza.covo.cassetta.get_node_or_null(^"TesseraRitrovata") as Pickup
	check(presa != null and not presa.enabled, "la tessera è nella cassetta, dentro la gabbia")
	d.stanza.covo.paletta.water_hit.emit(1.0, Vector3.ZERO, Vector3.LEFT)
	d.stanza.covo.apri()
	await _passi(220)
	check(d.stanza.covo.e_scesa() and presa.enabled, "un getto sulla paletta: la cassetta scende")
	await _strada([Vector3(-39.0, 0, 23.9)], "fino in fondo alla rulliera")
	presa.interact(p)
	await _passi(3)
	check(d.tessera.stato == TesseraRubata.Stato.RIPRESA and _tessere() == 1, "ripresa: una")
	check(int(GameState.snapshot.get("order", 0)) == 167, "e il checkpoint è scattato")
	await _riparti()
	check(d.tessera.stato == TesseraRubata.Stato.RIPRESA and _tessere() == 1 and p.global_position.x < -37.0, "morendo dopo: nel covo, con la tessera in tasca")
	check(d.stanza.parete.risolta and d.stanza.covo.cassetta.get_node_or_null(^"TesseraRitrovata") == null, "la parete resta aperta, la cassetta è vuota")

	print("Su")
	await _passi(20)
	var conta := d.stanza.conta
	check(conta.attiva, "lei comincia a contare")
	await _aspetta(conta, ContaLei.Stato.CONTA)
	await _strada([Vector3(-38.4, 0, 21.5), Vector3(-34.6, 0, 21.4)], "mentre conta: dietro il primo riparo")
	await _aspetta(conta, ContaLei.Stato.CERCA)
	check(not conta.lo_vede(p), "dietro il riparo non si è visti")
	await _aspetta(conta, ContaLei.Stato.CONTA)
	check(conta.finte == 0, "e infatti non trova nessuno")
	await _strada([Vector3(-33.3, 0, 21.5)], "allo scoperto")
	await _aspetta(conta, ContaLei.Stato.CERCA)
	check(conta.lo_vede(p), "allo scoperto si è visti")
	await _aspetta(conta, ContaLei.Stato.FINTA)
	check(conta.finte == 1 and not GameState.is_dying, "la prima volta fa finta di niente")
	await _aspetta(conta, ContaLei.Stato.CONTA)
	await _strada([Vector3(-29.0, 0, 21.5), Vector3(-27.7, 0, 22.0), Vector3(-27.6, 0, 23.2), Vector3(-23.0, 0, 23.2), Vector3(-21.4, 0, 21.5), Vector3(-19.45, 0, 21.5)], "passerella nord, canyon nord, montacarichi")
	t = 0
	while d.montacarichi.stato != Montacarichi.Stato.FERMO_SU and t < 1200:
		t += 1
		await get_tree().physics_frame
	await _passi(70)
	check(absf(p.global_position.y) < 0.1, "su in %.1f s (y %.2f)" % [t / 60.0, p.global_position.y])
	await _strada([Vector3(-16.6, 0, 21.5), Vector3(-16.3, 0, 21.3)], "fuori, davanti al lettore")
	check(let.can_interact(p), "il lettore la prende")
	let.interact(p)
	await _passi(5)
	check(let.aperto, "verde")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
