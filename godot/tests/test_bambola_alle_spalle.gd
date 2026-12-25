extends Node
## La bambola dell'atto I (jilly-mente): venti secondi di spalle vicino alla vasca e la ritrovi dalla tua parte; finché la
## guardi sta ferma; se insisti ti tocca, ti lascia e non uccide; una volta sola. Al largo, o in piscina, non succede niente.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_bambola_alle_spalle.gd

var _ok := 0
var _ko := 0
var _p: Player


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


func _sta(q: Vector3, verso: Vector3) -> void:
	_p.teleport(q)
	_p.look_at_point(verso)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	r.name = "Sala"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(60, 0.2, 60)
	suolo.add_child(cs)
	suolo.position.y = -0.1
	r.add_child(suolo)
	var v := Node3D.new()
	v.name = "Vasca"
	r.add_child(v)
	var m := MedusaAffacciata.new()
	m.name = "Medusa"
	m.model = LeiOblo.MODELLO
	v.add_child(m)
	m.position = Vector3(0, 0, 10.15)
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(_p)
	BambolaAlleSpalle.acceso = true
	var b := BambolaAlleSpalle.new()
	r.add_child(b)
	await _passi(5)
	var prima := m.global_transform
	var nord := Vector3(0, 0.05, 6.4)          # a un metro e mezzo dal bordo nord: lei guarda a sud

	_sta(Vector3(0, 0.05, -6.0), Vector3(0, 1.6, -30))
	await _passi(60 * 22)
	check(b.stato == BambolaAlleSpalle.Stato.FERMA, "al largo, di spalle: niente")
	_sta(nord, Vector3(0, 1.6, 10))
	await _passi(60 * 22)
	check(b.stato == BambolaAlleSpalle.Stato.FERMA, "vicino, ma la guardi: niente")
	_sta(nord, Vector3(0, 1.6, -30))
	await _passi(60 * 18)
	check(b.stato == BambolaAlleSpalle.Stato.FERMA, "di spalle da diciotto secondi: ancora niente")
	await _passi(60 * 3)
	var occhio := m.get_eye_position()
	check(b.stato == BambolaAlleSpalle.Stato.VOLTATA and occhio.z < 9.5, "ventuno: si è voltata dalla tua parte")
	print("  (l'occhio è a %.1f m da te)" % occhio.distance_to(_p.camera.global_position))
	await _passi(60 * 12)
	check(b.stato == BambolaAlleSpalle.Stato.VOLTATA, "finché non l'hai vista non ti tocca")
	_sta(nord, Vector3(0, 1.6, 10))
	var t0 := m.global_transform
	await _passi(60 * 6)
	check(b.stato == BambolaAlleSpalle.Stato.VISTA and m.global_transform == t0, "la guardi: è ferma")
	var toccato := [false]
	b.toccato.connect(func() -> void: toccato[0] = true)
	_sta(nord, Vector3(0, 1.6, -30))
	await _passi(60 * 10)
	check(toccato[0], "insisti: ti tocca")
	var n := 0
	var rollio := 0.0
	var salto := 0.0
	var qui := _p.camera.global_position
	while b.stato != BambolaAlleSpalle.Stato.FATTA and n < 400:
		await get_tree().process_frame
		n += 1
		rollio = maxf(rollio, absf(rad_to_deg(asin(clampf(_p.camera.global_basis.x.y, -1, 1)))))
		salto = maxf(salto, _p.camera.global_position.distance_to(qui))
		qui = _p.camera.global_position
	await _passi(5)
	check(b.stato == BambolaAlleSpalle.Stato.FATTA and not GameState.is_dying and _p.input_enabled, "e ti lascia: vivo, coi comandi")
	check(rollio < 1.0 and salto < 0.2, "la camera non rolla (%.1f gradi) e non salta (%.2f m)" % [rollio, salto])
	check(m.global_transform.is_equal_approx(prima), "la bambola è di nuovo al suo posto")
	_sta(nord, Vector3(0, 1.6, -30))
	await _passi(60 * 25)
	check(b.stato == BambolaAlleSpalle.Stato.FATTA and m.global_transform.is_equal_approx(prima), "una volta sola")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
