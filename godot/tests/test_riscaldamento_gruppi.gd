extends Node
## Il riscaldamento disegna i materiali a gruppi (RiscaldamentoShader.prossimo_gruppo): con fotogrammi finti da 5 ms i
## gruppi crescono fino a 8 e i fotogrammi scendono; da 60 ms resta uno per volta, come prima; in ogni caso ogni
## materiale si disegna una volta sola, e alla fine non resta niente. Senza schermo: non misura le pipeline.

const QUANTI := 60
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	var veloci := await _giro(5.0)
	var lenti := await _giro(60.0)
	var medi := await _giro(30.0)
	var intanto := await _giro(5.0, true)
	RiscaldamentoShader.ms_finti_test = -1.0
	# a lotti da 24: 1+2+...+6+3 (7 gruppi), 8+8+8 (3), 8+4 (2): 12 gruppi da 4 fotogrammi
	check(veloci[0] == 48, "a 5 ms: %d fotogrammi per %d materiali (48)" % [veloci[0], QUANTI])
	check(veloci[1] == RiscaldamentoShader.GRUPPO_MASSIMO, "a 5 ms: al più %d insieme (8)" % veloci[1])
	check(lenti[0] == QUANTI * 4 and lenti[1] == 1, "a 60 ms: uno per volta, %d fotogrammi (%d)" % [lenti[0], QUANTI * 4])
	check(medi[1] == 1, "a 30 ms: il gruppo non cresce")
	check(intanto[1] == RiscaldamentoShader.LOTTO_MENTRE_CARICA, "finché si legge la sala %d per volta, anche su un PC veloce: non le passa davanti nei thread" % intanto[1])
	check(RiscaldamentoShader.prossimo_gruppo(8, 41.0) == 1, "un fotogramma lento e si torna a uno")
	check(RiscaldamentoShader.prossimo_gruppo(5, 30.0) == 5, "fra 20 e 40 ms il gruppo resta com'è")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


## [fotogrammi, il gruppo più grande visto]. [param si_legge]: la sala non è ancora letta.
func _giro(ms: float, si_legge := false) -> Array:
	RiscaldamentoShader.ms_finti_test = ms
	RiscaldamentoShader.col_tetto = si_legge
	var r := RiscaldamentoShader.new()
	add_child(r)
	while not r.concluso:
		await get_tree().process_frame
	var sv := SubViewport.new()
	r.add_child(sv)
	var luci: Array = []
	for i in 3:
		luci.append(OmniLight3D.new())
		sv.add_child(luci[i])
	r._luci.assign(luci)
	var mat: Array[Material] = []
	for i in QUANTI:
		mat.append(StandardMaterial3D.new())
	r._materiali = mat
	r.fatti = 0
	var visti := {}
	var massimo := [0]
	sv.child_entered_tree.connect(func(n: Node) -> void:
		if n is MeshInstance3D:
			var m := (n as MeshInstance3D).material_override
			visti[m] = int(visti.get(m, 0)) + 1)
	# (il lotto intero sta nella scena, ma si vede un gruppo per volta)
	var guarda := func() -> void:
		massimo[0] = maxi(massimo[0], sv.find_children("*", "MeshInstance3D", false, false).filter(
				func(q: Node) -> bool: return not q.is_queued_for_deletion() and (q as MeshInstance3D).visible).size())
	get_tree().process_frame.connect(guarda)
	var f0 := Engine.get_process_frames()
	await r._disegna_materiali(sv, SphereMesh.new())
	get_tree().process_frame.disconnect(guarda)
	var f := Engine.get_process_frames() - f0
	check(visti.size() == QUANTI and visti.values().max() == 1 and r.fatti == QUANTI, "a %.0f ms: %d materiali su %d, una volta sola" % [ms, visti.size(), QUANTI])
	await get_tree().process_frame
	check(sv.find_children("*", "MeshInstance3D", false, false).is_empty(), "a %.0f ms: alla fine non resta niente" % ms)
	r.queue_free()
	RiscaldamentoShader.col_tetto = true
	return [f, massimo[0]]
