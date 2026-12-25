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
	# (come per chi gioca: molte cose nei test si spengono da sole, e la strada con loro spente non è la strada)
	Game.come_nel_gioco = true
	Regista.attivo = true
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
		var f := CARTELLA + ("dopo_%d.json" % (n - 1) if OS.get_environment("PEZZO") == "" else "ultimo_%d.json" % n)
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
	check(await s.finche(func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 20.0), "e si vede: il velo nero si è tolto")
	return not _fermo


func _salva(n: int) -> void:
	var d := GameState.salvataggio()
	DirAccess.copy_absolute(GameState.SAVE_PATH, CARTELLA + "ultimo_%d.json" % n)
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


# --- 2. Rapide, fiume, labirinto, infermeria, pozze ----------------------------------------------------------------

func _tratto_2() -> void:
	if _salta_a("rapide") and not (await _alle_rapide() and await _rapide()):
		return
	if await _al_fiume() and await _fiume() and await _labirinto() and await _infermeria() and await _pozze():
		await _alla_porta_degli_artisti()


func _mt(nome: String) -> Vector3:
	return tec.to_global((tec.get_node("Marker/" + nome) as Node3D).position)


func _alle_rapide() -> bool:
	print("Dalla sala pompe al raccordo")
	var porta := tec.get_node(^"Logica/SalaPompe/Maniglione") as PortaManiglione
	if not await s.trova("alla porta del ponte", _mt("marker_porta_ponte")):
		return false
	await s.usa(porta, func() -> bool: return porta.is_open, 2, 200)
	check(await s.finche(func() -> bool: return porta.is_open, 60.0), "col maniglione la porta si apre")
	if _fermo or not await s.vai("su per le due rampe del raccordo", [tec.to_global(Vector3(47.4, 0, 1.4)), tec.to_global(Vector3(51.6, 0, 1.4)),
			tec.to_global(Vector3(51.6, 0, 0.6)), tec.to_global(Vector3(51.6, 3.625, -6.2)), tec.to_global(Vector3(51.6, 3.625, -7.8))]):
		return false
	var inn := level.get_node(^"60_rapide_innesto") as InnestoRapide
	await s.usa(inn.porta_l1, func() -> bool: return inn.porta_l1.is_open, 2, 200)
	check(await s.finche(func() -> bool: return inn.porta_l1.is_open and inn.rapide != null, 30.0), "la porta tiepida si apre sulle rapide")
	return not _fermo


func _rapide() -> bool:
	print("Le rapide")
	var inn := level.get_node(^"60_rapide_innesto") as InnestoRapide
	var z := inn.rapide
	if not await s.salta("dalla porta alla pedana", z, [Vector3(2.6, 0, 0.2), Vector3(2.6, 0, 3.0), Vector3(7.4, 0.6, 3.2), Vector3(10.8, 0.6, 0.6)]):
		return false
	check(await s.finche(func() -> bool: return z.lezione.fatta, 25.0), "la lezione della riga del sale")
	if _fermo or not await s.salta("gli scogli fino a R5", z, PiantaRapide.strada("CUBO")):
		return false
	check(await s.finche(func() -> bool: return z.traghetto.fase == TraghettoRapide.Fase.OFFRE, 30.0), "lei spinge il gommone fino allo scoglio")
	if _fermo or not await s.salta("sul gommone", z, [z.to_local(z.traghetto.gommone.global_position + Vector3.UP * 0.5)]):
		return false
	check(await s.finche(func() -> bool: return z.traghetto.fase == TraghettoRapide.Fase.FINITO, 20.0), "e porta di là")
	if _fermo or not await s.salta("dal gommone al bivio, la cengia", z, [PiantaRapide.scoglio("F0")] + Array(PiantaRapide.strada("ALTA"))):
		return false
	if not await s.salta("la gola fino in fondo", z, [Vector3(33.9, -1.35, 19.6), Vector3(31.9, -1.6, 22.4), Vector3(28.2, -2.1, 24.3), Vector3(25.0, -2.4, 25.4)]):
		return false
	print("  (gola: le pozze chiuse sono %d)" % z.gola.chiuse())
	await s.cammina(z.to_global(Vector3(19.5, -2.4, 25.2)), 6.0)
	check(await s.finche(func() -> bool: return z.giro.seduto, 40.0), "cade il sole e ci si ritrova seduti sul gommone giallo")
	check(await s.finche(func() -> bool: return z.giro._slacci.enabled, 90.0), "il gorgo e il nastro portano in cima")
	await s.usa(z.giro._slacci, func() -> bool: return not z.giro.seduto, 4, 40)
	check(not z.giro.seduto, "si slaccia la cintura con E")
	await s.passi(30)
	if _fermo or not await s.vai("sulla terrazza fino alla porta", [z.to_global(Vector3(4.0, 3.6, -7.2)), z.to_global(Vector3(1.0, 3.6, -7.08))]):
		return false
	await s.usa(inn.porta_t, func() -> bool: return inn.porta_t.is_open, 2, 200)
	check(await s.finche(func() -> bool: return inn.porta_t.is_open, 90.0), "la porta della terrazza si apre sul raccordo")
	return not _fermo


