extends Node
## Quanti triangoli ha ogni pezzo delle quinte (e della stanza gemella): i trenta più pesanti. Non è un test.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/show_quinte/conta_triangoli.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var z := (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate() as QuinteShow
	get_tree().root.add_child(z)
	await get_tree().process_frame
	var v := []
	for n in z.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var k := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			k = (n as MultiMeshInstance3D).multimesh.instance_count
		if m:
			v.append([m.get_faces().size() / 3 * k, String(z.get_path_to(n)), k])
	v.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in 45:
		print("%7d  x%d  %s" % [v[i][0], v[i][2], v[i][1]])
	print("bilancio ", Bilancio.misura(z))
	get_tree().quit()
