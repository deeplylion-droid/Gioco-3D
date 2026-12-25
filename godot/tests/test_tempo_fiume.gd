extends Node
## Quanto dura il giro giusto del fiume, con le scene e la Galleria, per chi non tocca niente: meno di 130 s (Colazione 3 s e Bagnetto 5 s di sosta: senza, si spegnevano prima
## della fine). Le tappe si stampano. Lo squalo è spento, le paratie sono già girate.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_tempo_fiume.gd
const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(SCENA)
	for i in 5:
		await get_tree().physics_frame
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	var casa := get_tree().current_scene.get_node(^"Fiume")
	var fl: FiumeLento = casa.get(&"fiume")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	(fl.get_node(^"Paratia1") as ParatiaFiume).a_destra = false
	(fl.get_node(^"Paratia3") as ParatiaFiume).a_destra = false
	fl.squalo_attivo = false
	var fuori := [false]
	fl.uscito.connect(func() -> void: fuori[0] = true)
	fl.sali(GameState.player)
	var n := 0
	var prima := ""
	while not fuori[0] and n < 60 * 200:
		await get_tree().physics_frame
		n += 1
		var ora := "%s %s" % [fl.tratto.name if fl.tratto else &"-", fl.in_fermata()]
		if ora != prima:
			print("  %6.1f s  %s  metro %.1f" % [n / 60.0, ora, fl.s])
			prima = ora
	var ok: bool = fuori[0] and n < 60 * 130
	print("  %s il giro dura %.1f s" % ["ok  " if ok else "FAIL", n / 60.0])
	print("\nRISULTATO: %d controlli ok, %d falliti" % [int(ok), int(not ok)])
	get_tree().quit(0 if ok else 1)
