extends Node
## LA STRADA DELLA 0.8.0, dal risveglio al titolo finale, col giocatore vero e con tutto acceso come nel gioco: show, rapide,
## labirinto dei cieli, deposito, conta, stazione. Cammina coi tasti, aspira e spruzza l'acqua che trova, preme E guardando le
## cose, risolve gli enigmi. Non si spegne niente e dentro una zona non si teletrasporta nessuno.
## Quattro tratti: ognuno comincia dal salvataggio SU DISCO scritto dal tratto prima, con «Continua» vero (la schermata di
## caricamento). Quello che non si gioca è scritto nel log con «scorciatoia:» e contato in fondo.
## Se ci si ferma, dice dove, contro che cosa, e si va avanti dal tratto dopo solo se il suo salvataggio c'è.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_strada_080.gd [tratto=1..4]
##   con tratto=N si fa solo quello, dal salvataggio lasciato dall'ultimo giro (user://strada_080/dopo_N-1.json).

const LEVEL := "res://scenes/sala_principale.tscn"
const PASSI := preload("res://tests/strada_passi.gd")
const CARTELLA := "user://strada_080/"
const INTERNI := Vector3(-9.7, 0.0, 40.9)
const TRATTI := ["dal risveglio alla sala pompe", "le rapide, il fiume, il labirinto, l'infermeria, le pozze", "i camerini, lo show, il deposito, la serranda",
	"la sala morta, la torre, il tunnel, il titolo"]

var s: PASSI
var level: Node
var tec: Node3D
var ris: Node3D
var _ok := 0
var _ko := 0
var _scorciatoie := 0
var _morti := 0
var _checkpoint: Array[String] = []
var _fermo := false
var p: Player:
	get:
		return s.p


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		_fermo = true
		printerr("  FALLITO ", cosa)


func scorciatoia(cosa: String) -> void:
	_scorciatoie += 1
	print("  (scorciatoia: %s)" % cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	s = PASSI.new(self, check)
	GameState.checkpoint_reached.connect(func(id: Variant) -> void:
		_checkpoint.append(String(id.get_file()))
		print("  · checkpoint %s, a %s" % [id, _tempo()]))
	GameState.player_died.connect(func(causa: Variant) -> void:
		_morti += 1
		printerr("  FALLITO morto (%s) in %s" % [causa, p.global_position.snapped(Vector3.ONE * 0.1) if p else "?"])
		_ko += 1)
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	var solo := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("tratto="):
			solo = int(a.trim_prefix("tratto="))
	for n in range(1, 5):
		if solo > 0 and n != solo:
			continue
		print("\n== TRATTO %d: %s" % [n, TRATTI[n - 1]])
		_fermo = false
		if not await _comincia(n):
			break
		await call("_tratto_%d" % n)
		_salva(n)
	print("\nCheckpoint: %s" % ", ".join(_checkpoint))
	print("Scorciatoie: %d. Morti: %d. Tempo di gioco: %s" % [_scorciatoie, _morti, _tempo()])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko else 0)


func _tempo() -> String:
	return "%d:%02d" % [int(GameState.tempo_gioco) / 60, int(GameState.tempo_gioco) % 60]


## Il tratto 1 è una nuova partita; gli altri sono «Continua» dal file del tratto prima.
func _comincia(n: int) -> bool:
	if n == 1:
		GameState.reset_progress()
		get_tree().change_scene_to_file(LEVEL)
	else:
		var f := CARTELLA + "dopo_%d.json" % (n - 1)
		if not FileAccess.file_exists(f):
			check(false, "manca il salvataggio del tratto %d (%s)" % [n - 1, f])
			return false
		DirAccess.copy_absolute(f, GameState.SAVE_PATH)
		if not GameState.continue_from_disk():
			check(false, "dal salvataggio del tratto %d non si riparte" % (n - 1))
			return false
	return await _aspetta_sala()


func _aspetta_sala() -> bool:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and c.scene_file_path == LEVEL and p and p.is_inside_tree() and not GameState.is_restoring() and p.input_enabled:
			break
	level = get_tree().current_scene
	tec = level.get_node_or_null(^"Tecnici") as Node3D if level else null
	ris = level.get_node_or_null(^"Risalita") as Node3D if level else null
	check(p != null and tec != null and p.input_enabled, "si gioca, in %s (%.0f s di attesa)" % [
			p.global_position.snapped(Vector3.ONE * 0.01) if p else "?", (Time.get_ticks_msec() - t0) / 1000.0])
	return not _fermo