## Per chi prova a mano: con PEZZO=fiume nell'ambiente il tratto comincia dal suo pezzo (e dal salvataggio di allora).
func _salta_a(_pezzo: String) -> bool:
	return OS.get_environment("PEZZO") == ""


func _mr(nome: String) -> Vector3:
	return (ris.get_node("Marker/" + nome) as Node3D).global_position


func _al_fiume() -> bool:
	print("Il corridoio C2 e la scala del fiume")
	if OS.get_environment("PEZZO") != "":
		var inn := level.get_node(^"60_rapide_innesto") as InnestoRapide
		await s.trova("sulla terrazza", inn.rapide.to_global(Vector3(1.0, 3.6, -7.08)))
		await s.usa(inn.porta_t, func() -> bool: return inn.porta_t.is_open, 2, 200)
		await s.finche(func() -> bool: return inn.porta_t.is_open, 90.0)
	if not await s.vai("dalla terrazza alla porta di servizio", [tec.to_global(Vector3(44.55, 7.25, -7.8)), tec.to_global(Vector3(44.55, 7.25, -5.1)), _mr("PortaC2")]):
		return false
	if not await s.vai("giù per la scala fino al capannone", [_mr("CimaScalaFiume"), _mr("FondoScalaFiume"), _mr("PortaFiume")]):
		return false
	check(ris.get(&"fiume") != null, "il fiume è caricato")
	return not _fermo


func _fiume() -> bool:
	print("Il fiume lento, con lo squalo")
	var casa := ris.get_node(^"Fiume") as Node3D
	var f := casa.get_node(^"FiumeLento") as FiumeLento
	if not await s.vai("nel capannone, accanto al bagnino in coda, fino all'imbarco", [(casa.get_node(^"Marker/Ingresso") as Node3D).global_position,
			(casa.get_node(^"Marker/FineFila") as Node3D).global_position, (casa.get_node(^"Marker/Imbarco") as Node3D).global_position], 25.0):
		return false
	await s.usa(f.get_node(^"Ciambella/Sali") as Node3D, func() -> bool: return f.a_bordo())
	check(f.a_bordo(), "si sale sulla ciambella con E")
	if _fermo:
		return false
	var fuori := [false, 0]
	f.uscito.connect(func() -> void: fuori[0] = true, CONNECT_ONE_SHOT)
	f.morso_dallo_squalo.connect(func() -> void: fuori[1] += 1)
	var p1 := f.get_node(^"Paratia1") as ParatiaFiume
	var p3 := f.get_node(^"Paratia3") as ParatiaFiume
	var sq := f.squalo as SqualoFiume
	var arrivi: FiumeArrivi = casa.get(&"giostra").arrivi
	var tratti := []
	for i in 60 * 420:
		await get_tree().physics_frame
		if fuori[0] or p == null:
			break
		if tratti.is_empty() or tratti.back() != String(f.tratto.name):
			tratti.append(String(f.tratto.name))
		var mira := Vector3.INF
		if sq.stato == SqualoFiume.Stato.ATTACCO:
			mira = (sq.get(&"_muso") as Node3D).global_position
		elif arrivi.in_corso == FiumeArrivi.Arrivo.MANO:
			mira = (arrivi.get_node(^"ManoSulBordo") as Node3D).global_position
		elif p1.attiva and p1.a_destra and _si_vede(p1.posizione_bersaglio, 18.0):
			mira = p1.posizione_bersaglio
		elif p3.attiva and p3.a_destra and _si_vede(p3.posizione_bersaglio, 18.0):
			mira = p3.posizione_bersaglio
		if mira != Vector3.INF:
			Input.action_release(&"suck")
			p.look_at_point(mira)
			Input.action_press(&"spray")
			continue
		Input.action_release(&"spray")
		# (niente da colpire: si beve dal fiume. Nella Galleria della nanna non si muove lo sguardo)
		if String(f.tratto.name) != "Uscita" and _acqua() < 16.0 and f.a_bordo():
			var avanti := f.tratto.direzione(f.s)
			p.look_at_point(p.global_position + avanti.cross(Vector3.UP) * 1.6 + Vector3.DOWN * 0.6)
			Input.action_press(&"suck")
		else:
			Input.action_release(&"suck")
	s.molla()
	await s.passi(30)
	check(fuori[0] and p.is_on_floor() and absf(p.global_position.y + 5.4) < 0.15, "in ciambella fino all'approdo (tratti %s, morsi %d, acqua %.0f l)" % [tratti, fuori[1], _acqua()])
	return not _fermo


func _si_vede(q: Vector3, entro := 30.0) -> bool:
	if p.get_eye_position().distance_to(q) > entro:
		return false
	var r := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.get_eye_position(), q, Layers.WORLD, [p.get_rid()]))
	return r.is_empty() or r.position.distance_to(q) < 0.6


func _labirinto() -> bool:
	var casa := ris.get_node(^"Fiume") as Node3D
	if casa.get(&"labirinto") == null:
		check(false, "il labirinto dei cieli non c'è")
		return false
	return await s.vai("il labirinto dei cieli", LabirintoCieli.a_piedi().map(func(q: Vector3) -> Vector3: return casa.to_global(q)))


