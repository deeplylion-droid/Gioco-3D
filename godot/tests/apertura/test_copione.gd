extends Node
## Il copione dell'apertura: tempi in ordine, i limiti promessi, ogni battuta recitata una volta, ripresa a metà atto.


func _ready() -> void:
	var guai := 0
	for atto: StringName in CopioneApertura.ATTI:
		var prima := -1.0
		var visti := {}
		for r: Array in CopioneApertura.ATTI[atto]:
			if r[0] < prima or visti.has(r[1]):
				guai += _no("%s: %s fuori ordine o doppia" % [atto, r[1]])
			prima = r[0]
			visti[r[1]] = true
	var c := CopioneApertura.new()
	add_child(c)
	c.set_process(false)
	if CopioneApertura.istante(c.RISVEGLIO, &"occhi") > 57.0:
		guai += _no("primo comando dopo 57 s")
	if CopioneApertura.istante(c.RISVEGLIO, &"in_piedi") > 87.0:
		guai += _no("primo passo dopo 87 s")
	if not is_equal_approx(CopioneApertura.istante(c.TRAVERSATA, &"fine"), Traversata.DURATA):
		guai += _no("la traversata non dura quanto il copione")
	var dette := []
	var finiti := []
	var mie := [0]
	c.battuta.connect(func(id, _t): dette.append(id))
	c.atto_finito.connect(func(a): finiti.append(a))
	c.su(&"colpo", func(): mie[0] += 1)
	for atto: StringName in CopioneApertura.ATTI:
		dette.clear()
		c.avvia(atto)
		c.set_process(false)
		for i in 9000:
			if c.atto == &"":
				break
			c._process(1.0 / 60.0)
		if dette.size() != CopioneApertura.ATTI[atto].size():
			guai += _no("%s: recitate %d battute" % [atto, dette.size()])
	if mie[0] != 1 or finiti.size() != CopioneApertura.ATTI.size():
		guai += _no("il colpo recitato %d volte, atti finiti %d" % [mie[0], finiti.size()])
	dette.clear()
	c.avvia(c.RISVEGLIO, 52.0)
	if dette.size() != 0:
		guai += _no("ripreso a 52 s recita battute passate")
	c._process(1.0)
	if dette != [&"nero"]:
		guai += _no("ripreso a 52 s la prima battuta e' %s" % [dette])
	print("TEST COPIONE: %s" % ("OK" if guai == 0 else "%d ERRORI" % guai))
	get_tree().quit(1 if guai else 0)


func _no(s: String) -> int:
	printerr("ERRORE ", s)
	return 1
