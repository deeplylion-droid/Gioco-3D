extends Node
## A occhi chiusi, la parte a schermo (build di stupore, interfaccia 1; il motore è del regista, «Ti rimette a posto»): fra la
## morte e la ripartenza niente parole, in nessuna delle morti e in nessuna lingua, niente «Caricamento…», e lo schermo resta
## coperto finché gli occhi non si aprono. Il livello comincia a ricaricarsi mentre lei canta, non dopo cinque secondi. Tenere
## premuto salta, e l'anello si vede solo mentre si tiene. Muore e riparte davvero, nel livello di prova. Poi il velo di chi
## continua una partita (Dissolvenza).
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
	DeathSequence.risveglio_nei_test = true
	get_tree().change_scene_to_file(LIVELLO)
	for i in 600:
		await get_tree().process_frame
		if is_instance_valid(GameState.player) and not GameState.snapshot.is_empty():
			break
	for i in 90:
		await get_tree().process_frame       # (il primo checkpoint del livello)
	check(is_instance_valid(GameState.player), "il livello di prova c'è")
	var prima := await _muori(&"medusa", "it")
	check(prima.presa > 2.0 and prima.presa < 3.0, "la prima presa si vede tutta, poi si ricarica mentre canta (%.1f s)" % prima.presa)
	var seconda := await _muori(&"medusa", "en")
	check(seconda.presa < 1.3, "la seconda è breve (%.1f s)" % seconda.presa)
	GameState.snapshot["checkpoint"] = "altro"
	var caduta := await _muori(&"caduta", "en")
	GameState.snapshot["checkpoint"] = "altro ancora"
	var saltata := await _muori(&"medusa", "it", true)
	check(saltata.presa < 0.7, "tenendo premuto si salta (%.2f s)" % saltata.presa)
	check(saltata.anello and not prima.anello, "l'anello c'è solo mentre si tiene")
	for m in [prima, seconda, caduta, saltata]:
		check(m.parole.is_empty(), "%s: nessuna parola a schermo %s" % [m.causa, str(m.parole)])
		check(m.coperto, "%s: lo schermo resta coperto finché gli occhi non si aprono" % m.causa)

	print("Chi continua si sveglia")
	var d := Dissolvenza.di(get_tree())
	d.chiudi_occhi()
	for i in 20:
		await get_tree().process_frame
	check(d.opacita() > 0.99 and not Dissolvenza.schermo_libero(get_tree()), "a occhi chiusi lo schermo non è libero")
	d.apri_occhi(0.8)
	var su := []
	for i in 70:
		await get_tree().process_frame
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			su.append(d.opacita())
	check(su.min() < 0.2 and Dissolvenza.schermo_libero(get_tree()), "poi si aprono e il velo si toglie")
	var battiti := 0
	for i in range(1, su.size() - 1):
		if su[i] < su[i - 1] - 0.0001 and su[i + 1] > su[i] + 0.0001:
			battiti += 1
	check(battiti == 1, "con un battito in mezzo (%d)" % battiti)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _muori(causa: StringName, lingua: String, salta := false) -> Dictionary:
	TranslationServer.set_locale(lingua)
	print("Muore: %s (%s)" % [causa, lingua])
	var r := {"causa": causa, "parole": [], "coperto": true, "presa": 0.0, "anello": false}
	var vecchio := GameState.player
	var pronto := [false]
	GameState.player_respawned.connect(func(): pronto[0] = true, CONNECT_ONE_SHOT)
	GameState.kill_player(causa)
	var seq := GameState.get(&"_death_sequence") as DeathSequence
	var finita := [false]
	seq.finished.connect(func(_s): finita[0] = true, CONNECT_ONE_SHOT)
	if salta:
		Input.action_press(&"skip")
	var t := 0.0
	while t < 40.0 and is_instance_valid(seq):
		await get_tree().process_frame
		t += 1.0 / 60.0
		if not is_instance_valid(seq) or seq.is_queued_for_deletion():
			break
		if (seq.get(&"_anello") as Control).visible:
			r.anello = true
		if finita[0] and r.presa == 0.0:
			r.presa = t
			Input.action_release(&"skip")
		var occhi := seq.get(&"_palpebre") as Palpebre
		var nero := (seq.get(&"_black") as ColorRect).color.a
		if finita[0] and not pronto[0] and nero < 0.99 and not (occhi.visible and occhi.apertura < 0.01):
			r.coperto = false
		for n in get_tree().root.find_children("*", "Label", true, false):
			var l := n as Label
			if l.is_visible_in_tree() and l.text.strip_edges() != "" and _strato(l) >= 80 and _opaca(l) and not l.text in r.parole:
				r.parole.append(l.text)
	for i in 240:
		await get_tree().process_frame
		if GameState.player and GameState.player.input_enabled:
			break
	check(is_instance_valid(GameState.player) and GameState.player != vecchio and not GameState.is_dying and GameState.player.input_enabled, "è ripartito, e si muove")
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
