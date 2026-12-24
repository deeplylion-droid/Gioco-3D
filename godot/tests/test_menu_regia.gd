extends Node
## Test della regia del titolo «Il vetro» (MenuRegia, MenuMemoria), senza grafica: i tempi del copione, la pompa da ogni
## fase, le visite e la memoria.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_menu_regia.gd

var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_copione()
	_pompa()
	_mouse()
	_visite()
	_memoria()
	print("RISULTATO: %d ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _nuova() -> Array:
	var r := MenuRegia.new()
	var ev := []
	r.evento.connect(func(n: StringName): ev.append([n, r.fermo]))
	return [r, ev]


func _copione() -> void:
	print("Il copione, da fermi")
	var c := _nuova()
	var r: MenuRegia = c[0]
	var salto := 0.0
	var prima := r.livello
	var a := {}
	for i in 120 * 30:
		r.avanza(1.0 / 30.0)
		salto = maxf(salto, absf(r.livello - prima))
		prima = r.livello
		for s in [10, 50, 57, 59, 75, 90, 110]:
			if not a.has(s) and r.fermo >= s + 0.3:
				a[s] = [r.fase, r.livello, r.sale, r.palpebra]
	check(a[10][0] == MenuRegia.Fase.BASSA and is_equal_approx(a[10][1], 2.05), "a 10 s l'acqua è bassa")
	check(absf(a[50][1] - 2.95) < 0.03, "a 50 s l'acqua tocca la campana (%.2f)" % a[50][1])
	check(a[57][2] > 0.89, "a 57 s la luce le è salita addosso (%.2f)" % a[57][2])
	check(a[59][3] > 0.9, "a 59 s la palpebra è chiusa")
	check(a[75][0] == MenuRegia.Fase.VUOTO and absf(a[75][1] - 3.7) < 0.01, "a 75 s il piedistallo è vuoto, acqua a %.2f" % a[75][1])
	check(a[90][0] == MenuRegia.Fase.VETRO and a[110][0] == MenuRegia.Fase.VETRO, "da 90 s è al vetro e ci resta")
	check(salto < 0.002, "la marea non salta mai (%.4f m)" % salto)
	var nomi := (c[1] as Array).map(func(e): return e[0])
	check(nomi == [&"quasi", &"palpebra", &"lampo_vuoto", &"spunta", &"al_vetro", &"respira", &"disegna", &"bussa"],
		"ogni cosa succede una volta, in ordine: %s" % [nomi])


func _pompa() -> void:
	print("La pompa, da ogni fase")
	for s in [5.0, 30.0, 51.0, 56.0, 65.0, 78.0, 86.0, 100.0]:
		var c := _nuova()
		var r: MenuRegia = c[0]
		r.salta_a(s)
		var era_via := r.piedistallo_vuoto()
		(c[1] as Array).clear()
		r.tocco()
		var t := 0.0
		while r.fase != MenuRegia.Fase.BASSA and t < 10.0:
			r.avanza(1.0 / 60.0)
			t += 1.0 / 60.0
		var nomi := (c[1] as Array).map(func(e): return e[0])
		check(r.fase == MenuRegia.Fase.BASSA and is_equal_approx(r.livello, 2.05) and r.sale == 0.0 and r.fermo == 0.0 and t < 4.0,
			"da %d s si torna giù in %.1f s" % [int(s), t])
		check(nomi.has(&"rimessa_a_posto") == era_via, "da %d s lei torna sul piedistallo solo se non c'era (%s)" % [int(s), nomi])
		r.salta_a(105.0)
		check(r.fase == MenuRegia.Fase.VETRO, "e poi il copione ricomincia da capo")


func _mouse() -> void:
	print("Il mouse che si muove ferma la marea, non la pompa")
	var r: MenuRegia = _nuova()[0]
	r.salta_a(30.0)
	var l := r.livello
	for i in 300:
		r.mosso()
		r.avanza(1.0 / 60.0)
	check(is_equal_approx(r.livello, l), "col mouse in moto il livello resta %.2f" % l)
	for i in 200:
		r.avanza(1.0 / 60.0)
	check(r.livello > l, "fermo il mouse, riprende a salire")
	r.marea = false
	l = r.livello
	for i in 600:
		r.avanza(0.1)
	check(is_equal_approx(r.livello, l), "con la marea spenta («Menu tranquillo») non sale")


func _visite() -> void:
	print("Le visite")
	var pronte := MenuRegia.pronte.duplicate()
	MenuRegia.pronte.assign(MenuRegia.PESI.keys() + MenuRegia.STATI)
	var caso := RandomNumberGenerator.new()
	caso.seed = 1997
	var conta := {}
	for i in 10000:
		var v := MenuRegia.estrai(caso)
		conta[v] = int(conta.get(v, 0)) + 1
	var somma := 0.0
	for v: StringName in MenuRegia.PESI:
		somma += MenuRegia.PESI[v]
		var p := float(conta.get(v, 0)) / 100.0
		check(absf(p - MenuRegia.PESI[v]) < 1.5, "%s: %.1f%% (atteso %.0f%%)" % [v, p, MenuRegia.PESI[v]])
	check(is_equal_approx(somma, 100.0), "i pesi fanno 100")
	var ultima := &""
	var doppie := 0
	for i in 10000:
		var v := MenuRegia.estrai(caso, ultima)
		doppie += int(v == ultima and v != &"normale")
		ultima = v
	check(doppie == 0, "mai la stessa visita rara due volte di fila")
	for n in [1, 2, 3]:
		check(MenuRegia.scegli_visita({"aperture": n}, caso) == &"normale", "avvio %d: la normale" % n)
	check(MenuRegia.scegli_visita({"aperture": 10}, caso) == &"festa", "decima apertura: la festa")
	check(MenuRegia.scegli_visita({"aperture": 10, "morti_nuove": 2, "ora": 3}, caso) == &"cerotto", "i cerotti vincono su festa e notte")
	check(MenuRegia.scegli_visita({"aperture": 20, "capitolo_finito": true, "ora": 3}, caso) == &"alba", "finito il capitolo: l'alba")
	check(MenuRegia.scegli_visita({"aperture": 20, "ora": 3}, caso) == &"dorme", "alle tre di notte dorme")
	check(MenuRegia.scegli_visita({"aperture": 20, "ora": 5}, caso) != &"dorme", "alle cinque è sveglia")
	check(MenuRegia.scegli_visita({"chiuso_male": true, "capitolo_finito": true}, caso) == &"avvio_sicuro", "dopo un crash niente scene")
	check(MenuRegia.feste(12, 24) and MenuRegia.feste(1, 6) and not MenuRegia.feste(1, 7) and not MenuRegia.feste(12, 23), "le lucine dal 24 al 6")
	MenuRegia.pronte.assign(pronte)
	for i in 200:
		if not MenuRegia.estrai(caso) in pronte:
			check(false, "una visita non pronta non esce mai")
			break


func _memoria() -> void:
	print("La memoria")
	var f := "user://prova_menu.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var m := MenuMemoria.leggi(f)
	check(m.aperture == 0 and m.apri(1000000.0) == 0.0, "la prima volta non sa niente")
	m.segna_visita(&"pinna")
	m.morti_viste = 7
	m.capitolo_finito = true
	check(m.scrivi(), "si scrive")
	var n := MenuMemoria.leggi(f)
	check(n.aperture == 1 and n.ultima_visita == &"pinna" and n.morti_viste == 7 and n.capitolo_finito and n.viste == ["pinna"], "si rilegge uguale")
	MenuMemoria.viva = MenuMemoria.leggi("user://prova_menu_viva.cfg")
	MenuMemoria.viva.percorso = "user://prova_menu_viva.cfg"
	MenuMemoria.segna_capitolo_finito()
	check(MenuMemoria.viva.capitolo_finito and MenuMemoria.leggi("user://prova_menu_viva.cfg").capitolo_finito, "la fine del capitolo si scrive, anche col titolo già aperto")
	MenuMemoria.viva = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_menu_viva.cfg"))
	check(is_equal_approx(n.apri(1000000.0 + 86400.0 * 8), 8.0), "otto giorni dopo lo sa")
	var g := FileAccess.open(f, FileAccess.WRITE)
	g.store_string("[menu\n???=\u0001")
	g.close()
	check(MenuMemoria.leggi(f).aperture == 0, "un file guasto vale come la prima volta")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func check(ok: bool, cosa: String) -> void:
	if ok:
		_passed += 1
		print("  ok  ", cosa)
	else:
		_failed += 1
		print("  FALLITO  ", cosa)