func _infermeria() -> bool:
	print("L'infermeria")
	var inf := ris.get_node(^"Infermeria") as Node3D
	var porta := ris.get_node(^"Fiume/Marker/PortaPersonale") as Node3D
	if not await s.vai("per la porta del personale, dentro l'infermeria", [porta.global_position + porta.global_basis.z * 0.8,
			porta.global_position - porta.global_basis.z * 1.5, inf.to_global(Vector3(1.6, 0, 3.6)), inf.to_global(Vector3(1.8, 0, 1.6)), inf.to_global(Vector3(1.4, 0, 0.4))]):
		return false
	var inter := inf.get_node(^"Interruttore") as WaterButton
	check(await s.spruzza(inter, func() -> bool: return inter.powered, 6.0), "il getto sull'interruttore: torna la luce (restano %.1f l)" % _acqua())
	if _fermo or not await s.trova("allo schedario", inf.to_global(Vector3(-1.9, 0.0, -0.9))):
		return false
	var giusto: CassettoSchedario
	for c in inf.find_children("Cassetto*", "CassettoSchedario", false, false):
		if (c as CassettoSchedario).adesivo:
			giusto = c
	check(await s.usa(giusto, func() -> bool: return giusto.aperto), "il cassetto con l'adesivo rosa")
	await s.passi(60)
	var radio := giusto.find_child("Radiografia", true, false) as Pickup
	check(await s.usa(radio, func() -> bool: return p.has_item(&"radiografia")), "la radiografia")
	var neg := inf.get_node(^"Negatoscopio") as Negatoscopio
	if _fermo or not await s.trova("al negatoscopio", inf.to_global(Vector3(0.3, 0.0, -1.6))):
		return false
	check(await s.usa(neg, func() -> bool: return neg.con_radiografia), "la radiografia appoggiata: si contano i puntini")
	var codice := neg.gruppi_visibili()
	var cassa := inf.get_node(^"Cassaforte") as CassaforteRotelle
	if _fermo or not await s.trova("alla cassaforte", inf.to_global(Vector3(2.3, 0.0, -1.05))):
		return false
	for i in 3:
		await s.usa(cassa.rotella(i), func() -> bool: return cassa.aperta_ora or cassa.cifre[i] == codice[i], 14, 12)
	check(cassa.aperta_ora, "le rotelle su %s aprono la cassaforte" % codice)
	await s.passi(140)
	var card := inf.get_node(^"Keycard") as Pickup
	check(await s.usa(card, func() -> bool: return p.has_item(&"keycard")), "la tessera")
	check(await s.finche(func() -> bool: return bool(inf.get(&"porta_nord_aperta")), 12.0), "la porta nord si spalanca")
	await s.passi(170)
	return not _fermo


func _pozze() -> bool:
	print("La stanza delle pozze")
	var inf := ris.get_node(^"Infermeria") as Node3D
	var st := ris.get_node(^"StanzaPozze") as Node3D
	var e := st.get_node(^"EnigmaPozze") as EnigmaPozze
	if not await s.trova("alla porta nord", inf.to_global(Vector3(-2.2, 0, -2.4))):
		return false
	if not await s.vai("nella stanza delle pozze", [inf.to_global(Vector3(-2.2, 0, -3.8)), st.to_global(Vector3(0, 0, 3.4))]):
		return false
	for c: String in EnigmaPozze.GIUSTI:
		var t: WaterTank = null
		for q: WaterTank in e.pozze_del_colore(c):
			if t == null or q.position.z > t.position.z:
				t = q
		var davanti := e.to_global(Vector3(e.to_local(t.global_position).x, 0.0, e.passo * 2.5 + 0.6))
		if not await s.trova("davanti a una pozza %s" % c, davanti):
			return false
		Input.action_press(&"suck")
		for i in 60 * 4:
			if c in e.svuotando or c in e.tolti:
				break
			p.look_at_point(Vector3(t.global_position.x, t.get_surface_global_y(), t.global_position.z))
			await get_tree().physics_frame
		await s.passi(12)
		Input.action_release(&"suck")
		check(await s.finche(func() -> bool: return c in e.tolti, 10.0), "le pozze %s si svuotano" % c)
		if _fermo:
			return false
	check(await s.finche(func() -> bool: return e.stato == EnigmaPozze.Stato.RISOLTO, 5.0), "i tre colori giusti: la porta stagna si apre")
	if _fermo or not await s.trova("intorno alle pozze fino alla porta stagna", st.to_global(Vector3(-1.7, 0, -3.4))):
		return false
	await s.passi(90)
	return await s.vai("su per la scala di servizio fino a C3", [st.to_global(Vector3(-1.7, 0, -5.4)),
			Vector3(_mr("CimaScala").x, 0, st.to_global(Vector3(0, 0, -5.4)).z), _mr("CimaScala"), _mr("PortaC3")])


