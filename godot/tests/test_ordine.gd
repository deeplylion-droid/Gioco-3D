extends Node
## Ha riordinato (OrdineSala, docs/visione/reparti/sala.md, 6 e 8), nella sala vera: prima c'è disordine (metà cartacce, la
## flotta con una barca che va dalla parte opposta), dopo il blackout nemmeno un foglio, sei sdrai accatastati e uno al suo posto,
## la palma in piedi, la piscina piena in cui non si entra; tornando a prima del blackout torna tutto com'era.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ordine.gd

const LEVEL := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	_ok += 1 if c else 0
	_ko += 0 if c else 1
	print("  ok  " if c else "  FALLITO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Engine.set_meta(&"precarica_torre_spento", true)
	OrdineSala.gioco = true
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player):
			break
	await _fisica(30)
	var level := get_tree().current_scene
	var o := level.get_node(^"Gioco/Ordine") as OrdineSala
	var cielo := level.get_node(^"CieloSala") as CieloSala
	var p := GameState.player as Player
	var cartacce := o._dettagli(OrdineSala.CARTACCE)
	var quante := 0
	for g in cartacce:
		quante += (g as MultiMeshInstance3D).multimesh.instance_count if g is MultiMeshInstance3D else 1
	check(quante > 120 and quante < 220, "prima: metà delle cartacce (%d)" % quante)
	var flotta := level.find_child("Flotta", true, false) as MultiMeshInstance3D
	check(flotta != null and flotta.get_meta(&"trasformazioni").all(func(t: Transform3D) -> bool: return t.origin.y > -2.6), "la flotta è per terra (e sul fondo della piscina vuota)")
	# (i fogli del kit di dettagli li ha già spenti la flotta: devono tornare com'erano, non accesi)
	var visibili := cartacce.map(func(g: Node3D) -> bool: return g.visible)
	var sdraio := level.find_child("ogg_lettino_plastica_25", true, false) as Node3D
	var dove := sdraio.global_position
	var fermo := (level.find_child("ogg_lettino_plastica_22", true, false) as Node3D).global_position
	var palma := cielo.palma_caduta.global_transform
	check(palma.basis.y.normalized().dot(Vector3.UP) < 0.3, "una palma è caduta")

	o.piena = true      # (spenta nel gioco: l'acqua che torna è quella vera di RicordoSala; il piano resta provato qui)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(10)
	check(o.fatto and cartacce.all(func(g: Node3D) -> bool: return not g.visible), "dopo: per terra nemmeno un foglio")
	var su := 0
	for n in OrdineSala.SDRAI:
		var s := level.find_child(n, true, false) as Node3D
		su += 1 if Vector2(s.global_position.x, s.global_position.z).distance_to(Vector2(OrdineSala.CATASTA.x, OrdineSala.CATASTA.z)) < 0.8 else 0
	check(su == 6, "sei sdrai contro la porta (%d)" % su)
	check((level.find_child("ogg_lettino_plastica_22", true, false) as Node3D).global_position == fermo, "uno resta al suo posto")
	check(cielo.palma_caduta.global_basis.y.normalized().dot(Vector3.UP) > 0.99, "la palma è in piedi")
	check(flotta.get_meta(&"trasformazioni").all(func(t: Transform3D) -> bool: return absf(t.origin.x) < 7.0 and t.origin.y < 0.0 and t.origin.z < 5.0), "la flotta galleggia nella piscina")
	p.teleport(Vector3(-8.6, 0.05, -4.0))
	p.rotation.y = -PI / 2.0
	await _fisica(5)
	Input.action_press(&"move_forward")
	await _fisica(120)
	Input.action_release(&"move_forward")
	check(p.global_position.y > -0.1, "nella piscina piena non si entra (y %.2f, x %.2f)" % [p.global_position.y, p.global_position.x])

	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	await _fisica(5)
	check(not o.fatto and sdraio.global_position.distance_to(dove) < 0.001 and cartacce.map(func(g: Node3D) -> bool: return g.visible) == visibili
			and cielo.palma_caduta.global_transform.is_equal_approx(palma), "ripartendo da prima, tutto com'era")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
