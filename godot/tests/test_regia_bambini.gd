extends Node
## Test di quello che i bambini fanno quando non li guardi (RegiaBambini; visione «bambini e squalo», 9):
## 1. mai due presenze entro tre minuti; 2. il cubo sotto la doccia resta finché non lo si guarda, e sparisce solo a neon spento;
## 3. senza neon se ne va solo quando si guarda altrove; 4. i tubi rispondono tre volte a partita, e una partita nuova li azzera.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_regia_bambini.gd

var _ok := 0
var _ko := 0
var _p: Player


func check(c: bool, che: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", che)
	else:
		_ko += 1
		printerr("  FALLITO ", che)


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _guarda(dove: Vector3) -> void:
	_p.look_at_point(dove)
	_p.camera.global_transform = _p.get_aim_transform()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	_p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	scena.add_child(_p)
	_p.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.player = _p
	await _frames(3)
	_p.camera.make_current()

	print("Mai due presenze entro tre minuti")
	RegiaBambini.azzera()
	check(RegiaBambini.puo(10.0), "la prima può")
	RegiaBambini.segna(10.0)
	check(not RegiaBambini.puo(10.0 + 179.0), "dopo 179 s no")
	check(RegiaBambini.puo(10.0 + 180.0), "dopo 180 s sì")

	print("La doccia")
	RegiaBambini.azzera()
	var neon := OmniLight3D.new()
	scena.add_child(neon)
	neon.position = Vector3(0, 2.5, -5)
	var r := RegiaBambini.doccia(scena, Transform3D(Basis.IDENTITY, Vector3(0, 0, -6)), [neon])
	check(r != null and RegiaBambini.doccia(scena, Transform3D.IDENTITY, [neon]) == null, "c'è il cubo, e un secondo subito dopo no")
	_guarda(Vector3(0, 1.0, 10))
	await _frames(240)
	check(is_instance_valid(r) and r.bambino.visible, "finché non lo guardi resta lì")
	var fatti := {"visto": false, "al_buio": true, "via": false}
	r.visto.connect(func() -> void: fatti.visto = true)
	r.andato.connect(func() -> void: fatti.via = true)
	_guarda(r.bambino.punto_testa())
	for i in 120:
		await get_tree().process_frame
		if not is_instance_valid(r):
			break
		if not r.bambino.visible and neon.visible and not fatti.via:
			fatti.al_buio = false
	check(fatti.visto and fatti.via, "guardato, se ne va")
	check(fatti.al_buio, "e sparisce solo col neon spento")
	check(neon.visible, "poi il neon torna")

	print("Senza neon")
	RegiaBambini.azzera()
	r = RegiaBambini.doccia(scena, Transform3D(Basis.IDENTITY, Vector3(0, 0, -6)))
	await _frames(2)
	_guarda(r.bambino.punto_testa())
	await _frames(180)
	check(is_instance_valid(r) and r.bambino.visible, "sotto gli occhi non sparisce")
	_guarda(Vector3(0, 1.0, 10))
	await _frames(60)
	check(not is_instance_valid(r), "girato di là, non c'è più")

	print("I tubi")
	RegiaBambini.azzera()
	var volte := 0
	for i in 5:
		volte += 1 if RegiaBambini.tubi(Vector3.ZERO) else 0
	check(volte == 3, "rispondono tre volte (%d)" % volte)
	preload("res://scripts/game/stato_storia.gd").azzera()
	check(RegiaBambini.tubi(Vector3.ZERO), "e con una partita nuova di nuovo")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