func _salva(n: int) -> void:
	var d := GameState.salvataggio()
	check(not d.is_empty(), "sul disco c'è il salvataggio (%s, ordine %s)" % [d.get("checkpoint", "?"), d.get("order", "?")])
	if not d.is_empty() and not _fermo:
		DirAccess.copy_absolute(GameState.SAVE_PATH, CARTELLA + "dopo_%d.json" % n)


func _acqua() -> float:
	return p.water_pack.tank_amount


# --- 1. Dal risveglio alla sala pompe -----------------------------------------------------------------------------

func _tratto_1() -> void:
	var interni := level.get_node(^"Interni") as Node3D
	var qui := func(q: Vector3) -> Vector3: return q + INTERNI
	print("Gli interni")
	if not await s.vai("dal corridoio del risveglio agli spogliatoi", [Vector3(4.3, 0, 39.6), Vector3(-2.9, 0, 39.6), Vector3(-2.9, 0, 37.0)]):
		return
	if not await s.vai("dentro lo stanzino", [Vector3(-1.5, 0, 34.0), Vector3(-1.0, 0, 32.45), Vector3(2.5, 0, 32.45), Vector3(3.6, 0, 32.47)]):
		return
	await s.prendi_zaino(level)
	if _fermo or not await s.vai("al lavapiedi", [Vector3(2.5, 0, 32.45), Vector3(-1.0, 0, 32.45), Vector3(-0.45, 0, 31.2), Vector3(0, 0, 29.3)]):
		return
	var lavapiedi: Vector3 = qui.call(Vector3(9.7, -0.1, -13.2))
	check(await s.aspira(lavapiedi, 19.9), "la tanica si riempie dal lavapiedi (%.1f l)" % _acqua())
	if not await s.vai("davanti al tornello", [Vector3(0, 0, 26.6), Vector3(0.5, 0, 24.95)]):
		return
	var pulsante := interni.get_node(^"Meccanismi/PulsanteTornello") as WaterButton
	check(await s.spruzza(pulsante, func() -> bool: return pulsante.powered, 5.0), "il getto dal vetro rotto preme il pulsante del tornello")
	if not await s.vai("oltre il tornello", [Vector3(0, 0, 25.0), Vector3(0.6, 0, 23.3)]):
		return
	var turbina := interni.get_node(^"Meccanismi/TurbinaSaracinesca") as Turbine
	var porta := interni.get_node(^"Meccanismi/Saracinesca") as Saracinesca
	for giro in 5:
		await s.spruzza(turbina, func() -> bool: return porta.is_open or _acqua() < 0.05, 12.0)
		await s.finche(func() -> bool: return porta.is_open, 3.0)
		if porta.is_open:
			break
		print("  (saracinesca a %.2f: si torna a prendere acqua)" % float(porta.get(&"open_amount")))
		if not await s.vai("al lavapiedi e ritorno, %d" % (giro + 1), [Vector3(0, 0, 25.0), Vector3(0, 0, 26.6), Vector3(0, 0, 29.3)]):
			return
		await s.aspira(lavapiedi, 19.9)
		if not await s.vai("di nuovo alla turbina", [Vector3(0, 0, 26.6), Vector3(0, 0, 25.0), Vector3(0.6, 0, 23.3)]):
			return
	check(porta.is_open, "la turbina alza la saracinesca")
	if _fermo or not await s.chinato("accovacciati sotto la saracinesca che si è inceppata", [Vector3(0, 0, 21.5), Vector3(0, 0, 20.3), Vector3(0, 0, 18.5)]):
		return
	if not await s.vai("nella sala, fino alla statua", [Vector3(0, 0, 14.4)]):
		return

	print("La sala: la piscina a onde")
	if not await s.trova("al bordo della piscina", Vector3(7.35, 0, 2.0)):
		return
	var pozza := level.get_node(^"Piscina/Pozza") as WaterTank
	var svuota := level.get_node(^"Piscina/SvuotaPiscina") as PiscinaOnde
	var pieni := 0
	while pozza.fill > 0.001 and pieni < 9:
		s.guarda(Vector3(13.0, 0.5, 2.0))
		await s.passi(20)
		Input.action_press(&"spray")
		await s.finche(func() -> bool: return _acqua() < 0.05, 14.0)
		Input.action_release(&"spray")
		s.guarda(Vector3(6.5, -1.5, 2.0))
		await s.passi(20)
		Input.action_press(&"suck")
		await s.finche(func() -> bool: return _acqua() > 19.95 or pozza.fill <= 0.001 or bool(svuota.get(&"scola")), 10.0)
		Input.action_release(&"suck")
		pieni += 1
		if bool(svuota.get(&"scola")):
			await s.finche(func() -> bool: return pozza.fill <= 0.001, 6.0)
	check(pozza.fill <= 0.001, "la piscina si svuota aspirando dal bordo e buttando fuori (%d pieni, restano %.1f l nella tanica)" % [pieni, _acqua()])
	if _fermo or not await s.vai("giù nella piscina vuota", [Vector3(5.6, 0, 2.0)]):
		return
	scorciatoia("i tre giocattoli sui loro cerchi: test_enigma_giocattoli")
	(level.get_node(^"Piscina/EnigmaGiocattoli") as EnigmaGiocattoli).metti_al_posto()
	var bottone := level.get_node(^"Piscina/PulsantePortello") as WaterButton
	var portello := level.get_node(^"Piscina/Portello")
	check(await s.finche(func() -> bool: return bottone.enabled, 8.0), "coi piatti scesi il pulsante della botola si accende")
	await s.passi(200)
	if not await s.trova("davanti al pulsante", Vector3(1.6, -2.2, 0.9)):
		return
	check(await s.spruzza(bottone, func() -> bool: return bottone.powered or bool(portello.get(&"is_open")), 6.0), "il getto preme il pulsante")
	check(await s.finche(func() -> bool: return bool(portello.get(&"is_open")), 8.0), "e il portello si apre")
	await s.passi(60)
	if _fermo or not await s.trova("intorno al buco, dal lato della scala", Vector3(0.0, -2.2, 3.4)):
		return
	p.set_look(0.0, deg_to_rad(-60.0))
	Input.action_press(&"move_forward")
	check(await s.finche(func() -> bool: return not p.is_on_ladder() and p.is_on_floor() and p.global_position.y < -8.5, 18.0),
		"giù per la scala del pozzo (y %.2f)" % p.global_position.y)
	Input.action_release(&"move_forward")
	if _fermo or not await s.vai("la camera delle onde e il tunnel fino alla sala pompe", [tec.to_global(Vector3(4.0, 0, 0.3)), tec.to_global(Vector3(16.0, 0, 0.3)),
			tec.to_global(Vector3(23.0, 0, 0.0)), tec.to_global(Vector3(27.0, 0, 0.0)), tec.to_global(Vector3(31.0, 0, 0.0))]):
		return

	print("La sala pompe")
	var r: RisveglioSalaPompe = level.get(&"risveglio")
	for i in 3:
		var t := r.turbine[i] as Turbine
		if not await _acqua_dalle_pompe(i):
			return
		var c := tec.to_local(t.global_position)
		if not await _nella_sala_pompe("alla turbina %d" % (i + 1), Vector3(c.x, 0.0, c.z + 2.4)):
			return
		await s.spruzza(t, func() -> bool: return r.avviate > i, 8.0)
		check(await s.finche(func() -> bool: return r.avviate > i, 3.0), "la turbina %d avvia la sua pompa" % (i + 1))
		if _fermo:
			return
	if not await _acqua_dalle_pompe(3) or not await _nella_sala_pompe("davanti alla leva dietro la grata", Vector3(43.6, 0.0, -4.4)):
		return
	var leva := r.leva
	var punto_leva := tec.to_global((tec.get_node(^"Marker/marker_leva") as Node3D).position + Vector3(0, 0.45, 0))
	var finto := Node3D.new()
	level.add_child(finto)
	finto.global_position = punto_leva
	check(await s.spruzza(finto, func() -> bool: return leva.abbassata, 6.0), "il getto tira giù la leva grande")
	finto.queue_free()
	check(await s.finche(func() -> bool: return not r.porta.bloccata and GameState.luci == GameState.Luci.BLACKOUT and p != null and p.input_enabled, 40.0), "il risveglio: il lampo, il buio, la porta si sblocca")
	check(await s.finche(func() -> bool: return String(GameState.snapshot.get("checkpoint", "")).ends_with("CheckpointRisveglio"), 40.0), "e il gioco salva")


## A riempire la tanica alla vasca di raccolta, da qualunque lato della sala.
func _acqua_dalle_pompe(k: int) -> bool:
	if not await _nella_sala_pompe("alla vasca di raccolta, %d" % (k + 1), Vector3(36.5, 0.0, 3.1)):
		return false
	check(await s.aspira(tec.to_global(Vector3(36.5, -0.15, 1.2))), "la tanica si riempie (%.1f l)" % _acqua())
	return not _fermo


## Nella sala pompe (coordinate dei tecnici), girando intorno alla vasca in mezzo.
func _nella_sala_pompe(nome: String, meta: Vector3) -> bool:
	return await s.trova(nome, tec.to_global(meta))


func _tratto_2() -> void:
	check(false, "da scrivere")


func _tratto_3() -> void:
	check(false, "da scrivere")


func _tratto_4() -> void:
	check(false, "da scrivere")
