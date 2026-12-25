extends Node
## La qualità scelta in automatico al primo avvio (QualitaAutomatica; ritocco dell'utente del 4 novembre, scelta A):
## - profilo nuovo, da "alto": fluido -> prova "ultra"; non fluido -> "alto" a 0,77 e a 0,67, e solo poi "medio"; mai sotto;
## - chi giocava già (25 dicembre): l'"alto" o l'"ultra" non glielo toglie se basta la risoluzione; se cambia, AvvisoQualita lo dice e
##   un tasto tenuto premuto rimette com'era; chi continua si sveglia lo stesso;
## - alla fine qualita_provata è vera e scelta_automatica è il preset scelto; nelle opzioni «scelto in automatico: …»;
## - una scelta a mano (anche prima della prova) resta del giocatore: la prova non si rifà e la scritta sparisce;
## - la misura vera finisce in pochi secondi; chi ha già le impostazioni (senza la chiave) non fa la prova.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_qualita_automatica.gd

var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	check(bool(Grafica.PREDEFINITI["qualita_provata"]), "chi ha già le impostazioni (senza la chiave) non rifà la prova")

	# 1) le scelte, con la misura finta
	Grafica.profilo_nuovo = true
	var casi := [
		[{"alto": true, "ultra": true}, "ultra", ["alto", "ultra"]],
		[{"alto": true, "ultra": false}, "alto", ["alto", "ultra"]],
		[{"alto": false, "medio": true}, "medio", ["alto", "alto", "alto"]],
		[{"alto": false, "medio": false}, "medio", ["alto", "alto", "alto"]],
	]
	for c in casi:
		var esito: Dictionary = c[0]
		Grafica.applica_preset("alto")
		Grafica.valori["qualita_provata"] = false
		var q := QualitaAutomatica.avvia(get_tree())
		q.misura_finta = func(p: String) -> bool: return bool(esito.get(p, false))
		var scelto: String = await q.finita
		var provati := (q.esiti as Array).map(func(e): return e[0])
		check(scelto == c[1] and String(Grafica.valore("preset")) == c[1], "fluidi %s: scelto %s (%s)" % [str(esito), scelto, c[1]])
		check(provati == c[2], "provati in ordine %s (%s)" % [str(provati), str(c[2])])
		check(bool(Grafica.valore("qualita_provata")) and String(Grafica.valore("scelta_automatica")) == c[1], "la prova è segnata come fatta, col preset scelto")
		check(int(Grafica.valore("nebbia")) >= 1, "la nebbia resta volumetrica")
	# (preset e gradino a cui diventa fluido -> preset e scala che restano, e se lo dice)
	var din := Grafica.risoluzione_dinamica
	din.set_process(false)
	for c in [
			[true, "alto", {"alto": 2}, "alto", 0.77, "profilo nuovo: meglio l'alto a 0,77 che il medio intero"],
			[false, "alto", {"alto": 0}, "alto", 1.0, "chi giocava sull'alto e ci sta: resta com'è, senza salire da solo"],
			[false, "alto", {"alto": 3}, "alto", 0.67, "chi giocava sull'alto e ci sta solo a 0,67: resta sull'alto"],
			[false, "ultra", {"ultra": 3}, "ultra", 0.67, "lo stesso con l'ultra"],
			[false, "ultra", {"alto": 0}, "alto", 1.0, "l'ultra non ci sta neanche a 0,67: scende all'alto"],
			[false, "alto", {}, "medio", 0.85, "l'alto non ci sta neanche a 0,67: scende al medio"]]:
		Grafica.profilo_nuovo = c[0]
		Grafica.applica_preset(c[1])
		Grafica.valori["qualita_provata"] = false
		var q := QualitaAutomatica.avvia(get_tree())
		q.misura_finta = func(p: String, g: int) -> bool: return (c[2] as Dictionary).has(p) and g >= int(c[2][p])
		await q.finita
		await _frames(2)
		var avviso := get_tree().root.get_node_or_null(^"AvvisoQualita") as AvvisoQualita
		check(String(Grafica.valore("preset")) == c[3] and is_equal_approx(float(Grafica.in_uso("scala_rendering")), c[4]),
				"%s (%s a %.2f, provati %s)" % [c[5], Grafica.valore("preset"), Grafica.in_uso("scala_rendering"), q.esiti if is_instance_valid(q) else ""])
		check((avviso != null) == (not c[0] and c[1] != c[3]), "%s" % ("lo dice" if avviso else "niente da dire"))
		if avviso:
			avviso.set_process(false)
			avviso.passo(0.5, true)
			avviso.passo(0.1, false)
			avviso.passo(0.6, true)
			check(String(Grafica.valore("preset")) == c[3], "il tasto appena toccato non cambia niente")
			avviso.passo(0.6, true)
			check(String(Grafica.valore("preset")) == c[1] and String(Grafica.valore("scelta_automatica")) == "", "tenuto premuto torna com'era, ed è una sua scelta")
			await _frames(2)
			check(get_tree().root.get_node_or_null(^"AvvisoQualita") == null, "e l'avviso se ne va")
	var solo := AvvisoQualita.nuovo("ultra", "alto")
	get_tree().root.add_child(solo)
	solo.set_process(false)
	Grafica.applica_preset("alto")
	for i in 150:
		solo.passo(0.1, false)
		if solo.is_queued_for_deletion():
			break
	check(solo.is_queued_for_deletion() and String(Grafica.valore("preset")) == "alto", "se nessuno lo tocca se ne va da solo, e non cambia niente")
	Grafica.imposta("risoluzione_dinamica", false)
	Grafica.applica_preset("alto")
	Grafica.valori["qualita_provata"] = false
	var senza := QualitaAutomatica.avvia(get_tree())
	senza.misura_finta = func(_p: String, g: int) -> bool: return g > 0
	await senza.finita
	check(String(Grafica.valore("preset")) == "medio" and Grafica.riduzione.is_empty(), "con la risoluzione dinamica spenta non si riduce: si scende di preset")
	Grafica.imposta("risoluzione_dinamica", true)
	Grafica.profilo_nuovo = true
	Grafica.applica_preset("medio")
	Grafica.prova_automatica = false
	Grafica.valori["scelta_automatica"] = "medio"
	check(not Grafica.prova_automatica, "finita la prova i cambi tornano del giocatore")

	# 2) le opzioni: «scelto in automatico: …», poi una scelta a mano
	var menu: CanvasLayer = load("res://addons/grafica/menu_opzioni.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(3)
	var scritta := menu.find_child("SceltoInAutomatico", true, false) as Label
	check(scritta != null and scritta.visible and scritta.text == "scelto in automatico: Medio", "nelle opzioni: %s" % (scritta.text if scritta else "-"))
	Grafica.applica_preset("alto")
	await _frames(2)
	check(scritta != null and not scritta.visible, "cambiato a mano: la scritta sparisce")
	check(String(Grafica.valore("scelta_automatica")) == "" and bool(Grafica.valore("qualita_provata")), "cambiato a mano: la scelta è del giocatore")
	TranslationServer.set_locale("en")
	Grafica.valori["scelta_automatica"] = "alto"
	Grafica.impostazione_cambiata.emit("preset", "alto")
	await _frames(2)
	check(scritta != null and scritta.visible and scritta.text == "chosen automatically: High", "in inglese: %s" % (scritta.text if scritta else "-"))
	TranslationServer.set_locale("it")
	menu.queue_free()

	# 3) una scelta a mano prima della prova (dal titolo): niente prova
	Grafica.valori["qualita_provata"] = false
	Grafica.imposta("ombre", 1)
	check(bool(Grafica.valore("qualita_provata")), "un'opzione della qualità cambiata a mano prima della prova: la prova non si fa")
	Grafica.valori["qualita_provata"] = false
	Grafica.applica_preset("basso")
	check(bool(Grafica.valore("qualita_provata")) and String(Grafica.valore("preset")) == "basso", "un preset scelto a mano prima della prova: resta quello")

	# 4) la misura vera (qui senza schermo): finisce in pochi secondi
	Grafica.applica_preset("alto")
	Grafica.valori["qualita_provata"] = false
	var t := Time.get_ticks_msec()
	var q := QualitaAutomatica.avvia(get_tree())
	var scelto: String = await q.finita
	var durata := (Time.get_ticks_msec() - t) / 1000.0
	check(scelto in ["medio", "alto", "ultra"] and durata < QualitaAutomatica.MASSIMO + 2.0, "misura vera: %s in %.1f s %s" % [scelto, durata, str(q.esiti)])
	check(not QualitaAutomatica.da_fare(), "nei test automatici la prova non parte da sola")

	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok   ", what)
	else:
		_failed += 1
		printerr("  FAIL ", what)
