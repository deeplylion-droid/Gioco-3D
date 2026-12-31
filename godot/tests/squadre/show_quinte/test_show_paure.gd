extends Node
## Le due paure dei camerini e del teatro: lei che ti ruba l'ombra (segno B, una volta sola: dura il giusto, non ti prende, e alla fine è
## tutto al suo posto) e lo specchio (tu non ci sei mai; ti volti, resti fermo, e i costumi si aprono da soli, di là e di qua).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/show_quinte/test_show_paure.gd

var _ok := 0
var _no := 0
var zona: QuinteShow
var p: Player


func check(v: bool, cosa: String) -> void:
	if v:
		_ok += 1
	else:
		_no += 1
	print("  %s %s" % ["OK " if v else "NO ", cosa])


func _ready() -> void:
	_run.call_deferred()


func fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	r.name = "ProvaPaure"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as QuinteShow
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _sedia()
	await _ombra()
	await _specchio()
	print("RISULTATO: %d ok, %d no" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func _avanti(giro: float, s: float) -> void:
	p.set_look(giro, 0.0)
	Input.action_press(&"move_forward")
	await fisica(int(s * 60))
	Input.action_release(&"move_forward")


func _sedia() -> void:
	print("0. La sedia da grandi")
	zona.spettacolo = false
	zona.stato_recita = 2          # (non deve cominciare niente)
	var c := zona.sedia.global_position
	p.teleport(c + Vector3(0, 0.05, 1.6))
	await fisica(20)
	await _avanti(0.0, 2.0)
	check(p.global_position.z > c.z + 0.45, "non si attraversa (%.2f m)" % (p.global_position.z - c.z))
	zona._seduto(null)
	await fisica(30)
	check(zona._seduto_ora and zona._corpo_sedia.collision_layer == 0, "seduto, e la sedia non spinge")
	await _avanti(0.0, 1.5)
	check(p.global_position.z < c.z - 1.0 and not p.accovacciato_forzato, "ci si alza andando dritti (%.1f m)" % (c.z - p.global_position.z))
	check(zona._corpo_sedia.collision_layer != 0, "e la sedia torna solida")
	await _avanti(-PI * 0.5, 3.5)
	check(zona.to_local(p.global_position).x > 6.0, "e si va alla corsia (x %.1f)" % zona.to_local(p.global_position).x)
	zona.spettacolo = true


func _ombra() -> void:
	print("1. L'ombra rubata")
	var g := zona.regola
	var b := TeatroOmbre.passerella(OmbraEsca.SEGNI[1])
	p.teleport(zona.to_global(b) + Vector3(0, 0.05, 0))
	await fisica(20)
	zona.stato_recita = 2
	g.comincia(1)
	var t := 0
	var tolta := false
	var fuori_t := -1.0
	var su := false
	var mano := false
	await fisica(3)
	check(g.stato == OmbraEsca.Stato.RUBATA, "la prima volta sul segno B comincia la scena (%s)" % OmbraEsca.Stato.keys()[g.stato])
	while g.stato == OmbraEsca.Stato.RUBATA and t < 60 * 25:
		await get_tree().physics_frame
		t += 1
		mano = mano or (g.lei.presenza > 0.9 and g.lei.fondo < -5.0)
		tolta = tolta or g.corpo.via.length() > 8.0
		if g.acqua.fase == AcquaDiLei.Fase.ESCE and fuori_t < 0.0:
			fuori_t = t / 60.0
			check(g.lei.presenza <= 0.01, "quando esce dall'acqua non è più anche dietro il telo")
			check(tolta, "e la tua ombra non c'è")
		su = su or g.acqua.fase == AcquaDiLei.Fase.SU
	check(mano, "la mano enorme è comparsa")
	check(su, "lei si è alzata dalla fossa (a %.1f s)" % fuori_t)
	check(t / 60.0 > 9.0 and t / 60.0 < 16.5, "la scena dura %.1f s (fra 9 e 16,5)" % (t / 60.0))
	check(not GameState.is_dying and p.input_enabled, "non ti ha preso, e ti muovi")
	check(g.stato == OmbraEsca.Stato.SEGNO and g.segno == 1, "si torna al segno B")
	check(g.corpo.via == Vector3.ZERO and g.corpo.solleva == 0.0 and is_equal_approx(g.lei.fondo, LeiOmbra.Z), "l'ombra e lei al loro posto")
	await fisica(60 * 8)
	check(g.acqua.fase == AcquaDiLei.Fase.LONTANA and g.stato == OmbraEsca.Stato.SEGNO, "poi la luce dura quanto deve")
	g.comincia(1)
	await fisica(4)
	check(g.stato == OmbraEsca.Stato.SEGNO, "la seconda volta non succede")


func _specchio() -> void:
	print("2. Il riflesso")
	var s := zona.camerini.specchio
	p.teleport(Vector3(-37.0, 0.05, 41.0))
	p.look_at_point(Vector3(-36.6, 1.5, 39.0))
	s.accendi()
	await fisica(60 * 7)
	check(s._costumi.is_visible_in_tree(), "i costumi coprono la porta nascosta")
	check(s._passo == 1, "guardi: non ci sei, e non succede niente (%d)" % s._passo)
	check(s.find_children("*", "Skeleton3D", true, false).is_empty(), "nello specchio non c'è nessun corpo")
	p.look_at_point(Vector3(-37.0, 1.5, 44.0))
	await fisica(40)
	check(s._passo == 2, "ti volti")
	p.look_at_point(Vector3(-36.6, 1.5, 39.0))
	var mosse := 0.0
	var t := 0
	while s._passo != 4 and t < 60 * 15:
		await get_tree().physics_frame
		t += 1
		mosse = maxf(mosse, s._costumi.scosta)
	check(s._passo == 4, "torni a guardare e resti fermo: qualcuno passa, in %.1f s" % (t / 60.0))
	for i in 40:
		await get_tree().physics_frame
		mosse = maxf(mosse, s._costumi.scosta)
	check(mosse > 0.3, "e i costumi veri, dietro di te, si scostano (%.2f)" % mosse)
	await fisica(60 * 5)
	check(s._costumi.scosta < 0.3, "poi tornano chiusi")
	check(SpecchioGemello.VIVE.size() == SpecchioGemello.LAMPADINE / 2, "metà delle lampadine sono bruciate (%d vive)" % SpecchioGemello.VIVE.size())
