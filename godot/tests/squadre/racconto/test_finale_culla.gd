extends Node
## Il finale si finisce sempre, qualunque cosa si faccia; le mani del girotondo combaciano; l'ombra piccola resta in piedi.
## Uso: godot --headless --path godot --fixed-fps 30 --script res://tests/run.gd -- res://tests/squadre/racconto/test_finale_culla.gd

var _male := 0
var _fasi: Array[StringName] = []


func _ok(cond: bool, cosa: String) -> void:
	if not cond:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# intero, con chi si sdraia dopo 4 s
	var t := await _giro({}, 4.0)
	_ok(_fasi == FinaleCulla.FASI + ([&"fine"] as Array[StringName]), "tutte le fasi in ordine: %s" % str(_fasi))
	_ok(t < 110.0, "intero in %.0f s" % t)
	print("intero: %.1f s" % t)
	# spenta ogni riga che si può spegnere: si arriva in fondo lo stesso, e chi non si sdraia ci arriva entro 150 s
	var tutte := {}
	for f in FinaleCulla.SALTABILI:
		tutte[f] = true
	t = await _giro(tutte, 0.0)
	_ok(_fasi[-1] == &"fine" and t < 150.0, "nudo e senza sdraiarsi: %.0f s, %s" % [t, str(_fasi)])
	print("nudo, chi non si sdraia: %.1f s" % t)
	print("test_finale_culla: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)


func _giro(spente: Dictionary, da_solo: float) -> float:
	_fasi.clear()
	FinaleCulla.spente = spente
	var s := (load("res://scenes/racconto/finale_passo.tscn") as PackedScene).instantiate()
	add_child(s)
	var f: FinaleCulla = s.finale
	f.da_solo = da_solo
	f.fase_cambiata.connect(func(x: StringName): _fasi.append(x))
	var fine := [false]
	f.finito.connect(func(): fine[0] = true)
	var t := 0.0
	var visto := false
	while not fine[0] and t < 170.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if f.fase == &"girotondo" and f._tenuti > 0.99 and not visto:
			visto = true
			for i in 6:
				var a: Skeleton3D = f.attori[i].pose[0].get_skeleton() if not f.attori[i].pose.is_empty() else null
				_ok(a != null, "scheletro %d" % i)
			_mani(f)
		if f.fase == &"giu":
			_ok(f._ombra_piccola.visible, "l'ombra piccola resta in piedi")
	_ok(fine[0], "arriva in fondo (fase %s)" % f.fase)
	_ok(FotoNera.sviluppo() >= 1.0, "nel finale la foto è finita")
	s.queue_free()
	FinaleCulla.spente = {}
	await get_tree().process_frame
	await get_tree().process_frame
	return t


## Ogni mano arriva a meno di 9 cm dalla mano del vicino (coi corpi presi in prestito; 3 cm col coro).
func _mani(f: FinaleCulla) -> void:
	var punti: Array[Vector3] = []
	for a in f.attori:
		punti.append_array(a.pose[0].fatte)
	var unite := 0
	for i in punti.size():
		for j in range(i + 1, punti.size()):
			if i / 2 != j / 2 and punti[i].distance_to(punti[j]) < 0.09:
				unite += 1
	var vicine := []
	for i in punti.size():
		var m := INF
		for j in punti.size():
			if i / 2 != j / 2:
				m = minf(m, punti[i].distance_to(punti[j]))
		vicine.append(snappedf(m, 0.01))
	print("mani unite: ", unite, " su 5, distanze ", vicine)
	_ok(unite >= 5, "mani unite: %d su 5" % unite)
