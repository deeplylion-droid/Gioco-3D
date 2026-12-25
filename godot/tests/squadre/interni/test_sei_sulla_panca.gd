extends Node
## I semi del racconto e i sei sulla panca (scripts/interni/semi_racconto.gd, sei_sulla_panca.gd), senza schermo.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/interni/test_sei_sulla_panca.gd

var level: Node3D
var p: Player
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, t: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", t)
	else:
		_no += 1
		printerr("  FALLITO ", t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	RollioInterni.fermo = 0.0
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _frames(5)
	level = get_tree().current_scene as Node3D
	p = GameState.player
	await _semi()
	await _sei()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


func _semi() -> void:
	print("I semi del racconto")
	var s := level.get_node_or_null(^"SemiRacconto") as SemiRacconto
	check(s != null, "ci sono")
	if s == null:
		return
	check(s.targhette >= 32, "una targhetta su ogni sportello (%d)" % s.targhette)
	check(s.omino != null, "l'omino sulla balena")
	var acqua := s.get_node_or_null(^"BagnaOmino") as WaterHitbox
	check(acqua != null, "si può bagnare")
	if s.omino and acqua:
		var y := s.omino.global_position.y
		acqua.water_hit.emit(0.2, Vector3.ZERO, Vector3.FORWARD)
		await _frames(30)
		check(not s.omino_giu, "due gocce non bastano")
		acqua.water_hit.emit(0.4, Vector3.ZERO, Vector3.FORWARD)
		await _frames(160)
		check(y - s.omino.global_position.y > 0.055, "bagnato scivola giù (%.3f m)" % (y - s.omino.global_position.y))
	check(s.get_node_or_null(^"FotoComodino") != null, "la foto sul comodino")
	check(not s.find_children("*", "PolaroidPhoto", true, false).size(), "la foto non è fra le sedici")
	check(s.braccioli != null and s.braccioli.visible, "i braccioli sul gancio")


func _sei() -> void:
	print("I sei sulla panca")
	var s := level.get_node_or_null(^"SeiSullaPanca") as SeiSullaPanca
	var semi := level.get_node_or_null(^"SemiRacconto") as SemiRacconto
	check(s != null and s.fase == SeiSullaPanca.Fase.VIA, "la panca è vuota")
	if s == null:
		return
	p.teleport(Vector3(10.2, 0, -8.6), 2.75, -0.2)
	await _frames(90)
	check(s.fase == SeiSullaPanca.Fase.VIA, "senza zaino non c'è nessuno")
	# davanti alla rastrelliera, lo zaino in spalla
	p.teleport(Vector3(13.4, 0, -8.5), -PI / 2.0, 0.0)
	await _frames(20)
	p.add_item(&"zaino_pompa")
	p.water_pack.equipped = true
	await _frames(20)
	check(s.fase == SeiSullaPanca.Fase.SEDUTI, "preso lo zaino, si sono seduti (non visti)")
	check(semi.braccioli.visible, "finché li guardi i braccioli ci sono")
	p.teleport(Vector3(12.6, 0, -8.5), PI / 2.0, 0.0)
	await _frames(20)
	check(not semi.braccioli.visible, "ti volti, e i braccioli non ci sono più")
	check(s.fase == SeiSullaPanca.Fase.SEDUTI, "dallo stanzino restano di schiena")
	p.teleport(Vector3(10.4, 0, -8.6), 2.75, -0.25)
	await _frames(30)
	check(s.fase == SeiSullaPanca.Fase.SEDUTI, "mezzo secondo: ancora fermi")
	await _frames(45)
	check(s.fase == SeiSullaPanca.Fase.GIRATI, "si girano")
	var neon := level.find_child("neon_spogliatoi_1_neon", true, false) as Neon
	check(neon != null and not neon.is_processing(), "il neon lo guidano loro")
	await _frames(78)
	check(neon.livello > 0.9, "il lampo in cui ti fissano (%.2f)" % neon.livello)
	var a: Array[float] = []
	for m in s._mat:
		a.append(absf(float(m.get_shader_parameter(&"gira"))))
	await _frames(110)
	check(a.min() > 0.0, "tutti e sei")
	check(s.fase == SeiSullaPanca.Fase.GIU, "gli asciugamani sono a terra, vuoti")
	check(neon.is_processing(), "il neon torna com'era")
	var d := s.save_state()
	check(bool(d["fatto"]), "si salva: non succede due volte")
