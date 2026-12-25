extends Node
## La volta che ti supera e ti aspetta davanti (MosseTunnel), e la seconda fuga senza canto. Il tunnel vero, il giocatore
## portato di corsa a 5,8 m/s. Colpita: torna alle spalle. Non colpita: ti prende. Una volta a partita, mai fra gli ostacoli.
##   godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/tunnel/test_mosse.gd
const STATO := preload("res://scripts/game/stato_tunnel.gd")
var _ok := 0
var _no := 0
var sala: SalaSottomarino
var pl: Player


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		printerr("  FALLITO ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _metti(s: float) -> void:
	pl.global_position = sala._al(sala.punto(s), sala.destra(s), Vector2(-3.9, sala.piano + 0.02))


func _vive(da: float, a: float) -> int:
	return sala._lampade.filter(func(l: Array) -> bool: return l[3] and float(l[0]) > da and float(l[0]) < a).size()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"morbidezza_spenta", true)
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(pl)
	GameState.player = pl
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	sala = SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	radice.add_child(sala)
	sala.costruisci()
	sala.attivo = true
	sala.battito = null
	STATO.fuori_vista = true
	var m := sala.mosse
	# dove può e dove no
	check(m.libero(272.0, 17.0) and m.libero(290.0, 17.0) and m.libero(356.0, 17.0) and not m.libero(255.0, 12.0) and not m.libero(305.0, 12.0) and not m.libero(395.0, 12.0), "solo dove la strada è libera")
	var prese := [0]
	sala.giocatore_preso.connect(func() -> void: prese[0] += 1)
	for colpita: bool in [true, false]:
		STATO.davanti_visto = false
		sala.finito = false
		var s := 272.0
		_metti(s)
		sala.riparti_da(s)
		sala._s_bersaglio = s
		sala.lei_s = s - 8.0
		check(sala.lei_tunnel.muta, "dopo la stazione non canta")
		var visti := {}
		var t := 0.0
		var gap_max := 0.0
		var lampade_prima := _vive(s + 5.0, s + 45.0)
		var minimo := INF
		var fatto := false
		while t < 26.0:
			var d := get_process_delta_time()
			t += d
			# (chi corre si ferma quando lei gli sbarra la strada)
			if not m.passo in [&"sale", &"aspetta", &"scatto", &"via"]:
				s += 5.8 * d
			_metti(s)
			if m.passo != &"" and not visti.has(m.passo):
				visti[m.passo] = t
				if m.passo == &"aspetta":
					gap_max = sala.lei_s - sala._s_bersaglio
					visti["vede"] = m.si_vede(sala._s_bersaglio, sala.lei_s, sala.to_local(pl.global_position))
					visti["guarda"] = sala.lei_tunnel.global_basis.z.dot(-sala.direzione(sala.lei_s))
			if m.passo == &"aspetta" and m._t > 2.2:
				visti["lampade"] = _vive(s + 5.0, s + 45.0)
			if m.passo == &"aspetta" and colpita and m._t > 2.3:
				sala.lei_tunnel.getto_in_faccia.emit()
			if m.passo in [&"sale", &"aspetta"]:
				minimo = minf(minimo, sala.lei_s - sala._s_bersaglio)
			if visti.has(&"tuffo") and m.passo == &"" and not fatto:
				fatto = true
				visti["fine"] = t
				break
			await get_tree().process_frame
		var come := "colpita" if colpita else "non colpita"
		check(visti.has(&"tuffo") and visti.has(&"luce") and visti.has(&"aspetta"), "%s: si tuffa, passa la luce, aspetta davanti" % come)
		check(gap_max >= 11.9 and gap_max <= 17.2 and minimo > 11.0, "%s: ti aspetta a %.0f m" % [come, gap_max])
		check(visti.get("vede", false), "%s: niente curva in mezzo, la vedi" % come)
		check(float(visti.get("guarda", 0.0)) > 0.8, "%s: girata verso di te" % come)
		check(lampade_prima >= 3 and int(visti.get("lampade", 99)) <= 1, "%s: le lampade davanti erano %d, ne restano %d" % [come, lampade_prima, visti.get("lampade", 99)])
		if colpita:
			check(prese[0] == 0 and sala.lei_stato == SalaSottomarino.Lei.INSEGUE and sala._s_bersaglio - sala.lei_s > 8.0, "colpita: torna alle tue spalle, a %.0f m" % (sala._s_bersaglio - sala.lei_s))
			check(_vive(s + 1.0, s + 40.0) >= 3, "colpita: le lampade davanti si riaccendono")
			check(not m.comincia(), "una volta sola a partita")
		else:
			check(prese[0] == 1, "non colpita: ti prende")
			check(float(visti.get(&"scatto", 0.0)) - float(visti.get(&"aspetta", 99.0)) >= MosseTunnel.FINESTRA - 0.1, "non colpita: la finestra è di %.1f s" % MosseTunnel.FINESTRA)
	GameState.is_dying = false
	sala.riparti_da(160.0)
	check(not sala.lei_tunnel.muta and is_equal_approx(sala.distanza_max, 18.0) and is_equal_approx(sala.avvicinamento, 15.0), "prima della stazione: canta, coi numeri di sempre")
	# la carica senza canto: le lampade fra lei e te si spengono
	STATO.davanti_visto = true
	var s2 := 300.0
	_metti(s2)
	sala.riparti_da(s2)
	sala._s_bersaglio = s2
	sala.lei_s = s2 - 8.0
	sala._rimetti_lampade(s2 - 30.0)
	sala._carica()
	for i in 80:
		_metti(s2)
		await get_tree().process_frame
	check(_vive(s2 - 30.0, s2 - 1.5) == 0 and _vive(s2, s2 + 30.0) >= 2, "la carica muta: buio fino a te, luce davanti")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
