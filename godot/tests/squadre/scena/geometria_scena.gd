extends Node
## Tutti i triangoli delle zone di scena montate da sole: <file>.bin (float32 x 9) e <file>.json (nodo, da, quanti, visibile, scheletro). Serve a
## cercare i pezzi staccati dentro le mesh fuse, che il controllo di posizionamento non vede (il programma che li divide è del collaudo).
## Uso: ... --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/scena/geometria_scena.gd <file senza estensione>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var file: String = OS.get_cmdline_user_args()[1]
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	r.name = "Prova"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var q := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as Node3D
	q.name = "Quinte"
	q.position = QuinteShow.ORIGINE
	r.add_child(q)
	var zq := ZonaQuinte.new()
	ZonaQuinte.attivo = false
	zq.name = "ZonaQuinte"
	r.add_child(zq)
	var d := (load("res://tests/squadre/scena/prova_deposito.tscn") as PackedScene).instantiate() as Node3D
	d.name = "Deposito"
	r.add_child(d)
	var v := (load("res://scenes/show/livello_show.tscn") as PackedScene).instantiate() as Node3D
	v.name = "Livello"
	v.position = Vector3(0, 0, 400)      # (lontana: qui le zone non sono al posto loro nel gioco)
	r.add_child(v)
	var l := (load("res://tests/squadre/scena/prova_labirinto.tscn") as PackedScene).instantiate() as Node3D
	l.name = "Labirinto"
	l.position = Vector3(0, 0, -400)
	r.add_child(l)
	for i in 400:
		await get_tree().physics_frame
	var bin := FileAccess.open(file + ".bin", FileAccess.WRITE)
	var voci := []
	var da := 0
	for g: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var posti: Array = []
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			posti = [g.global_transform]
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for t: Transform3D in g.get_meta(&"trasformazioni", mm.get_meta(&"trasformazioni", [])):
				posti.append(g.global_transform * t)
			if posti.is_empty():
				print("GEOMETRIA: MultiMesh saltato ", r.get_path_to(g), " (", mm.instance_count, ")")
		if mesh == null or posti.is_empty():
			continue
		var facce := mesh.get_faces()
		if facce.is_empty():
			continue
		for t: Transform3D in posti:
			var w: PackedVector3Array = t * facce
			bin.store_buffer(w.to_byte_array())
			voci.append({"nodo": String(r.get_path_to(g)), "da": da, "n": w.size() / 3, "vis": g.is_visible_in_tree(),
					"scheletro": g is MeshInstance3D and (g as MeshInstance3D).skin != null})
			da += w.size() / 3
	bin.close()
	var f := FileAccess.open(file + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(voci))
	f.close()
	print("GEOMETRIA: %d mesh, %d triangoli in %s" % [voci.size(), da, file])
	Game.esci()
