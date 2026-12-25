extends Node
## Le notti vere su date note, e gli asset del racconto al loro posto (contrassegni, disegni, targhette, orme).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_notti_vere.gd

var _male := 0


func _ok(cond: bool, cosa: String) -> void:
	if not cond:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var N := NottiVere
	#  data, notti, anni
	for r: Array in [[2026, 12, 24, 10726, 29], [2026, 12, 25, 10727, 29], [2027, 8, 11, 10956, 29], [2027, 8, 12, 10957, 30],
			[2028, 2, 29, 11158, 30], [2099, 12, 31, 37396, 102]]:
		var d := {"year": r[0], "month": r[1], "day": r[2]}
		_ok(N.quante(d) == r[3], "notti %s: %d invece di %d" % [d, N.quante(d), r[3]])
		_ok(N.anni(d) == r[4] and N.candeline(d) == r[4] + 5, "anni %s: %d" % [d, N.anni(d)])
	# orologi assurdi: vale il giorno della build
	for d: Dictionary in [{"year": 1970, "month": 1, "day": 1}, {"year": 1997, "month": 8, "day": 12}, {"year": 2150, "month": 5, "day": 3}]:
		_ok(N.quante(d) == 10726, "orologio assurdo %s" % d)
	_ok(N.quante() >= 10725 and N.quante() == N.quante(), "oggi")
	N.ferma({"year": 2026, "month": 12, "day": 25})
	_ok(N.quante() == 10727, "giorno fermato")
	N.ferma()
	_ok(N.scritto(10726, "it") == "10.726" and N.scritto(10726, "en") == "10,726" and N.scritto(999, "it") == "999", "numero scritto")

	_ok(Contrassegni.ID.size() == 8, "otto contrassegni")
	var visti := {}
	for id in Contrassegni.ID:
		visti[Contrassegni.uv(id)] = true
		var m := Contrassegni.segno(id)
		_ok(m.mesh != null and m.mesh.get_aabb().size.x > 0.119, "segno %s" % id)
		m.free()
	_ok(visti.size() == 8, "ognuno la sua cella")
	for nome: StringName in Contrassegni.DISEGNI:
		var s := Contrassegni.misura_disegno(nome)
		_ok(s.y > 0.4 and s.y < 1.5, "disegno %s: %s" % [nome, s])
	# la fila di orme: nel verso della camminata, un piede per volta, e alla fine uniti
	var radice := Node3D.new()
	add_child(radice)
	var o := Contrassegni.orme(radice, Vector3.ZERO, Vector3(3, 0, 0), true, true)
	_ok(o.size() == 10, "orme: %d" % o.size())
	for d in o:
		_ok((-d.basis.z).dot(Vector3.RIGHT) > 0.99 and d.basis.y.dot(Vector3.UP) > 0.99 and absf(d.size.z - 0.19) < 0.001, "orma nel verso giusto")
		_ok(d.texture_albedo != null and d.texture_orm != null, "orma con le texture")
		_ok(("_dx" in d.texture_albedo.resource_path) == (d.position.z > 0.0), "il destro sta a destra")
	_ok(absf(o[-1].position.x - o[-2].position.x) < 0.001 and o[-1].position.z * o[-2].position.z < 0.0, "a piedi uniti")
	radice.free()
	print("test_notti_vere: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)