func _alla_porta_degli_artisti() -> void:
	print("La porta degli artisti")
	if not await s.trova("davanti alla porta", ZonaQuinte.PORTA + Vector3(0.0, 0.0, -1.1)):
		return
	check(await s.finche(func() -> bool: return AttesaZone.e_pronta(&"show_quinte"), 90.0), "le quinte si caricano")
	await s.passi(90)
	await s.vai("nei camerini", [Vector3(-18.9, 0, 41.6)])
	check(int(GameState.snapshot.get("order", 0)) == int(QuinteShow.ORDINI["porta"]), "e il gioco salva dietro la porta")


# --- 3. Camerini, teatro d'ombre, vasca dello show, deposito, serranda ----------------------------------------------

func _tratto_3() -> void:
	var da := OS.get_environment("PEZZO")
	if da == "":
		if not (await _camerini() and await _teatro_ombre()):
			return
	if da == "" or da == "vasca":
		if not await _vasca_show():
			return
	if await _ritorno_in_c3():
		await _deposito_e_serranda()


func _camerini() -> bool:
	print("I camerini e la tana")
	return await s.vai("i camerini, i costumi, la tana, fino alla platea del teatro d'ombre", [Vector3(-19.2, 0, 42.1), Vector3(-26, 0, 42.1), Vector3(-32.4, 0, 42.1),
			Vector3(-34.0, 0, 42.6), Vector3(-34.0, 0, 44.75), Vector3(-34.0, 0, 46.3), Vector3(-40.3, 0, 46.4), Vector3(-40.8, 0, 47.0), Vector3(-42.6, 0, 47.0),
			Vector3(-44.6, 0, 46.62), Vector3(-46.9, 0, 46.5), Vector3(-46.9, 0, 44.8)], 12.0)


func _teatro_ombre() -> bool:
	print("Il teatro d'ombre")
	var q := (ris as RisalitaGioco).quinte.quinte as QuinteShow
	var g := q.regola
	if not await s.trova("alla sedia da grandi", q.to_global(Vector3(0.0, TeatroOmbre.PLATEA, 12.5))):
		return false
	await s.usa(q._siediti, func() -> bool: return q.stato_recita > 0)
	check(q.stato_recita == 1, "ci si siede e lo spettacolo d'ombre comincia")
	check(await s.finche(func() -> bool: return q.stato_recita == 2, 240.0), "lo spettacolo finisce")
	if _fermo or not await s.trova("alla corsia", Vector3(-45.8, -0.36, 39.0)):
		return false
	if not await s.vai("su per la corsia fino alla passerella", [Vector3(-45.8, 0, 31.2), q.to_global(TeatroOmbre.passerella(OmbraEsca.SEGNI[0]))]):
		return false
	check(await s.finche(func() -> bool: return g.stato == OmbraEsca.Stato.SEGNO, 8.0), "sul primo segno, nella luce")
	for i in 2:
		check(await s.finche(func() -> bool: return g.stato == OmbraEsca.Stato.BUIO, 60.0), "la luce si spegne")
		await _passerella(q, OmbraEsca.SEGNI[i + 1])
		check(await s.finche(func() -> bool: return g.segno == i + 1 and g.stato != OmbraEsca.Stato.BUIO, 8.0), "al segno %d prima di lei" % (i + 2))
		if _fermo:
			return false
	check(await s.finche(func() -> bool: return g.stato == OmbraEsca.Stato.SFILATA, 14.0), "la sfilata")
	for i in 60 * 30:
		if g.stato != OmbraEsca.Stato.SFILATA or p == null:
			break
		await _passerella(q, g.passo_faro, 0.2)
		await s.passi(1)
	check(g.stato == OmbraEsca.Stato.TRADIMENTO, "poi il faro tradisce")
	await s.passi(30)
	await _passerella(q, TeatroOmbre.LUNGA)
	Input.action_press(&"move_forward")
	var palco := q.to_global(Vector3(-4.2, 0, -1.2))
	await s.finche(func() -> bool:
		if p:
			p.look_at_point(Vector3(palco.x, p.get_eye_position().y, palco.z))
		return g.stato == OmbraEsca.Stato.PALCO or GameState.is_dying, 15.0)
	s.molla()
	check(g.stato == OmbraEsca.Stato.PALCO and not GameState.is_dying, "sul palco, vivo")
	if _fermo or not await s.trova("al centro del palco", q.to_global(SiparioBagnato.POSTO)):
		return false
	var sip := q.sipario
	check(await s.finche(func() -> bool: return sip.fase == SiparioBagnato.Fase.PRONTO, 30.0), "i cartoni scendono e resta la boa")
	print("  (acqua nella tanica: %.1f l)" % _acqua())
	check(await s.spruzza(sip.boa, func() -> bool: return sip.fase >= SiparioBagnato.Fase.CEDE, 8.0), "il getto sulla boa: dietro la stoffa c'è lei, e il nodo cede")
	check(await s.finche(func() -> bool: return sip.fase == SiparioBagnato.Fase.FINITO, 10.0), "il sipario si apre")
	if _fermo or not await s.trova("dietro il telo e su per la scala delle orme", Vector3(-48.0, 2.6, 22.1)):
		return false
	var z := (ris as RisalitaGioco).vasca_show
	check(await s.finche(func() -> bool: return z.vasca != null and AttesaZone.e_pronta(ZonaVasca.ZONA), 120.0), "la vasca dello show è pronta dietro la porta")
	return not _fermo and await s.vai("nella tribuna", [Vector3(-48.0, 2.6, 20.2)])


