extends Node
## Gli eventi delle zone dopo la sala: ogni zona da sola, col giocatore dentro. Il punto c'è, parte, muove quello che deve e mai sotto gli occhi.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_regia_zone.gd [zona]

const ZONE := {
	"fiume": ["res://scenes/risalita/fiume.tscn", [&"fiume_teste", &"fiume_festa", &"fiume_scatolone"]],
	"infermeria": ["res://scenes/risalita/infermeria.tscn", [&"infermeria_attesa", &"infermeria_giostrina", &"infermeria_cavallo"]],
	"pozze": ["res://scenes/risalita/stanza_pozze.tscn", [&"pozze_cerchi"]],
	"rapide": ["res://scenes/rapide/rapide.tscn", [&"rapide_ciabattine"]],
	"torre": ["res://scenes/sala/torre/sala_torre.tscn", [&"torre_pallone"]],
}
var _ok := 0
var _no := 0
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	var arg := OS.get_cmdline_user_args()
	for nome: String in ZONE:
		if arg.size() > 1 and arg[1] != nome:
			continue
		print(nome)
		var radice := Node3D.new()
		get_tree().root.add_child(radice)
		get_tree().current_scene = radice
		var casa := (load(ZONE[nome][0]) as PackedScene).instantiate() as Node3D
		radice.add_child(casa)
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		radice.add_child(g)
		g.set_physics_process(false)
		g.camera.make_current()
		await _passi(420)
		if casa is RapideGioco:
			(casa as RapideGioco).progresso = 4
		Regista.attivo = true
		Regista.azzera()
		var ci := {}
		for n in Regista._punti:
			ci[(n as PuntoRegista).evento] = n
		for e in ZONE[nome][1]:
			check(ci.has(e), "%s c'è" % e)
			if ci.has(e):
				check(await Regista.prova(e), "%s parte" % e)
				await _passi(10)
		for d in [["fiume_teste", "Bagnetto/Pupazzo_turchese/Testa"], ["infermeria_attesa", "SalaAttesa/Posto1/Coniglio"]]:
			if not ci.has(StringName(d[0])):
				continue
			var p := ci[StringName(d[0])] as PuntoRegista
			var n := casa.get_node(NodePath(d[1])) as Node3D
			g.global_position = p.global_position + Vector3(3.2, 0.3, 2.0)
			g.look_at_point(p.global_position)
			await _passi(3)
			check(not p.pronto(2.0), "%s: guardandoli no" % d[0])
			g.look_at_point(g.global_position * 2.0 - p.global_position)
			await _passi(3)
			check(p.pronto(2.0), "%s: di spalle sì" % d[0])
			p.parti()
			var v := g.global_position - n.global_position
			var manca := absf(rad_to_deg(wrapf(atan2(v.x, v.z) - n.global_rotation.y, -PI, PI)))
			check(manca < 95.0, "%s: guardano dalla tua parte (mancano %d gradi)" % [d[0], int(manca)])
		await _passi(200)
		Regista.attivo = false
		radice.queue_free()
		await _passi(20)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


func _passi(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
