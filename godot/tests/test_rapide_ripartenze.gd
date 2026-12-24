extends Node
## Le rapide si salvano e ripartono: da ogni ripartenza lo stato salvato e riletto in una zona nuova è lo stesso (altezza del sole,
## pozze chiuse, traghetto, lezione), il giocatore sta in piedi, e gli ordini vanno da 81 a 87 lungo la strada.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_ripartenze.gd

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


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	p.set_physics_process(false)
	var a := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(a)
	await a.pronta
	p.set_physics_process(true)
	for k in a.specchi:
		(a.specchi[k] as AcquaDiLei).abilitata = false
	a.lezione.fatta = true
	a.traghetto.finito()
	var ordine := 0
	for q in RapideGioco.RIPARTENZE:
		check(q[0] > ordine, "ordine %d" % q[0])
		ordine = q[0]
		if q[0] == 86 or q[0] == 87:
			a.progresso = mini(a.progresso, 7)
		var c := a.get_node("Ripartenza%d" % q[0]) as Checkpoint
		p.teleport(c.get_spawn_transform().origin)
		for i in 25:
			await get_tree().physics_frame
		var su := Vector2(a.piedi().x - q[1].x, a.piedi().z - q[1].z).length() < 0.8 and absf(a.piedi().y - q[1].y) < 0.35
		check(p.is_on_floor() and su, "da %d si sta in piedi (%s)" % [q[0], a.piedi().snapped(Vector3.ONE * 0.1)])
	a.giro.fase = GiroRapide.Fase.FATTO
	a.gola.finita()
	await get_tree().physics_frame
	var s: Dictionary = JSON.parse_string(JSON.stringify(a.save_state()))
	a.queue_free()
	await get_tree().process_frame
	var b := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	r.add_child(b)
	b.load_state(s)
	await b.pronta
	await get_tree().physics_frame
	check(b.gola.chiuse() == 4, "le quattro pozze restano chiuse")
	check(b.traghetto.fase == TraghettoRapide.Fase.FINITO and b.lezione.fatta, "traghetto e lezione fatti")
	check(b.giro.fase == GiroRapide.Fase.FATTO and b.sole.notte > 0.3, "dopo il giro è notte, col sole a mezzo")
	print("TEST rapide ripartenze: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