## Lungo la passerella del teatro fino a [param s1].
func _passerella(q: QuinteShow, s1: float, limite := 20.0) -> void:
	var t := 0.0
	while t < limite and p and not GameState.is_dying:
		var qui: Array = TeatroOmbre.dove(q.to_local(p.global_position))
		if float(qui[0]) >= s1 - 0.15:
			break
		var meta := q.to_global(TeatroOmbre.passerella(minf(float(qui[0]) + 0.9, TeatroOmbre.LUNGA)))
		var d := meta - p.global_position
		p.set_look(atan2(-d.x, -d.z), 0.0)
		Input.action_press(&"move_forward")
		await s.passi(1)
		t += 1.0 / 60.0
	Input.action_release(&"move_forward")


func _spettacolo_delle_quattro(v: VascaShow) -> bool:
	if not await s.trova("al posto vuoto fra i cartoni", v.to_global(v.pubblico.vuoto)):
		return false
	await s.usa(v._siediti, func() -> bool: return v.regia.scena == "spettacolo")
	check(v.regia.scena == "spettacolo", "ci si siede e lo spettacolo delle quattro comincia")
	check(await s.finche(func() -> bool: return v.regia.scena == "", 100.0), "lo spettacolo finisce")
	await s.passi(120)
	return not _fermo


func _vasca_show() -> bool:
	print("La vasca dello show")
	var v := (ris as RisalitaGioco).vasca_show.vasca
	if v.tappa == &"tribuna" and not await _spettacolo_delle_quattro(v):
		return false
	if v.tappa in [&"tribuna", &"bordo"] and not await _dal_bordo_all_isola(v):
		return false
	if v.tappa != &"palco" and not await _dall_isola_al_palco(v):
		return false
	return await _l_ultima_nota(v)


func _dal_bordo_all_isola(v: VascaShow) -> bool:
	var r := v.rete
	if _fermo or not await s.trova("giù al bordo della vasca", v.to_global(Vector3(-1.0, 0, 15.0))):
		return false
	await s.cammina(v.to_global(Vector3(-1.0, 0, 13.5)), 5.0, 0.12)
	await _bevi_dalla_vasca(v)
	check(_acqua() > 10.0, "si beve dal ciglio della vasca (%.1f l)" % _acqua())
	await s.trova("sul grigliato, di fronte alla cassa", v.to_global(Vector3(-5.4, 0, 14.6)))
	check(await _spara_alto(v, Vector3(-13.0, 1.73, 8.35), func() -> bool: return r.cassa == "A"), "il getto accende la cassa A")
	check(await s.finche(func() -> bool: return r.pronto(1) and r.pronto(2), 8.0), "la musica la porta via e i due gommoni tornano ai loro anelli")
	await s.cammina(v.to_global(Vector3(-1.0, 0, 15.0)))
	await s.passi(60)
	if _fermo:
		return false
	check(await _salto(v, ReteShow.ORMEGGI[1], func(q: Vector3) -> bool: return q.z < 13.25), "salto sul gommone 1")
	check(await _salto(v, ReteShow.ORMEGGI[2], func(q: Vector3) -> bool: return ReteShow._pianta(q, ReteShow.ORMEGGI[1]) > 0.85 and q.z < 9.4), "sul gommone 2")
	check(await _salto(v, Vector3(0, 0, 0.6), func(q: Vector3) -> bool: return ReteShow._pianta(q, ReteShow.ORMEGGI[2]) > 0.85 and q.z < 4.7), "sull'isola")
	return not _fermo


func _dall_isola_al_palco(v: VascaShow) -> bool:
	var r := v.rete
	await s.usa(v.argano._uso, func() -> bool: return v.argano.fatto, 3, 240)
	check(v.argano.fatto, "l'argano apre il sipario")
	check(await s.finche(func() -> bool: return v.regia.scena == "", 60.0), "la scena dell'argano finisce")
	await s.cammina(v.to_global(Vector3(0.0, 0, 1.45)), 5.0, 0.12)
	await _bevi_dalla_vasca(v)
	await s.cammina(v.to_global(Vector3(-0.5, 0, 0.75)), 6.0, 0.15)
	check(await _spara_alto(v, ReteShow.DISCO, func() -> bool: return r.grata_aperta), "il disco alza la grata")
	check(await _spara_alto(v, Vector3(-12.2, 1.88, -6.0), func() -> bool: return r.cassa == "B"), "la cassa B")
	check(await s.finche(func() -> bool: return r.fase == ReteShow.Fase.ASCOLTA and r.pos.x < -11.0, 16.0), "lei va nel bacino")
	check(await _spara_alto(v, ReteShow.DISCO, func() -> bool: return not r.grata_aperta), "il disco ce la chiude dentro")
	await s.cammina(v.to_global(Vector3(-0.2, 0, 0.9)), 6.0, 0.2)
	if _fermo:
		return false
	check(await _salto(v, ReteShow.ORMEGGI[3], func(q: Vector3) -> bool: return q.z < -1.0), "sul gommone 3")
	check(await _salto(v, ReteShow.ORMEGGI[4], func(q: Vector3) -> bool: return ReteShow._pianta(q, ReteShow.ORMEGGI[3]) > 0.85 and q.z < -5.5), "sul gommone 4")
	check(await _salto(v, Vector3(3.2, 0, -14.0), func(q: Vector3) -> bool: return q.z < -10.6), "sul palco")
	await s.passi(30)
	check(v.tappa == &"palco" and not GameState.is_dying, "e il gioco salva sul palco")
	return not _fermo


