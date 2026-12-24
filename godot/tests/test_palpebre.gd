extends Node
## A occhi chiusi (build di stupore, interfaccia 1): fra la morte e la ripartenza niente parole, in nessuna delle morti e in
## nessuna lingua; la luce è rosa se ti porta lei e turchese se ti riportano i bambini; la prima volta gli occhi restano
## chiusi almeno 2,2 s e si aprono due volte, dalla seconda si fa presto; i comandi tornano dopo la fessura; tenere premuto
## salta. Muore davvero e riparte davvero, nel livello di prova.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_palpebre.gd

const LIVELLO := "res://scenes/test/test_level.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Dissolvenza.palpebre = true
	get_tree().change_scene_to_file(LIVELLO)
	for i in 600:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and not GameState.snapshot.is_empty():
			break
	for i in 90:
		await get_tree().process_frame       # (il primo checkpoint del livello)
	check(is_instance_valid(GameState.player), "il livello di prova c'è")
	var prima := await _muori(&"medusa", "it")
	check(prima.luce == Dissolvenza.LUCI[&"lei"], "lei ti porta con la sua luce rosa")
	check(prima.chiusi >= 2.1 and prima.chiusi - maxf(prima.pronto, 1.65) < 0.75, "la prima volta occhi chiusi %.1f s, il mondo pronto a %.1f" % [prima.chiusi, prima.pronto])
	check(prima.volte == 2, "e si aprono due volte (%d)" % prima.volte)
	check(prima.comandi > 0.3 and prima.comandi < 0.6, "i comandi tornano %.2f s dopo la fessura" % prima.comandi)
	var seconda := await _muori(&"medusa", "en")
	check(seconda.chiusi - maxf(seconda.pronto, 0.4) < 0.1, "dalla seconda gli occhi si aprono appena il mondo c'è (%.1f s, pronto a %.1f)" % [seconda.chiusi, seconda.pronto])
	check(seconda.volte == 1, "e si aprono una volta sola")
	GameState.snapshot["checkpoint"] = "altro"
	var caduta := await _muori(&"caduta", "en")
	check(caduta.luce == Dissolvenza.LUCI[&"bambini"], "chi cade lo riportano i bambini, turchese")
	GameState.snapshot["checkpoint"] = "altro ancora"
	var saltata := await _muori(&"medusa", "it", true)
	check(saltata.presa < 0.7, "tenendo premuto si salta (%.2f s)" % saltata.presa)
	for m in [prima, seconda, caduta, saltata]:
		check(m.parole.is_empty(), "nessuna parola a schermo %s" % str(m.parole))
		check(m.coperto, "mai il livello a metà: lo schermo resta coperto dal nero alla fessura")

	print("Le attese lunghe")
	var d := Dissolvenza.di(get_tree())
	d.chiudi_occhi(&"lei")
	var accesa := 0
	for i in 60 * 9:
		await get_tree().process_frame
		if float(d.get(&"_forza")) > 0.5:
			accesa = maxi(accesa, i)
	check(accesa > 60 * 7, "dopo sette secondi la luce ripassa ancora")
	check(not Dissolvenza.schermo_libero(get_tree()), "per chi aspetta lo schermo non è libero")
	d.schiarisci(0.2)
	for i in 30:
		await get_tree().process_frame
	check(Dissolvenza.schermo_libero(get_tree()), "e una schiarita di sempre lo libera")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _muori(causa: StringName, lingua: String, salta := false) -> Dictionary:
	TranslationServer.set_locale(lingua)
	print("Muore: %s (%s)" % [causa, lingua])
	var r := {"parole": [], "coperto": true, "chiusi": 0.0, "volte": 0, "comandi": -1.0, "presa": 0.0, "luce": Color.BLACK, "pronto": -1.0}
	var vecchio := GameState.player
	GameState.kill_player(causa)
	if salta:
		Input.action_press(&"skip")
	var t := 0.0
	var pronto := [false]
	GameState.player_respawned.connect(func(): pronto[0] = true, CONNECT_ONE_SHOT)
	var fessura := -1.0
	var ultima := 0.0
	var sale := false
	var d: Dissolvenza = null
	while t < 20.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
		if pronto[0] and r.pronto < 0.0:
			r.pronto = t - r.presa
		if d == null:
			d = get_tree().root.get_node_or_null(^"Dissolvenza") as Dissolvenza
			if d:
				Input.action_release(&"skip")
				r.presa = t
				r.luce = (d.get(&"_mat") as ShaderMaterial).get_shader_parameter(&"luce")
		elif not is_instance_valid(d):
			break
		elif not d.is_queued_for_deletion():
			var a := float(d.get(&"_apertura"))
			if a > 0.0 and fessura < 0.0:
				fessura = t
				r.chiusi = t - r.presa
			if a > ultima + 0.0001 and not sale:
				sale = true
				r.volte += 1
			elif a < ultima - 0.0001:
				sale = false
			ultima = a
			if fessura < 0.0 and d.opacita() < 0.99:
				r.coperto = false
		if fessura >= 0.0 and r.comandi < 0.0 and is_instance_valid(GameState.player) and GameState.player.input_enabled:
			r.comandi = t - fessura
		for n in get_tree().root.find_children("*", "Label", true, false):
			var l := n as Label
			if l.is_visible_in_tree() and l.text.strip_edges() != "" and _strato(l) >= 80 and _opaca(l) and not l.text in r.parole:
				r.parole.append(l.text)
	for i in 40:
		await get_tree().process_frame
		if r.comandi < 0.0 and GameState.player.input_enabled:
			r.comandi = t - fessura + i / 60.0
	check(GameState.player != vecchio and not GameState.is_dying and GameState.player.input_enabled, "è ripartito, e si muove")
	return r


func _strato(n: Node) -> int:
	while n:
		if n is CanvasLayer:
			return (n as CanvasLayer).layer if (n as CanvasLayer).visible else -1
		n = n.get_parent()
	return 0


func _opaca(n: Node) -> bool:
	while n is CanvasItem:
		if (n as CanvasItem).modulate.a < 0.01:
			return false
		n = n.get_parent()
	return true
