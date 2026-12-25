extends Node
## CI: {"nome": "Il pastello bianco: si legge solo bagnato, asciuga, lei lo cancella, si salva"}
## Il pastello bianco: invisibile da asciutto, si legge bagnato, sparisce, lei cancella quello letto con la sua acqua, si salva.
## (Il tempo del disegno si fa scorrere a mano.) headless: --script res://tests/run.gd -- res://tests/squadre/materiali/test_cera.gd

var _errori := 0


func _ready() -> void:
	_run.call_deferred()


func _v(ok: bool, testo: String) -> void:
	if not ok:
		_errori += 1
		printerr("ERRORE  ", testo)


func _getto(p: PastelloBianco, mix := {}) -> void:
	var hb: WaterHitbox = p.find_children("*", "WaterHitbox", true, false)[0]
	for y in [0.1, -0.1]:
		for x in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
			hb.receive_water(0.05, p.to_global(Vector3(x, y, 0)), Vector3.FORWARD, mix)


func _run() -> void:
	for f in DirAccess.get_files_at(PastelloBianco.CARTELLA):
		if f.ends_with(".png"):
			_v(PastelloBianco.texture(StringName(f.get_basename())) != null, "disegno " + f)
	var visti := []
	var p := PastelloBianco.metti(_radice(), &"bianco_otto", Vector3(0, 1.2, -3), Vector3(0, 0, 1))
	p.scoperto.connect(func(q: StringName) -> void: visti.append(q))
	_v(p.global_basis.z.dot(Vector3(0, 0, 1)) > 0.99, "guarda verso la stanza")
	_v(not p.is_processing(), "da asciutto non costa niente")
	_getto(p)
	_v(p.is_processing() and visti == [&"bianco_otto"], "bagnato: si legge")
	for i in 41:
		p._process(1.0)
	_v(p.is_processing(), "a 41 secondi finiscono gli ultimi bordi")
	for i in 5:
		p._process(1.0)
	_v(not p.is_processing() and p.stato == 0, "asciutto dopo 45 secondi, e intero")
	_getto(p)
	_v(visti.size() == 1, "scoperto una volta sola")
	for i in 50:
		p._process(1.0)
	_getto(p, WaterMix.pura(WaterMix.VIVA))
	_v(p.stato == 2, "con la sua acqua legge anche lei")
	var s := p.save_state()
	var q := PastelloBianco.metti(_radice(), &"il_cubo", Vector3(4, 1.2, -3), Vector3(1, 0, 0))
	q.load_state(s)
	_v(q.stato == 3 and q.visto, "dal checkpoint: lei ci e' gia' passata")
	for i in 50:
		p._process(1.0)
	await get_tree().create_timer(1.3).timeout
	_v(p.stato == 3, "nessuno guarda: cancellato")
	print("CERA: ", "TUTTO BENE" if _errori == 0 else "%d ERRORI" % _errori)
	get_tree().quit(1 if _errori else 0)


func _radice() -> Node3D:
	var r := get_node_or_null(^"R") as Node3D
	if r == null:
		r = Node3D.new()
		r.name = "R"
		add_child(r)
	return r
