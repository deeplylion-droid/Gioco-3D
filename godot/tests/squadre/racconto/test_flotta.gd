extends Node
## La flotta prende i posti dei fogli della piscina e dei bimbi, uno sì e uno no: tutte con la prua a nord, e quella arancione al contrario. Dove si
## entra i fogli restano fogli. E la torta ha le candeline giuste, il muro le notti.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_flotta.gd

var _male := 0


func _ok(cond: bool, cosa: String) -> void:
	if not cond:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var sala := Node3D.new()
	add_child(sala)
	sala.add_child(DettagliSala.new())
	var f := (load("res://innesti/sala/30_racconto_flotta.tscn") as PackedScene).instantiate()
	sala.add_child(f)
	var tr: Array = f.barchette.get_meta(&"trasformazioni")
	print("barchette: %d per terra, %d in tutto, e una arancione" % [tr.size(), f._terra.size()])
	_ok(tr.size() > 12 and f._terra.size() > 45, "poche barchette: %d, %d" % [tr.size(), f._terra.size()])
	for t: Transform3D in tr:
		_ok((-t.basis.z).normalized().dot(Vector3(0, 0, -1)) > 0.97, "prua a nord")
		_ok(SalaDiPrima.oltre(t.origin), "una barca dove si entra: %s" % t.origin)
	_ok(f.barchette.visible and f.barchette.multimesh.visible_instance_count == tr.size(), "si vedono quelle e basta")
	_ok(not f.arancione.visible and (-f.arancione.transform.basis.z).normalized().dot(Vector3(0, 0, 1)) > 0.97, "l'arancione aspetta, al contrario")
	for i in range(1, 5):
		for n in sala.find_children("det_foglio_%d*" % i, "MultiMeshInstance3D", true, false):
			for t: Transform3D in n.get_meta(&"trasformazioni"):
				_ok(not SalaDiPrima.oltre(t.origin), "un foglio dove adesso c'è una barca: %s" % t.origin)
	var torta := TortaDiSale.nuova()
	add_child(torta)
	_ok((torta.get_node(^"Candeline") as MultiMeshInstance3D).multimesh.instance_count == NottiVere.candeline(), "candeline")
	var m := MuroNotti.nuovo()
	var g: Vector2 = (m.material_override as ShaderMaterial).get_shader_parameter(&"griglia")
	_ok(int(g.x) * int(g.y) * 5 >= NottiVere.quante(), "tutte le notti ci stanno")
	m.free()
	sala.queue_free()
	print("test_flotta: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)
