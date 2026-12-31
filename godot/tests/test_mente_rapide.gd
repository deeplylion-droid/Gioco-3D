extends Node
## Le rapide con la mente di lei (jilly-mente): la mappa copre tutte le acque e sono collegate; sull'asciutto, in silenzio,
## non viene a tempo; un rumore la fa venire allo specchio vicino; dalle pozze svuotate non esce; una scena la tiene occupata.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_mente_rapide.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(z)
	if z.sole == null or z.giro == null:
		await z.pronta
	await _passi(5)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	var c := Lei.cervello
	print("La mappa")
	var id := c.di_zona(&"rapide")
	var acque := {}
	var senza := 0
	for i: StringName in id:
		acque[Lei._corpi[i].acqua] = true
		if (c.specchi[i].ripari as Array).is_empty():
			senza += 1
	check(acque.size() == z.specchi.size(), "%d specchi, tutte le %d acque" % [id.size(), z.specchi.size()])
	print("  (specchi senza un riparo entro 14 m: %d; ripari: %d)" % [senza, z.asciutti().size()])
	var possibili := id.filter(func(i: StringName) -> bool:
		return (c.specchi[i].ripari as Array).any(func(q: Vector3) -> bool: return c._posso_prendere(i, q)))
	check(possibili.size() > id.size() / 2, "da %d specchi su %d può uscire, col tempo di scappare" % [possibili.size(), id.size()])

	print("Il silenzio e il rumore")
	z.lezione.fatta = true
	# (l'asciutto più vicino a uno specchio della gola)
	var meta: StringName = &""
	var piedi := Vector3.ZERO
	var dm := INF
	for i: StringName in possibili:
		for q: Vector3 in c.specchi[i].ripari:
			var d := q.distance_to(c.specchi[i].posto)
			if d > 1.9 and d < dm and c._posso_prendere(i, q) and String(i).begins_with("rapide_D"):
				dm = d
				meta = i
				piedi = q
	check(meta != &"", "un posto asciutto accanto a %s (a %.1f m)" % [meta, dm])
	p.teleport(piedi + Vector3.UP * 0.1)
	await _passi(30)
	var usciti := 0
	for i in 60 * 20:
		await get_tree().physics_frame
		if AcquaDiLei.chi_la_usa() != null:
			usciti += 1
	check(usciti == 0, "venti secondi fermo e zitto sull'asciutto: non viene (%d)" % usciti)
	check(Lei._zona_di(p.global_position) == &"rapide", "la sua mente sa che sei nelle rapide")
	var ordini: Array[String] = []
	Lei.ordine.connect(func(o: Dictionary) -> void: ordini.append(String(o.verbo)))
	var venuta := false
	for i in 60 * 16:
		if i % 30 == 0:
			SensoDiLei.rumore(p.global_position, 0.9, &"passo", 20.0)
		await get_tree().physics_frame
		if AcquaDiLei.chi_la_usa() != null and AcquaDiLei.chi_la_usa().fase >= AcquaDiLei.Fase.ARRIVA:
			venuta = true
			break
	check(venuta, "fai rumore: viene %s" % [ordini])

	check(SensoDiLei.serve(), "nelle rapide l'orecchio è aperto")
	print("Le pozze svuotate e le scene")
	(z.specchi[&"S2" if z.specchi.has(&"S2") else z.specchi.keys()[-1]] as AcquaDiLei).abilitata = false
	await _passi(12)
	check(not c.chiusi.is_empty(), "una pozza vuota: di lì non sente e non esce")
	z._in_scena = true
	await _passi(3)
	check(Lei._occupato.has(&"rapide"), "durante una scena la mente aspetta")
	p.teleport(Vector3(0, 50, -200))
	await _passi(3)
	check(not Lei._occupato.has(&"rapide"), "fuori dalle rapide è di nuovo libera")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
