extends Node
## Dove va il peso della sala: per ogni gruppo (due livelli sotto la radice) triangoli e superfici visibili, quanti fanno ombra,
## e le mesh più pesanti; poi le luci accese con l'ombra. Non è un test: stampa e basta.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/sala/conti_sala.gd [buio]

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 240:
		await get_tree().process_frame
	var l := get_tree().current_scene
	if "buio" in OS.get_cmdline_user_args():
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
		for i in 60:
			await get_tree().process_frame
	var gr := {}
	var uno := {}
	var cache := {}
	for n in l.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var volte := 1
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			volte = maxi((g as MultiMeshInstance3D).multimesh.visible_instance_count, 0)
			if (g as MultiMeshInstance3D).multimesh.visible_instance_count < 0:
				volte = (g as MultiMeshInstance3D).multimesh.instance_count
		if mesh == null:
			continue
		if not cache.has(mesh):
			var t := 0
			for s in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(s)
				var idx = a[Mesh.ARRAY_INDEX]
				var v = a[Mesh.ARRAY_VERTEX]
				t += ((idx as PackedInt32Array).size() if idx != null and not (idx as PackedInt32Array).is_empty() else (v as PackedVector3Array).size() if v != null else 0) / 3
			cache[mesh] = [t, mesh.get_surface_count()]
		var via := String(l.get_path_to(g)).split("/")
		var k := "/".join(via.slice(0, mini(3 if via[0] in ["Risalita", "Tecnici"] else 2, via.size())))
		var c: Array = gr.get(k, [0, 0, 0, 0])
		var tri: int = cache[mesh][0] * volte
		c[0] += tri
		c[1] += cache[mesh][1]
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			c[2] += tri
			c[3] += cache[mesh][1]
		gr[k] = c
		uno[String(l.get_path_to(g))] = [tri, volte, g.visibility_range_end, g.cast_shadow]
	var tot := [0, 0, 0, 0]
	var ks := gr.keys()
	ks.sort_custom(func(a, b): return gr[a][0] > gr[b][0])
	for k in ks:
		for i in 4:
			tot[i] += gr[k][i]
	print("CONTI totale: %d triangoli, %d superfici; fanno ombra %d triangoli, %d superfici" % tot)
	for k in ks.slice(0, 30):
		print("CONTI %8d tri %4d sup | ombra %8d %4d | %s" % (gr[k] + [k]))
	var ps := ks.duplicate()
	ps.sort_custom(func(a, b): return gr[a][1] > gr[b][1])
	print("CONTI -- per disegni: ", ", ".join(ps.slice(0, 12).map(func(k): return "%s %d" % [k, gr[k][1]])))
	var us := uno.keys()
	us.sort_custom(func(a, b): return uno[a][0] > uno[b][0])
	for k in us.slice(0, 40):
		print("MESH %8d x%d fino a %.0f m ombra %d %s" % [uno[k][0], uno[k][1], uno[k][2], uno[k][3], k])
	var luci := {}
	for n in l.find_children("*", "Light3D", true, false):
		var li := n as Light3D
		if li.is_visible_in_tree() and li.light_energy > 0.0:
			var k := String(l.get_path_to(li)).get_slice("/", 0) + "/" + String(l.get_path_to(li)).get_slice("/", 1)
			var c: Array = luci.get(k, [0, 0, []])
			c[0] += 1
			if li.shadow_enabled:
				c[1] += 1
				c[2].append(String(li.name))
			luci[k] = c
	for k in luci:
		print("LUCI %s: %d, con ombra %d %s" % [k, luci[k][0], luci[k][1], " ".join(luci[k][2]).left(200)])
	get_tree().quit()
