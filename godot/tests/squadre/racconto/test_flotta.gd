extends Node
## La flotta prende i posti dei fogli e li spegne: tutte con la prua a nord, una sola al contrario. E la torta ha le candeline giuste, il muro le notti.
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
	print("barchette: %d bianche e una arancione" % tr.size())
	_ok(tr.size() > 90, "poche barchette: %d" % tr.size())
	for t: Transform3D in tr:
		_ok((-t.basis.z).normalized().dot(Vector3(0, 0, -1)) > 0.97, "prua a nord")
	_ok((-f.arancione.transform.basis.z).normalized().dot(Vector3(0, 0, 1)) > 0.97, "l'arancione al contrario")
	for i in range(1, 5):
		for n in sala.find_children("det_foglio_%d*" % i, "MultiMeshInstance3D", true, false):
			_ok(not (n as Node3D).visible, "foglio spento")
	var torta := TortaDiSale.nuova()
	add_child(torta)
	_ok((torta.get_node(^"Candeline") as MultiMeshInstance3D).multimesh.instance_count == NottiVere.candeline(), "candeline")
	var m := MuroNotti.nuovo()
	var g: Vector2 = (m.material_override as ShaderMaterial).get_shader_parameter(&"griglia")
	_ok(int(g.x) * int(g.y) * 5 >= NottiVere.quante(), "tutte le notti ci stanno")
	m.free()
	sala.queue_free()
	await _una_torna()
	print("test_flotta: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)


## A piscina piena, al buio: l'arancione viene davanti agli stivali in una quarantina di secondi, non tocca le altre e aspetta.
func _una_torna() -> void:
	GameState.save_to_disk = false
	var liv := Node3D.new()
	add_child(liv)
	liv.add_child(DettagliSala.new())
	var gioco := Node3D.new()
	gioco.name = "Gioco"
	liv.add_child(gioco)
	var o := OrdineSala.new()
	o.name = "Ordine"
	o.attivo = false
	gioco.add_child(o)
	var fl := (load("res://innesti/sala/30_racconto_flotta.tscn") as PackedScene).instantiate()
	liv.add_child(fl)
	var terra := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(60, 0.2, 60)
	cs.position.y = -0.1
	terra.add_child(cs)
	liv.add_child(terra)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	p.position = Vector3(-7.6, 0.05, -2.0)
	liv.add_child(p)
	await get_tree().physics_frame
	o.acqua = MeshInstance3D.new()
	o.add_child(o.acqua)
	o.call(&"_vara_la_flotta")
	o.fatto = true
	var a: MeshInstance3D = fl.arancione
	var ferma := a.global_position
	for i in 30:
		await get_tree().physics_frame
	_ok(a.global_position.distance_to(ferma) < 0.01, "prima del blackout sta ferma")
	var arrivi := [0]
	fl.arrivata.connect(func(): arrivi[0] += 1)
	GameState.luci = GameState.Luci.BLACKOUT
	var secondi := 0.0
	var vicina := INF
	while arrivi[0] == 0 and secondi < 80.0:
		await get_tree().physics_frame
		secondi += get_physics_process_delta_time()
		for t: Transform3D in fl.barchette.get_meta(&"trasformazioni"):
			vicina = minf(vicina, Vector2(t.origin.x - a.global_position.x, t.origin.z - a.global_position.z).length())
	var riva := Vector2(a.global_position.x - p.global_position.x, a.global_position.z - p.global_position.z).length()
	print("viene in %.0f s, a %.2f m dagli stivali; la più vicina delle altre a %.2f m" % [secondi, riva, vicina])
	_ok(arrivi[0] == 1 and secondi > 34.0 and secondi < 60.0, "ci mette una quarantina di secondi")
	_ok(riva < 0.95, "tocca il bordo davanti agli stivali")
	_ok(vicina > 0.24, "non passa dentro le altre")
	var li := a.global_position
	p.teleport(Vector3(-7.6, 0.05, 3.0))
	for i in 120:
		await get_tree().physics_frame
	_ok(Vector2(a.global_position.x - li.x, a.global_position.z - li.z).length() < 0.02 and arrivi[0] == 1, "e aspetta lì")
	GameState.luci = GameState.Luci.values()[0]
	liv.queue_free()
