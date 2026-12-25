extends Node
## Quanto pesa la vasca dello show: triangoli e mesh per pezzo, luci, e quanto dura ogni fotogramma della costruzione a pezzi.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/show/conti_vasca.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	var v := (load("res://scenes/show/vasca_show.tscn") as PackedScene).instantiate() as VascaShow
	v.costruzione_a_pezzi = true
	v.aspetta_giocatore = true
	add_child(v)
	var fatto := [false]
	(func():
		await v.costruisci_a_pezzi()
		fatto[0] = true).call()
	var tempi := []
	var prima := Time.get_ticks_usec()
	while not fatto[0]:
		var figli := v.get_child_count()
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		tempi.append("%.0f ms (%s)" % [(ora - prima) / 1000.0, ", ".join(v.get_children().slice(figli).map(func(n): return String(n.name)).slice(0, 5))])
		prima = ora
	print("PEZZI:\n  ", "\n  ".join(tempi))
	var tot := 0
	var righe := []
	for c in v.get_children():
		var n := 0
		var q := 0
		var voci := {}
		for m in [c] + c.find_children("*", "GeometryInstance3D", true, false):
			var t := 0
			if m is MeshInstance3D and m.mesh:
				t = m.mesh.get_faces().size() / 3
			elif m is MultiMeshInstance3D and m.multimesh and m.multimesh.mesh:
				t = m.multimesh.mesh.get_faces().size() / 3 * m.multimesh.instance_count
			if t > 0:
				q += 1
				n += t
				voci[String(m.name)] = voci.get(String(m.name), 0) + t
		tot += n
		var nomi := voci.keys()
		nomi.sort_custom(func(a, b): return voci[a] > voci[b])
		if n > 3000:
			righe.append([n, "%s: %d triangoli in %d mesh (%s)" % [c.name, n, q, ", ".join(nomi.slice(0, 5).map(func(k): return "%s %d" % [k, voci[k]]))]])
	righe.sort_custom(func(a, b): return a[0] > b[0])
	for r in righe:
		print("  ", r[1])
	print("TOTALE %d triangoli, %d luci" % [tot, v.find_children("*", "Light3D", true, false).size()])
	get_tree().quit()
