extends Node
## Il riscaldamento prepara i materiali nei thread, a lotti, senza disegnarli (RiscaldamentoShader._prepara_materiali): ognuno passa una volta
## sola, finché si legge la sala uno per volta, dopo [constant RiscaldamentoShader.LOTTO] insieme, e alla fine non resta niente. Senza schermo:
## non misura le pipeline.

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
	var svelto := await _giro(false)
	check(svelto[1] == RiscaldamentoShader.LOTTO, "a sala pronta %d per volta (%d)" % [svelto[1], RiscaldamentoShader.LOTTO])
	check(svelto[0] <= 30, "%d materiali in %d fotogrammi (al più 30; fino alla 0.8.2 almeno 48, disegnandoli)" % [QUANTI, svelto[0]])
	var intanto := await _giro(true)
	check(intanto[1] == RiscaldamentoShader.LOTTO_MENTRE_CARICA, "finché si legge la sala %d per volta: non le passa davanti nei thread" % intanto[1])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


## [fotogrammi, il lotto più grande visto]. [param si_legge]: la sala non è ancora letta.
func _giro(si_legge: bool) -> Array:
	RiscaldamentoShader.col_tetto = false
	RiscaldamentoShader.finge_lettura = si_legge
	var r := RiscaldamentoShader.new()
	add_child(r)
	while not r.concluso:
		await get_tree().process_frame
	var sv := SubViewport.new()
	r.add_child(sv)
	r._camera_prova = Camera3D.new()
	sv.add_child(r._camera_prova)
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
	var guarda := func() -> void:
		massimo[0] = maxi(massimo[0], sv.find_children("*", "MeshInstance3D", false, false).filter(
				func(q: Node) -> bool: return not q.is_queued_for_deletion()).size())
	get_tree().process_frame.connect(guarda)
	var f0 := Engine.get_process_frames()
	await r._prepara_materiali(sv, SphereMesh.new())
	get_tree().process_frame.disconnect(guarda)
	var f := Engine.get_process_frames() - f0
	check(visti.size() == QUANTI and visti.values().max() == 1 and r.fatti == QUANTI, "%d materiali su %d, una volta sola" % [visti.size(), QUANTI])
	await get_tree().process_frame
	check(sv.find_children("*", "MeshInstance3D", false, false).is_empty(), "alla fine non resta niente")
	r.queue_free()
	RiscaldamentoShader.col_tetto = true
	RiscaldamentoShader.finge_lettura = false
	return [f, massimo[0]]
