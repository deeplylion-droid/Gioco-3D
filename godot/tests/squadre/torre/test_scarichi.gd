extends Node
## CI: {"nome": "Torre: gli scarichi, il battito sotto il prossimo salto e la mano nelle vasche"}
## Per ognuna delle cinque vasche: lo scarico c'è, è staffato e non sta dove si cammina o si salta; il battito sale alla vasca
## sotto il prossimo salto, resta, torna giù; chi cade e risale subito è salvo, chi aspetta viene preso.

var _ko := 0
var torre: SalaTorre
var p: Player
var sc: ScarichiTorre


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	# (una torre nuova per ogni vasca, come nel gioco dopo una presa: la sala si ricarica)
	for k in 5:
		await _torre_nuova()
		if k == 0:
			ok(sc != null and sc.vasche.size() == 5, "cinque scarichi")
			var staffe: int = (sc.get_node("StaffeScarichi").get_meta(&"trasformazioni") as Array).size()
			var metri := 0.0
			for v in sc.vasche:
				metri += float(v["lungo"])
			ok(staffe >= metri / 4.0, "%d staffe per %.0f m" % [staffe, metri])
		await _vasca(k)
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


func _torre_nuova() -> void:
	if torre:
		p.free()
		torre.free()
		await get_tree().physics_frame
	torre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.oblo_lei = false
	torre.crea_luci = false
	torre.set(&"inseguimento_scena", null)
	add_child(torre)
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	GameState.luci = GameState.Luci.BLACKOUT
	for i in 5:
		await get_tree().physics_frame
	sc = torre.scarichi_torre


func _vasca(k: int) -> void:
	var cp: Dictionary = torre.dati["raccolta"][k]
	var livello := float(cp["livello"])
	# in piedi alla quota della pedana: il battito sale fin sotto
	var ped := Vector3.ZERO
	for q: Array in torre.dati["pedane"]:
		if absf(float(q[4]) - livello) < 0.1:
			ped = Vector3((q[0] + q[2]) / 2.0, livello + 0.05, -(q[1] + q[3]) / 2.0)
	if ped == Vector3.ZERO:
		ped = SalaTorre.b([float(cp["scala"]["x"]), float(cp["scala"]["y"]), livello + 0.05])
	p.set_physics_process(false)
	p.global_position = torre.global_transform * ped
	var t := 0.0
	while t < 22.0 and not (sc.stato == ScarichiTorre.Stato.STA and sc.vasca == k):
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(sc.stato == ScarichiTorre.Stato.STA and sc.vasca == k, "vasca %d: il battito arriva sotto il salto in %.1f s" % [k, t])
	t = 0.0
	while t < 8.0 and sc.stato == ScarichiTorre.Stato.STA:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(t > 3.5 and t < 4.5, "vasca %d: resta %.1f s e se ne va" % [k, t])
	# caduto: chi risale entro tre secondi e mezzo è salvo, chi resta no
	for resta in [false, true]:
		GameState.is_dying = false
		var a: AcquaDiLei = sc.vasche[k]["acqua"]
		var rett: Rect2 = sc.vasche[k]["rett"]
		p.set_physics_process(true)
		p.teleport(Vector3(rett.get_center().x, float(sc.vasche[k]["fondo"]) + 0.1, rett.get_center().y))
		var chiamata := false
		t = 0.0
		while t < 9.0 and not GameState.is_dying:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			chiamata = chiamata or a.fase != AcquaDiLei.Fase.LONTANA
			if not resta and t > 3.5:
				p.set_physics_process(false)
				p.global_position = torre.global_transform * ped
		if resta:
			ok(GameState.is_dying, "vasca %d: chi resta viene preso (dopo %.1f s, fase %d)" % [k, t, a.fase])
		else:
			ok(chiamata and not GameState.is_dying, "vasca %d: chi risale è salvo (chiamata %s)" % [k, chiamata])
		if resta:
			for s in GameState.get_children():
				if s is DeathSequence:
					s.free()
			GameState.is_dying = false
			return
		t = 0.0
		while t < 30.0 and a.fase != AcquaDiLei.Fase.LONTANA:
			await get_tree().physics_frame
			t += 1.0 / 60.0
