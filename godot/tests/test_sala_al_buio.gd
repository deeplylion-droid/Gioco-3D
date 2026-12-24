extends Node
## Test della sala al buio (build 0.4.0, LeiSalaAlBuio): nella sala vera, al buio,
## 1. lontano dalla fossa la luce rosa gira nella vasca grande e nelle vasche dei bimbi, e lei alla fossa aspetta;
## 2. col giocatore sul bordo della vasca grande, quando la luce passa sotto quel punto lei esce (uscita intera) e,
##    se lui resta lì, lo prende (letale);
## 3. con letale spento esce e torna sotto senza prendere;
## 4. a 13 m dalla fossa il giro finisce: l'avviso intero sotto la fossa (3,5 s) e lei sbuca in vista; nei primi 1,6 s non
##    prende (la fossa senza sorprese: test_fossa_mai_di_sorpresa.gd).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_sala_al_buio.gd

const LEVEL := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _livello() -> Node:
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player):
			break
	await _fisica(30)
	return get_tree().current_scene


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var level := await _livello()
	var buio := level.find_child("LeiSalaAlBuio", true, false) as LeiSalaAlBuio
	var lei_sbuca := level.find_child("LeiSbuca", true, false) as LeiSbuca
	check(buio != null and buio.acqua != null and lei_sbuca != null, "c'è la sala al buio, col motore e la fossa")
	if buio == null or buio.acqua == null:
		_fine()
		return
	var p := GameState.player as Player
	var acqua := buio.acqua
	# il giocatore sul bordo sud della vasca grande, accanto al punto d'uscita di quel lato
	var vasca := buio.vasca_grande
	var bordo := vasca.to_global(Vector3(0, 0, vasca.inner_size.z * 0.5 + 0.4))
	bordo.y = 0.05
	p.teleport(bordo)
	await _fisica(5)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(10)

	print("0. I giocattoli che galleggiano si scostano senza toccarsi")
	var gr: Dictionary = buio.galleggianti_e_raggi()
	check(gr.size() >= 2, "ci sono i giocattoli nella vasca grande (%d)" % gr.size())
	var origine := {}
	for g in gr:
		origine[g] = (g as Node3D).global_position
	var mezzo := buio.vasca_grande.inner_size * 0.5
	var tutto_bene := true
	var dettaglio := ""
	for q in buio.acqua.punti_uscita:
		buio.prepara_uscita(q, 0.0)
		var lista: Array = gr.keys()
		for i in lista.size():
			var gi := lista[i] as Node3D
			var li := buio.vasca_grande.to_local(gi.global_position)
			var ri: float = gr[gi]
			if absf(li.x) > mezzo.x - ri + 0.01 or absf(li.z) > mezzo.z - ri + 0.01:
				tutto_bene = false
				dettaglio = "%s contro il bordo dopo l'uscita da %s" % [gi.name, q.name]
			for j in range(i + 1, lista.size()):
				var gj := lista[j] as Node3D
				var d := Vector2(gi.global_position.x - gj.global_position.x, gi.global_position.z - gj.global_position.z).length()
				if d < ri + float(gr[gj]):
					tutto_bene = false
					dettaglio = "%s e %s si toccano dopo l'uscita da %s (%.2f m)" % [gi.name, gj.name, q.name, d]
		for g in gr:
			(g as Node3D).global_position = origine[g]
	check(tutto_bene, "da tutti e quattro i punti d'uscita nessun giocattolo ne tocca un altro o il bordo%s" % ("" if tutto_bene else ": " + dettaglio))

	print("1. Il giro")
	check(buio.stato == LeiSalaAlBuio.Stato.GIRO and acqua.in_giro() and AcquaDiLei.chi_la_usa() == acqua,
			"al buio, lontano dalla fossa, la luce gira: lei è lì")
	check(not lei_sbuca.medusa.visible and lei_sbuca.fase == LeiSbuca.Fase.ATTESA, "e alla fossa non c'è ancora")

	print("1b. La luce del giro è accesa solo nell'acqua vera")
	var luce := buio.acqua.find_child("LuceSottacqua", true, false) as OmniLight3D
	var fuori := 0
	var accesa := 0
	var dove_fuori := ""
	for i in 60 * 40:
		p.teleport(Vector3(-15.0, 0.05, 16.0))
		await get_tree().physics_frame
		if luce == null or not luce.is_visible_in_tree() or acqua.fase != AcquaDiLei.Fase.LONTANA:
			continue
		if luce.light_energy > 0.05:
			accesa += 1
			if not acqua.in_acqua(luce.global_position):
				fuori += 1
				dove_fuori = str(luce.global_position.snapped(Vector3.ONE * 0.01))
	check(luce != null and accesa > 600 and fuori == 0,
			"nel giro (40 s) la luce è accesa %d fotogrammi, mai fuori da un volume d'acqua (%d fuori%s)" % [accesa, fuori, ", per esempio " + dove_fuori if fuori else ""])
	p.teleport(bordo)
	await _fisica(5)

	print("2. Sul bordo, quando la luce passa lì, esce e prende")
	var uscita := false
	var presa := false
	for i in 60 * 40:
		p.teleport(bordo)
		await get_tree().physics_frame
		if acqua.fase == AcquaDiLei.Fase.ESCE or acqua.fase == AcquaDiLei.Fase.SU:
			uscita = true
		if uscita:
			# (dal 24 dicembre chi sta fermo al buio non lo trova, lo prova test_lei_sente: qui batte i piedi)
			SensoDiLei.tieni(&"corsa", bordo, 0.9)
		if GameState.is_dying:
			presa = true
			break
	check(uscita, "la luce passa sotto il punto vicino al bordo: lei esce dalla vasca grande")
	check(presa and GameState.last_death_cause == &"medusa", "e prende il giocatore rimasto sul bordo che si fa sentire")
	if presa:
		# la ripartenza: la sala si ricarica
		for i in 60 * 30:
			await get_tree().process_frame
			if not GameState.is_dying and GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene != level:
				break
		await _fisica(60)
		level = get_tree().current_scene
		buio = level.find_child("LeiSalaAlBuio", true, false) as LeiSalaAlBuio
		lei_sbuca = level.find_child("LeiSbuca", true, false) as LeiSbuca
		acqua = buio.acqua
		p = GameState.player as Player
		vasca = buio.vasca_grande

	print("3. Solo paura")
	buio.letale = false
	bordo = vasca.to_global(Vector3(0, 0, vasca.inner_size.z * 0.5 + 0.4))
	bordo.y = 0.05
	var uscita2 := false
	var tornata := false
	for i in 60 * 50:
		p.teleport(bordo)
		await get_tree().physics_frame
		if acqua.fase == AcquaDiLei.Fase.SU:
			uscita2 = true
		if uscita2 and acqua.fase == AcquaDiLei.Fase.CALMA:
			tornata = true
			break
	check(uscita2 and tornata and not GameState.is_dying, "con letale spento esce, incombe e torna sotto senza prendere")

	print("4. Verso la fossa: l'avviso intero, poi sbuca in vista (il giocatore a più di 8 m)")
	var fossa := lei_sbuca.punto_sbuca.global_position
	var occhio := lei_sbuca.punto_sbuca.global_transform * Vector3(0.0, 1.63, 1.8)
	# a 12 m dalla fossa, a est della vasca grande (lontano dal bordo): il giro finisce
	var verso_est := Vector3(5.0, 0.0, 11.0).normalized()
	var qui := fossa + verso_est * 12.0
	qui.y = 0.05
	var fasi: Array = []
	var t := 0.0
	var t_avviso := -1.0
	var t_sbuca := -1.0
	for i in 60 * 12:
		p.teleport(qui)
		p.look_at_point(occhio)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if fasi.is_empty() or fasi[-1] != acqua.fase:
			fasi.append(acqua.fase)
			if acqua.fase == AcquaDiLei.Fase.ARRIVA and t_avviso < 0.0:
				t_avviso = t
		if lei_sbuca.fase == LeiSbuca.Fase.SBUCA and t_sbuca < 0.0:
			t_sbuca = t
		if lei_sbuca.fase == LeiSbuca.Fase.GUARDA:
			break
	check(buio.stato == LeiSalaAlBuio.Stato.FINITO and not acqua.in_giro(), "a 12 m dalla fossa il giro finisce")
	check(fasi.has(AcquaDiLei.Fase.SPEGNE) and fasi.has(AcquaDiLei.Fase.SILENZIO) and t_sbuca - t_avviso >= 3.45,
			"la luce va sotto la fossa, il canto si spegne, il silenzio: sbuca %.2f s dopo l'avviso" % (t_sbuca - t_avviso))
	check(lei_sbuca.medusa.visible and lei_sbuca.fase == LeiSbuca.Fase.GUARDA and lei_sbuca.sbucata_in_vista,
			"e sbuca in vista, poi resta affacciata")
	check(AcquaDiLei.chi_la_usa() == null, "il motore l'ha lasciata")
	var presa_presto := false
	for i in int(60 * 1.4):
		p.teleport(occhio + Vector3(1.0, 0.0, 1.0).normalized() * 1.5 - Vector3(0, occhio.y - 0.05, 0))
		p.look_at_point(occhio)
		await get_tree().physics_frame
		if GameState.is_dying:
			presa_presto = true
			break
	check(not presa_presto, "nei primi 1,6 s da affacciata non prende, nemmeno addosso a lei")

	print("5. Ripartendo dopo la fossa (CheckpointSpiaggiaBuio), con lei già andata via")
	GameState.respawn()
	for i in 60 * 30:
		await get_tree().process_frame
		if not GameState.is_dying and GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene != level:
			break
	await _fisica(30)
	level = get_tree().current_scene
	buio = level.find_child("LeiSalaAlBuio", true, false) as LeiSalaAlBuio
	lei_sbuca = level.find_child("LeiSbuca", true, false) as LeiSbuca
	p = GameState.player as Player
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	lei_sbuca.call(&"_finita")      # (come la restituisce il checkpoint dopo la fossa: FINITA)
	var spiaggia := (level.find_child("CheckpointSpiaggiaBuio", true, false) as Checkpoint).spawn_point.global_position
	for i in 120:
		p.teleport(spiaggia + Vector3(0, 0.05, 0))
		await get_tree().physics_frame
	check(buio.stato == LeiSalaAlBuio.Stato.FINITO and not buio.acqua.in_giro() and not buio.acqua.abilitata \
			and AcquaDiLei.chi_la_usa() == null, "il giro non riparte: la sala al buio è finita e spenta (stato %d)" % buio.stato)
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