func _l_ultima_nota(v: VascaShow) -> bool:
	if _fermo or not await s.vai("dietro il pozzo delle campane", [v.to_global(Vector3(3.9, 0, -15.5)), v.to_global(Vector3(3.9, 0, -18.4))]):
		return false
	await s.cammina(v.to_global(Vector3(0.6, 0, -18.3)), 6.0, 0.15)
	await _bevi_dalla_vasca(v)
	check(_acqua() > 10.0, "si beve dal pozzo (%.1f l)" % _acqua())
	await s.cammina(v.to_global(VascaShow.POSTO_NOTE), 6.0, 0.25)
	check(await s.finche(func() -> bool: return v.regia.altezza_note == 1 or GameState.is_dying, 60.0), "lei piega la grata, arriva al pozzo e canta le prime due note")
	if _fermo:
		return false
	for c in 3:
		for i: int in CampaneShow.COPPIE[c]:
			var n := [false]
			var f := func(k: int) -> void: n[0] = n[0] or k == i
			v.campane.suonata.connect(f)
			await _spara_alto(v, Vector3(CampaneShow.X[i], CampaneShow.CIMA - 0.6, CampaneShow.Z), func() -> bool: return n[0])
			v.campane.suonata.disconnect(f)
			await s.passi(48)
			if p == null or GameState.is_dying:
				return false
			if _acqua() < 7.0:
				await s.cammina(v.to_global(Vector3(0.6, 0, -18.3)), 6.0, 0.15)
				await _bevi_dalla_vasca(v)
				await s.cammina(v.to_global(VascaShow.POSTO_NOTE), 6.0, 0.25)
		check(v.campane.coppia == c + 1, "la coppia di note %d" % (c + 1))
	await s.passi(120)
	check(await _spara_alto(v, Vector3(0, CampaneShow.CIMA - 0.7, CampaneShow.Z), func() -> bool: return v.campane.finita), "l'ultima nota")
	check(await s.finche(func() -> bool: return v.botola_aperta, 14.0), "la botola si apre")
	return not _fermo and await s.vai("giù per la botola e nella galleria", [v.to_global(Vector3(2.8, 0, -19.4)), v.to_global(Vector3(9.9, 0, -19.4)),
			v.to_global(Vector3(10.9, 0, -18.4)), v.to_global(Vector3(10.8, 0, 8.6))], 20.0)


func _qui(v: Node3D) -> Vector3:
	return v.to_local(p.global_position)


## Rincorsa e salto su [param w] (coordinate della vasca): si stacca quando [param stacca] lo dice.
func _salto(v: VascaShow, w: Vector3, stacca: Callable) -> bool:
	Input.action_press(&"move_forward")
	var saltato := false
	var r := false
	for i in 60 * 5:
		if p == null or GameState.is_dying or p.nuoto.attivo():
			break
		var d := (w - _qui(v)) * Vector3(1, 0, 1)
		p.set_look(atan2(-d.x, -d.z), 0.0)
		if not saltato and stacca.call(_qui(v)):
			Input.action_press(&"jump")
			saltato = true
		await s.passi(1)
		if saltato:
			Input.action_release(&"jump")
		if saltato and d.length() < 0.9 and p.is_on_floor():
			r = true
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	if not r and p:
		print("  (salto verso %s: sei a %s, in acqua %s)" % [w, _qui(v).snapped(Vector3.ONE * 0.1), p.nuoto.attivo()])
	return r


## Il getto su un punto della vasca alzando la mira a tentativi, come chi gioca. Se la tanica si vuota si torna a bere.
func _spara_alto(v: VascaShow, q: Vector3, f: Callable, max_s := 9.0) -> bool:
	var fatto := false
	Input.action_press(&"spray")
	for i in int(max_s * 60):
		if p == null:
			break
		var d := q - (_qui(v) + Vector3.UP * p.stand_eye_height)
		var piano := Vector2(d.x, d.z).length()
		p.set_look(atan2(-d.x, -d.z), atan2(d.y, piano) + lerpf(0.0, 0.42, fmod(i / 90.0, 1.0)) * piano / 14.0)
		await s.passi(1)
		if f.call():
			fatto = true
			break
	if not fatto and p:
		print("  (getto a vuoto: da %s, tanica %.1f l, spruzza %s, comandi %s, colpisce %s in %s, scena %s, %s)" % [_qui(v).snapped(Vector3.ONE * 0.1), _acqua(), p.water_pack.is_spraying,
				p.input_enabled, p.water_pack.hit_collider, v.to_local(p.water_pack.hit_point).snapped(Vector3.ONE * 0.1), v.regia.scena, Corpo.Lancia.keys()[Corpo.di(p)._forza_lancia]])
	Input.action_release(&"spray")
	await s.passi(18)
	return fatto


