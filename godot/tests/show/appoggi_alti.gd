extends Node
## Gli appoggi in alto (campane, fari, sipario): quanto il capo di ogni pezzo entra nel pieno del suo sostegno, in centimetri.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/show/appoggi_alti.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	var v := (load("res://scenes/show/vasca_show.tscn") as PackedScene).instantiate() as VascaShow
	add_child(v)
	while not v.pronta:
		await get_tree().process_frame
	var peggio := INF
	# campane: la trave del boccascena comincia a z -13.9; fari: il traliccio a y 8.40; sipario: tubo (z -12.75, raggio 7 cm) e boccascena (z -13.3)
	for m: MeshInstance3D in v.find_children("Staffa*", "MeshInstance3D", true, false):
		var b := v.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
		var e := INF
		if String(m.name).begins_with("StaffaTromba"):
			continue   # (sta in basso, sulle casse)
		if String(m.name).begins_with("StaffaSipario"):
			e = b.end.z - (-12.75 - 0.07)
		elif String(m.get_parent().name).begins_with("Campane"):
			e = b.end.z - (-13.9)
		else:
			e = b.end.y - 8.40
		peggio = minf(peggio, e)
		print("%s %s entra di %.2f cm" % [m.get_parent().name, m.name, e * 100.0])
	# l'orecchia: dentro la trave in altezza (da y 7.2) e in profondità (da z -13.3), e dentro la sua staffa in tutte le direzioni
	for m: MeshInstance3D in v.find_children("OrecchiaSipario*", "MeshInstance3D", true, false):
		var inv := v.global_transform.affine_inverse()
		var b := inv * m.global_transform * m.mesh.get_aabb()
		var st := m.get_parent().get_node(String(m.name).replace("Orecchia", "Staffa")) as MeshInstance3D
		var i := b.intersection(inv * st.global_transform * st.mesh.get_aabb()).size
		var e := minf(minf(b.end.y - 7.2, -13.3 - b.position.z), minf(i.x, minf(i.y, i.z)))
		peggio = minf(peggio, e)
		print("%s entra di %.2f cm" % [m.name, e * 100.0])
	for t: MeshInstance3D in v.find_children("Testa*", "MeshInstance3D", true, false):
		var g := t.get_parent().get_node_or_null("Gancio") as MeshInstance3D
		if g:
			var e := (t.position.y + 0.035) - (g.position.y - 0.16)
			peggio = minf(peggio, e)
			print("%s: il gancio entra nella testa di %.2f cm" % [t.get_parent().name, e * 100.0])
	print("RISULTATO: il meno infilato %.2f cm" % (peggio * 100.0))
	get_tree().quit(0 if peggio >= 0.0 else 1)
