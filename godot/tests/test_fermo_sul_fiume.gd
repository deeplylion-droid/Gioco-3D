extends Node
## Chi resta seduto sulla ciambella senza fare niente ha paura lo stesso: niente getto, niente sguardo, le paratie come sono. Sbaglia
## il bivio 1 e torna all'imbarco, un giro dopo l'altro. Per ogni giro si segnano gli arrivi dello squalo, i morsi e le soste davanti
## alle scene; in ogni giro ci vuole almeno un arrivo o un morso, e mai più di 35 s senza niente.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_fermo_sul_fiume.gd
const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
const GIRI := 3
const VUOTO_MASSIMO := 35.0
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok  " if c else "FAIL", cosa])


func _run() -> void:
	GameState.save_to_disk = false
	seed(7)
	get_tree().change_scene_to_file(SCENA)
	for i in 5:
		await get_tree().physics_frame
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	var casa := get_tree().current_scene.get_node(^"Fiume")
	var fl: FiumeLento = casa.get(&"fiume")
	var p := GameState.player
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	var st := {"t": 0.0, "ultimo": 0.0, "vuoto": 0.0, "paure": 0}
	var segna := func(che: String) -> void:
		st.vuoto = maxf(st.vuoto, st.t - st.ultimo)
		st.ultimo = st.t
		st.paure += 1
		print("    %6.1f s  %s (%s, metro %.0f)" % [st.t, che, fl.tratto.name, fl.s])
	casa.giostra.arrivi.comincia_arrivo.connect(func(come: int) -> void: segna.call("arrivo " + FiumeArrivi.Arrivo.keys()[come]))
	fl.morso_dallo_squalo.connect(func() -> void: segna.call("MORSO"))
	fl.fermata.connect(func(id: StringName, inizio: bool) -> void:
		if inizio:
			segna.call("scena " + id))
	var tornato := [0]
	fl.ricominciato.connect(func() -> void: tornato[0] += 1)
	fl.sali(p)
	var prima := 0
	for giro in GIRI:
		var paure0: int = st.paure
		var da: float = st.t
		while tornato[0] == prima and st.t - da < 200.0 and fl.a_bordo():
			await get_tree().physics_frame
			st.t += 1.0 / 60.0
		prima = tornato[0]
		check(st.paure - paure0 >= 1, "giro %d (%.0f s): %d cose che fanno paura" % [giro + 1, st.t - da, st.paure - paure0])
	st.vuoto = maxf(st.vuoto, st.t - st.ultimo)
	check(st.vuoto <= VUOTO_MASSIMO, "mai più di %.0f s senza niente (%.0f)" % [VUOTO_MASSIMO, st.vuoto])
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