## Beve dalla vasca dal punto dove si è, guardando giù nell'acqua più vicina.
func _bevi_dalla_vasca(v: VascaShow) -> void:
	if _acqua() > 15.0:
		return
	for verso: Vector3 in [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)]:
		for lontano: float in [1.3, 2.0, 2.8]:
			var prima := _acqua()
			var qui := _qui(v)
			await s.aspira(v.to_global(Vector3(qui.x + verso.x * lontano, ReteShow.PELO, qui.z + verso.z * lontano)), 19.0, 0.6)
			if _acqua() > prima + 1.0:
				await s.aspira(v.to_global(Vector3(qui.x + verso.x * lontano, ReteShow.PELO, qui.z + verso.z * lontano)), 19.0, 10.0)
				return
	print("  (qui non si arriva all'acqua: %s, tanica %.1f l)" % [_qui(v).snapped(Vector3.ONE * 0.1), _acqua()])


func _ritorno_in_c3() -> bool:
	print("Il ritorno in C3")
	var z := (ris as RisalitaGioco).vasca_show
	if not await s.vai("dalla galleria su per la scala", [Vector3(-37.0, 0, 4.8), Vector3(-35.95, 0, 5.0), Vector3(-35.95, 0, UscitaShow.SZ1 + 0.3), Vector3(-35.95, 0, 20.0)]):
		return false
	check(await s.finche(func() -> bool: return z.uscita.chiusa and z.vasca == null, 10.0), "la saracinesca cala alle spalle e la vasca si toglie")
	return not _fermo and await s.vai("il corridoio e il passaggio stretto fino a C3", [Vector3(-35.95, 0, 29.8), Vector3(-21.8, 0, 29.8), Vector3(-21.7, 0, 30.96),
			Vector3(-16.6, 0, 30.96), Vector3(-15.0, 0, 30.96), Vector3(-15.0, 0, 28.0)])


func _deposito_e_serranda() -> void:
	print("Il magazzino, il deposito dei premi, la serranda")
	var prima := _acqua()
	await s.deposito(level)
	if prima < 3.0:
		_scorciatoie += 1
	if _fermo:
		return
	var serranda := tec.get_node(^"Logica/SerrandaMagazzino") as PoweredDoor
	check(await s.finche(func() -> bool: return serranda.is_open, 40.0), "la serranda si apre")
	if not _fermo:
		await s.vai("sotto la serranda, nella sala morta", [tec.to_global(Vector3(19.3, 9.05, 15.0)), tec.to_global(Vector3(17.9, 9.05, 15.0))], 20.0)


# --- 4. La sala morta, la torre, le condotte, il tunnel, il titolo ------------------------------------------------------

func _tratto_4() -> void:
	var da := OS.get_environment("PEZZO")
	if da in ["", "sala"]:
		if not (await _sala_morta() and await _acquari()):
			return
	if da in ["", "sala", "torre"]:
		if not await _torre():
			return
	check(false, "da scrivere: le condotte")


func _sala_morta() -> bool:
	print("La sala morta: la scia, lei affacciata alla fossa")
	var lei := level.get(&"lei_sbuca") as LeiSbuca
	var testa := lei.punto_sbuca.global_transform * Vector3(0.0, 1.63, 1.8)
	# (l'acqua: la vasca d'arrivo, o quella che si trova; qui si va con quella che resta)
	print("  (nella tanica %.1f l)" % _acqua())
	if _acqua() < 6.0 and not await _acqua_della_sala():
		return false
	var dir := lei.punto_sbuca.global_basis.z * Vector3(1, 0, 1)
	var davanti := testa + dir.normalized() * 6.0
	davanti.y = 0.0
	if not await s.trova("lungo la spiaggia fin davanti alla fossa", davanti, 25.0):
		return false
	check(await s.finche(func() -> bool:
		if p:
			p.look_at_point(testa)
		return lei.fase == LeiSbuca.Fase.GUARDA, 90.0), "lei è affacciata alla fossa")
	if _fermo:
		var b := level.get_node(^"Gioco/LeiSalaAlBuio") as LeiSalaAlBuio
		print("  (diagnosi: fossa %s, sala al buio %s, acqua %s, nascondino %s)" % [LeiSbuca.Fase.keys()[lei.fase], LeiSalaAlBuio.Stato.keys()[b.stato],
				AcquaDiLei.Fase.keys()[b.acqua.fase], TiCerca.Stato.keys()[b.cerca.stato]])
		print("  (fossa in vista %s, da %.1f m, testa a %.1f m, sei in %s, punto %s, aspetta %s)" % [lei.fossa_in_vista(p), LeiSbuca._in_pianta(p.global_position, lei.punto_sbuca.global_position),
				LeiSbuca._in_pianta(p.global_position, lei._testa_prevista()), p.global_position.snapped(Vector3.ONE * 0.1), lei.punto_sbuca.global_position.snapped(Vector3.ONE * 0.1), lei.sta_aspettando()])
		var q := PhysicsRayQueryParameters3D.create(p.get_eye_position(), lei._testa_prevista(), Layers.WORLD | Layers.PROPS, [p.get_rid()])
		var h := p.get_world_3d().direct_space_state.intersect_ray(q)
		print("  (abilitata %s, luci %s, muore %s, riparte %s, schermo libero %s; veli %s)" % [lei.abilitata, GameState.luci, GameState.is_dying, GameState.is_restoring(),
				Dissolvenza.schermo_libero(get_tree()), get_tree().root.find_children("*", "ColorRect", true, false).filter(func(c: ColorRect) -> bool: return c.is_visible_in_tree() and c.color.a * c.modulate.a > 0.4).map(func(c: Node) -> String: return str(c.get_path()))])
		print("  (davanti c'è %s)" % [h.collider.get_path() if h else "niente"])
		return false
	var occhio := Node3D.new()
	level.add_child(occhio)
	occhio.global_position = lei.medusa.call(&"get_eye_position")
	check(await s.spruzza(occhio, func() -> bool: return lei.fase != LeiSbuca.Fase.GUARDA, 5.0), "un getto in faccia e se ne va")
	occhio.queue_free()
	check(await s.finche(func() -> bool: return lei.fase == LeiSbuca.Fase.FINITA, 30.0), "sparisce sott'acqua")
	return not _fermo


