extends Node
## La lancia fuori dai piedi (LanciaRiposta), quando sei seduto, sdraiato o davanti a una scena:
## 1. scende col gesto della 0.6.1 al contrario, in mezzo secondo, e sparisce;
## 2. se spruzzi torna su da sola, spara, e poco dopo si riabbassa;
## 3. chi la teneva giù la lascia: torna alla posa di prima, identica, e il nodo che la muoveva non c'è più;
## 4. due che la tengono giù: torna quando la lasciano tutti e due;
## 5. posando lo zaino mentre è giù, e riprendendolo, è come se niente fosse;
## 6. il giocatore non ha mani, braccia, corpo né ombra.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/regole/test_lancia_riposta.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(40, 1, 40)
	b.add_child(c)
	b.position.y = -0.5
	r.add_child(b)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.position.y = 0.05
	await _passi(20)
	var z := p.water_pack
	z.set_equipped(true, false)
	z.set_tank_amount(20.0)
	await _passi(60)
	var ferma := z.view_model.transform

	print("1. Scende")
	LanciaRiposta.metti(p, &"prova")
	await _passi(18)
	check(z.view_model.visible and z.view_model.position.y < ferma.origin.y - 0.02 and not LanciaRiposta.via(p), "dopo tre decimi di secondo sta scendendo")
	await _passi(30)
	check(LanciaRiposta.via(p) and not z.view_model.visible, "poi non si vede più")

	print("2. Se spruzzi torna")
	Input.action_press(&"spray")
	await _passi(60)
	check(z.is_spraying and z.view_model.visible and not LanciaRiposta.via(p), "in un secondo è su e spara")
	Input.action_release(&"spray")
	await _passi(90)
	check(z.view_model.visible, "resta in mano un momento")
	await _passi(120)
	check(LanciaRiposta.via(p) and not z.view_model.visible, "e poi si riabbassa")

	print("3. Chi la teneva la lascia")
	LanciaRiposta.togli(p, &"prova")
	await _passi(90)
	check(z.view_model.visible and p.get_node_or_null(^"LanciaRiposta") == null, "è in mano, e nessuno la muove più")
	check(z.view_model.position.distance_to(ferma.origin) < 0.01, "nello stesso posto di prima (%.4f m)" % z.view_model.position.distance_to(ferma.origin))

	print("4. In due")
	LanciaRiposta.metti(p, &"uno")
	LanciaRiposta.metti(p, &"due")
	await _passi(60)
	LanciaRiposta.togli(p, &"uno")
	await _passi(60)
	check(LanciaRiposta.via(p), "uno la lascia: resta giù")
	LanciaRiposta.togli(p, &"due")
	await _passi(90)
	check(z.view_model.visible and p.get_node_or_null(^"LanciaRiposta") == null, "la lascia anche l'altro: torna")

	print("5. Lo zaino")
	LanciaRiposta.metti(p, &"prova")
	await _passi(60)
	z.set_equipped(false, false)
	await _passi(10)
	z.set_equipped(true, true)
	await _passi(90)
	check(z.view_model.visible and p.get_node_or_null(^"LanciaRiposta") == null, "posato e ripreso, la lancia c'è")

	print("6. Solo la lancia")
	var altro := []
	for n in p.find_children("*", "", true, false):
		var nome := String(n.name).to_lower()
		if "mano" in nome or "mani" in nome or "bracci" in nome or "corpo" in nome or "ombra" in nome or "polso" in nome or "lanterna" in nome or "nastro" in nome or "palpebr" in nome:
			altro.append(p.get_path_to(n))
	check(altro.is_empty(), "niente mani, braccia, corpo, ombra, polso, nastro o lanterna %s" % [altro])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
