extends Node
## I disegni sui muri: quelli in bianco compaiono con l'acqua, quello a colori c'è sempre, tutti guardano fuori dal muro.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/racconto/test_segni_sui_muri.gd

var _male := 0


func _ok(c: bool, cosa: String) -> void:
	if not c:
		_male += 1
		printerr("NO  ", cosa)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for z in ["fiume", "torre"]:
		var s := (load("res://innesti/%s/30_racconto_disegni.tscn" % z) as PackedScene).instantiate()
		add_child(s)
		var muri: Array = s.MURI[StringName(z)]
		_ok(s.get_child_count() == muri.size(), "%s: tutti montati" % z)
		for i in muri.size():
			var n := s.get_child(i) as Node3D
			_ok(n.global_position.distance_to(muri[i][1]) < 0.001 and n.global_basis.z.dot(muri[i][2]) > 0.999, "%s: al suo posto, verso fuori" % n.name)
			var p := n as PastelloBianco
			if p == null:
				continue
			_ok(p.misura.x < p.quadro.x and p.misura.y < p.quadro.y, "%s: il disegno sta nel bagnato" % n.name)
			for k in 60:
				p.bagna(n.global_position + n.global_basis.x * randf_range(-0.5, 0.5) * p.quadro.x + Vector3.UP * randf_range(-0.4, 0.4) * p.quadro.y)
			await get_tree().process_frame
			await get_tree().process_frame
			_ok(p.visto, "%s: bagnato si legge" % n.name)
	print("test_segni_sui_muri: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)