## A riempire la tanica nella sala morta: la prima vasca con dell'acqua a cui si arriva.
func _acqua_della_sala() -> bool:
	var vasche := level.find_children("*", "WaterTank", true, false).filter(func(t: WaterTank) -> bool:
		return t.is_visible_in_tree() and t.suckable and t.get_liters() > 15.0 and t.global_position.y > -1.5 and t.global_position.y < 1.5 and t.global_position.z < 20.0 and t.fill_pigment == "")
	vasche.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	for t: WaterTank in vasche:
		var c := t.global_position
		var verso := (p.global_position - c) * Vector3(1, 0, 1)
		var q := c + verso.normalized() * (maxf(t.inner_size.x, t.inner_size.z) * 0.5 + 0.9)
		if s.strada(Vector3(q.x, p.global_position.y, q.z), 14000, 1.2).is_empty():
			continue
		if not await s.trova("a prendere acqua (%s)" % t.name, Vector3(q.x, p.global_position.y, q.z)):
			return false
		if await s.aspira(Vector3(c.x, t.get_surface_global_y(), c.z).lerp(p.global_position, 0.35) * Vector3(1, 0, 1) + Vector3.UP * t.get_surface_global_y(), 18.0, 8.0):
			return true
	check(false, "nella sala morta non si trova acqua")
	return false


func _acquari() -> bool:
	print("Gli acquari e il portone della torre")
	var e := level.find_children("*", "EnigmaAcquari", true, false)[0] as EnigmaAcquari
	var giallo := e.get_node(^"AcquarioGiallo") as WaterTank
	var blu := e.get_node(^"AcquarioBlu") as WaterTank
	var misto := e.get_node(^"AcquarioMisto") as WaterTank
	var ped := e.get_node(^"Pedana") as Node3D
	var sopra := (ped.get_node(^"PianoForma") as Node3D).global_position
	var portone := level.get(&"portone") as PortoneTorre
	for t: WaterTank in [giallo, blu, giallo]:
		var davanti := t.global_position + t.global_basis.z * (t.inner_size.x * 0.625 + 0.65)
		if not await s.trova("davanti all'acquario %s" % t.name, Vector3(davanti.x, 0, davanti.z), 25.0):
			return false
		# (il colore butta via da solo l'acqua chiara che c'era)
		await s.aspira(t.global_position + Vector3(0.0, t.get_level() * 0.5, 0.0), 19.9, 8.0)
		check(WaterMix.frazione(p.water_pack.water_mix, t.fill_pigment) > 0.95 and _acqua() > 18.0, "la tanica è piena di %s" % t.fill_pigment)
		var piede := sopra + ped.global_basis.x * 2.6
		if _fermo or not await s.trova("ai piedi della pedana", Vector3(piede.x, 0, piede.z), 25.0) or not await s.vai("su per i gradini", [sopra]):
			return false
		var bersaglio := misto.global_position + Vector3(0.0, misto.inner_size.y * 0.6, 0.0) - misto.global_basis.z * misto.inner_size.x * 0.15
		p.look_at_point(bersaglio)
		Input.action_press(&"spray")
		await s.finche(func() -> bool: return _acqua() <= 0.001, 12.0)
		await s.passi(40)
		Input.action_release(&"spray")
		if not await s.vai("giù dalla pedana", [Vector3(piede.x, 0, piede.z)]):
			return false
	check(await s.finche(func() -> bool: return portone.is_aperto() and level.get(&"sala_torre") != null, 120.0), "due gialli e un blu: verde, e il portone della torre si apre")
	return not _fermo


func _torre() -> bool:
	print("La torre")
	if not await s.trova("al portone", Vector3(18.6, 0, -15.0), 25.0) or not await s.vai("dentro la torre", [Vector3(19.8, 0, -15.0), Vector3(22.4, 0, -15.0)]):
		return false
	check(bool(level.get(&"_dentro_torre")), "si entra nella sala della torre")
	return not _fermo
