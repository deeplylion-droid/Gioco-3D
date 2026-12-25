extends Node
## Lei arriva dallo scivolo (ArrivaDalloScivolo, docs/visione/reparti/sala.md, 5), nella sala vera al buio:
## - entrando dalla serranda: due secondi di nero, poi la luce scende nel rosso, cade nella vasca, e il giro comincia;
## - la luce non è mai fuori dai tubi o dall'acqua (tranne la caduta di mezzo secondo), e di luce sua ce n'è una sola;
## - la cupola tace finché lei è nel tubo e fa il primo respiro quando è caduta;
## - una volta sola; alla fossa passa nel turchese e poi arriva l'avviso;
## - uscendo dalla sala a metà si spegne tutto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_scivolo_lei.gd

const LEVEL := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	_ok += 1 if c else 0
	_ko += 0 if c else 1
	print("  ok  " if c else "  FALLITO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Engine.set_meta(&"precarica_torre_spento", true)
	ArrivaDalloScivolo.gioco = true
	ArrivaDalloScivolo.gioco_nei_test = true
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player):
			break
	await _fisica(30)
	var level := get_tree().current_scene
	var buio := level.find_child("LeiSalaAlBuio", true, false) as LeiSalaAlBuio
	var campana := level.find_child("Campana", true, false) as Campana
	var p := GameState.player as Player
	var sc := buio.scivolo
	var a := buio.acqua
	var serranda := Vector3(-18.0, 0.05, 17.6)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(serranda)
	var fatti := []
	sc.succede.connect(func(c: StringName, _d: Vector3) -> void: fatti.append([c, Engine.get_physics_frames()]))
	await _fisica(20)

	print("1. La discesa")
	check(sc.fase == ArrivaDalloScivolo.Fase.NERO, "entrando: nero")
	var rosse := []
	for l: Light3D in level.find_children("luce_emergenza_*", "OmniLight3D", true, false) + level.find_children("RossaBassa*", "Light3D", true, false):
		if l.visible and (level.get_node(^"Sala").is_ancestor_of(l) or l.get_parent() is LuciSalaRegia):
			rosse.append(l)
	var somma := func() -> float: return rosse.reduce(func(t: float, l: Light3D) -> float: return t + l.light_energy, 0.0)
	await _fisica(20)
	check(rosse.size() == 13 and somma.call() < 0.01, "nel nero le rosse sono spente (%d, energia %.2f)" % [rosse.size(), somma.call()])
	# (quanta luce facevano prima del nero: la tiene lui, per rimetterla com'era. Le energie le decide la squadra luce)
	var com_erano := 0.0
	for r: Array in sc._rosse:
		if rosse.has(r[0]):
			com_erano += float(r[1])
	check(com_erano > 40.0, "e lui sa quanto erano accese (energia %.1f)" % com_erano)
	var suonati := []
	var ascolta := func(n: StringName, _d: Variant) -> void: suonati.append(n)
	Audio.suono_partito.connect(ascolta)
	var inizio := Engine.get_physics_frames()
	var fuori := 0
	var doppie := 0
	var cupola := 0.0
	var visto_rosso := 0
	while sc.in_corso() and Engine.get_physics_frames() - inizio < 60 * 14:
		await get_tree().physics_frame
		if sc.fase == ArrivaDalloScivolo.Fase.ROSSO:
			visto_rosso += 1
			cupola = maxf(cupola, campana.accesa)
			var c := sc.cielo.curva_rossa
			var q := sc._luce.global_position + Vector3.UP * 1.05
			if sc._luce.visible and c.get_closest_point(q).distance_to(q) > 0.3:
				fuori += 1
			if a._luce.visible and a._luce.light_energy > 0.05 and not a.in_acqua(a._luce.global_position):
				doppie += 1
	var nomi := fatti.map(func(f): return f[0])
	check(nomi.has(&"toc") and nomi.has(&"vuoto") and nomi.has(&"tonfo") and nomi.has(&"ride"), "toc, vuoto, tonfo, ride: %s" % str(nomi))
	var toc: int = fatti[nomi.find(&"toc")][1] if nomi.has(&"toc") else 0
	var tonfo: int = fatti[nomi.find(&"tonfo")][1] if nomi.has(&"tonfo") else 0
	check(absf((tonfo - toc) / 60.0 - 5.6) < 1.2, "la discesa dura circa cinque secondi (%.1f)" % ((tonfo - toc) / 60.0))
	check(visto_rosso > 60 and fuori == 0 and doppie == 0, "la luce è sempre dentro il tubo (%d fotogrammi, %d fuori, %d)" % [visto_rosso, fuori, doppie])
	check(cupola == 0.0, "e intanto la cupola tace (%.2f)" % cupola)
	check(suonati.has(&"giunto_tubo") and suonati.has(&"plastica_flette") and suonati.has(&"tuffo") and suonati.has(&"lei_risata_due"), "si sente: toc, plastica, tonfo, risata")
	check(nomi.find(&"tonfo") < nomi.find(&"ride") and fatti[nomi.find(&"ride")][1] - tonfo > 20, "ride dopo il tonfo, non insieme")
	Audio.suono_partito.disconnect(ascolta)
	await _fisica(90)
	check(absf(somma.call() - com_erano) < com_erano * 0.15, "caduta lei, le rosse sono tornate (energia %.1f, erano %.1f)" % [somma.call(), com_erano])
	await _fisica(30)
	check(buio.stato == LeiSalaAlBuio.Stato.GIRO and a.in_giro(), "caduta nella vasca, il giro comincia")
	check(a.acque_extra.is_empty(), "e i tubi non sono più acqua")
	check(campana._cominciato, "la cupola ha fatto il primo respiro")
	check(buio._scivolo_fatto and not sc.in_corso(), "una volta sola")

	print("1b. Il tubo risponde")
	fatti.clear()
	var tubo: Node = null
	for n in sc.cielo.get_children():
		if n.get_meta(&"tubo", &"") == &"rosso":
			tubo = n
	var punto := sc.cielo.curva_rossa.sample_baked(24.0)
	for i in 400:
		if a.fase == AcquaDiLei.Fase.LONTANA:
			break
		await get_tree().physics_frame
	p.water_pack.jet_hit.emit(level, punto, Vector3.UP)
	await _fisica(3)
	check(fatti.is_empty(), "sparando ad altro non risponde nessuno")
	for i in 30:
		p.water_pack.jet_hit.emit(tubo, punto, Vector3.UP)   # (il getto colpisce a ogni passo)
		await get_tree().physics_frame
	await _fisica(170)
	var che := fatti.map(func(f): return f[0])
	check(che == [&"sparo", &"bussa", &"bussa"], "sparo al tubo: un colpo, e due risposte da dentro (%s)" % str(che))
	if che.size() == 3:
		check(absf((fatti[1][1] - fatti[0][1]) / 60.0 - 2.0) < 0.15, "la risposta arriva dopo due secondi (%.2f)" % ((fatti[1][1] - fatti[0][1]) / 60.0))
	p.water_pack.jet_hit.emit(tubo, punto, Vector3.UP)
	await _fisica(5)
	check(fatti.size() == 3, "subito dopo non risponde più")

	print("2. Sopra di te")
	fatti.clear()
	a.lascia()
	buio._finisci(true)
	check(sc.fase == ArrivaDalloScivolo.Fase.TURCHESE, "finito il nascondino, passa nel turchese")
	p.teleport(Vector3(-17.0, 0.05, 3.0))
	inizio = Engine.get_physics_frames()
	while sc.in_corso() and Engine.get_physics_frames() - inizio < 60 * 8:
		await get_tree().physics_frame
	check(absf((Engine.get_physics_frames() - inizio) / 60.0 - 4.0) < 0.6, "quattro secondi (%.1f)" % ((Engine.get_physics_frames() - inizio) / 60.0))
	await _fisica(3)
	check(a.fase == AcquaDiLei.Fase.ARRIVA or buio.avviso_fossa_da >= 0, "poi l'avviso della fossa, intero")

	print("3. A metà")
	sc.ferma()
	a.lascia()
	buio.set_physics_process(false)
	for i in 600:
		await get_tree().physics_frame
		if a.fase == AcquaDiLei.Fase.LONTANA and a.puo_venire():
			break
	var ripartita: bool = sc.comincia(a, a.pelo)
	check(ripartita, "la discesa si può rifare per interromperla (fase %d, puo_venire %s)" % [a.fase, a.puo_venire()])
	if ripartita:
		for i in 200:
			sc.passo(1.0 / 60.0)
			await get_tree().physics_frame
		check(sc.fase == ArrivaDalloScivolo.Fase.ROSSO, "si interrompe mentre è nel tubo")
		sc.ferma()
		check(not sc._luce.visible and a.acque_extra.size() < 3, "uscendo a metà si spegne tutto")
		await _fisica(40)
		check(absf(somma.call() - com_erano) < com_erano * 0.15 and sc._rosse.is_empty(), "e le rosse tornano com'erano (energia %.1f, erano %.1f)" % [somma.call(), com_erano])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
