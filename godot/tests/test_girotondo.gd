extends Node
## Test del girotondo del finale (visione «bambini e squalo», 5): sei bambini, le mani dei vicini si toccano, il cerchio è aperto dalla
## parte del giocatore, il foglio passa alla mano libera del cubo, l'ombra di lei compare solo alla fine, niente rosa.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_girotondo.gd

var _ok := 0
var _ko := 0


func check(c: bool, che: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", che)
	else:
		_ko += 1
		printerr("  FALLITO ", che)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	var g := Girotondo.new()
	g.ombra_di_lei = true
	get_tree().root.add_child(g)
	for i in 5:
		await get_tree().process_frame
	check(g.bambini.size() == 6, "sei bambini")
	var teste := {}
	for i in range(1, 5):
		teste[(g.bambini[i] as BambinoCoro).chi] = true
	check(teste.size() == 4, "i quattro del coro hanno quattro teste diverse")
	check((g.bambini[5].get_node(^"Firma") as FirmaLuce).accesa == 0.0, "l'agnellino non è rosa: qui la luce rosa vorrebbe dire lei")
	check(not g.lanterna.accesa and not g._lei.visible, "all'inizio è buio e l'ombra di lei non c'è")
	g.foglio = Node3D.new()
	g.punto_foglio().add_child(g.foglio)
	g.scena_intera(Vector3(0, 1.62, 0))
	await get_tree().create_timer(2.6).timeout
	check(g.lanterna.accesa and g.gesto_finito(), "la lanterna è accesa e il cubo porge il foglio")
	check(not g._lei.visible, "e lei ancora non c'è")
	await get_tree().create_timer(7.5).timeout
	var peggio := 0.0
	for i in 5:
		var a := Girotondo._punta(g.bambini[i], "LeftHand")
		var b := Girotondo._punta(g.bambini[i + 1], "RightHand")
		print("    mani %d-%d: %.3f m (%s)" % [i, i + 1, a.distance_to(b), str((b - a).snapped(Vector3.ONE * 0.001))])
		peggio = maxf(peggio, a.distance_to(b))
	check(peggio < 0.075, "tutti per mano (fra un palmo e l'altro al più %.3f m)" % peggio)
	var apertura := g.bambini[0].position.distance_to(g.bambini[5].position)
	var vicini := g.bambini[1].position.distance_to(g.bambini[2].position)
	check(apertura > vicini * 2.0 and g.bambini[0].position.z > g.bambini[2].position.z, "il cerchio è aperto verso di te: c'è posto (%.2f m)" % apertura)
	check(g.foglio.get_parent() is BoneAttachment3D and (g.foglio.get_parent() as BoneAttachment3D).bone_name == "RightHand", "il foglio è nella mano libera del cubo")
	check(g._lei.visible and g._apre > 0.99, "l'ombra di lei ha aperto le braccia")
	check(g.bambini[5]._player_anim[0].current_animation == &"zoccolo_teso", "e l'agnellino tende lo zoccolo")
	var mano := [false]
	g.la_mano.connect(func(): mano[0] = true)
	g.spegni(0.5)
	await get_tree().create_timer(1.0).timeout
	check(not g.lanterna.accesa and mano[0], "buio, e una mano prende la tua")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
