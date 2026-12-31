extends "res://tests/analisi_costo.gd"
## Quali luci fanno rifare la luce rimbalzata dei VoxelGI a ogni fotogramma. Il motore (RendererSceneCull::render_probes) ricalcola tutto il
## volume, con tutte le sue luci, appena una di quelle dentro cambia energia, colore, posto, raggio, ombra o visibilità: basta un neon che
## sfarfalla. Per ogni volume: le luci dentro, in quanti fotogrammi si rifà, e per colpa di chi.
## Uso, senza schermo: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/chi_rifa_la_gi.gd <zona di analisi_costo> [fotogrammi]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	zona = a[1]
	var giri := int(a[2]) if a.size() > 2 else 120
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	seed(1)
	Grafica.applica_preset("alto")
	if has_node(^"/root/Nave"):
		get_node(^"/root/Nave").set(&"attiva", true)
	var viste := await _monta()
	if not viste.is_empty() and is_instance_valid(GameState.player):
		var v: Array = viste.values()[0]
		(GameState.player as Node3D).global_position = (v[0] as Vector3) - Vector3.UP * 1.6
	await _fotogrammi(90)
	process_priority = 1000000
	var volumi := []      # [volume, luci]
	for v: VoxelGI in get_tree().root.find_children("*", "VoxelGI", true, false):
		if not v.is_visible_in_tree():
			continue
		var b := v.global_transform * AABB(v.size * -0.5, v.size)
		var dentro := []
		for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
			if l.light_bake_mode == Light3D.BAKE_DYNAMIC and not l is DirectionalLight3D and b.intersects(l.global_transform * l.get_aabb()):
				dentro.append(l)
		volumi.append([v, dentro, 0, {}])
	var prima := {}
	for i in giri:
		await get_tree().process_frame
		for v: Array in volumi:
			var cambia := false
			for l: Light3D in v[1]:
				if not is_instance_valid(l):
					continue
				var k := [l.is_visible_in_tree(), l.light_energy, l.light_color, l.global_transform, l.light_indirect_energy, l.shadow_enabled,
						l.get_param(Light3D.PARAM_RANGE)]
				var id := "%d/%d" % [(v[0] as Object).get_instance_id(), l.get_instance_id()]
				if prima.has(id) and prima[id] != k and (k[0] or prima[id][0]):
					cambia = true
					var c: Array = v[3].get_or_add(l, [0, l.light_energy, l.light_energy, false])
					c[0] += 1
					c[1] = minf(c[1], l.light_energy)
					c[2] = maxf(c[2], l.light_energy)
					c[3] = c[3] or prima[id][3] != k[3]
				prima[id] = k
			v[2] += int(cambia)
	for v: Array in volumi:
		print("GI %s: %d luci accese su %d, si rifà in %d fotogrammi su %d" % [get_tree().root.get_path_to(v[0]),
				v[1].filter(func(l: Light3D) -> bool: return is_instance_valid(l) and l.is_visible_in_tree()).size(), v[1].size(), v[2], giri])
		var chi: Array = v[3].keys()
		chi.sort_custom(func(x: Light3D, y: Light3D) -> bool: return v[3][x][0] > v[3][y][0])
		for l: Light3D in chi.slice(0, 14):
			var c: Array = v[3][l]
			print("GI      %3d volte  %s  energia %.3f-%.3f, rimbalzo %.2f, raggio %.1f%s" % [c[0], get_tree().root.get_path_to(l), c[1], c[2],
					l.light_indirect_energy, l.get_param(Light3D.PARAM_RANGE), ", si muove" if c[3] else ""])
	get_tree().quit()
