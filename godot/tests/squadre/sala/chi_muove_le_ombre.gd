extends Node
## Una luce ferma ridisegna la sua ombra solo se dentro qualcosa si muove. Per ogni luce con ombra: chi si muove nel suo raggio
## (nodi spostati, scheletri animati, particelle, materiali col TIME nel vertice) e quanti triangoli rifà ogni volta.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/sala/chi_muove_le_ombre.gd [buio] [da=x,y,z]

var _shader := {}
var _tri := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	await _f(260)
	var l := get_tree().current_scene
	for a in OS.get_cmdline_user_args():
		if a.begins_with("da="):
			var v := a.trim_prefix("da=").split_floats(",")
			GameState.player.global_position = Vector3(v[0], v[1], v[2])
	if "buio" in OS.get_cmdline_user_args():
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _f(120)
	var tutti := l.find_children("*", "GeometryInstance3D", true, false).filter(func(n):
		return n.is_visible_in_tree() and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var prima := {}
	var volte := {}
	for n in tutti:
		prima[n] = _stato(n)
	for i in 40:
		await _f(1)
		for n in tutti:
			if not is_instance_valid(n) or not n.is_inside_tree():
				continue
			var s := _stato(n)
			if s != prima[n]:
				volte[n] = int(volte.get(n, 0)) + 1
				prima[n] = s
	for n in tutti:
		if is_instance_valid(n) and (n is GPUParticles3D or n is CPUParticles3D or _animato(n)):
			volte[n] = 99
	for x in l.find_children("*", "Light3D", true, false):
		var li := x as Light3D
		if not li.is_visible_in_tree() or not li.shadow_enabled or li.light_energy <= 0.0:
			continue
		var dentro := tutti.filter(func(n): return is_instance_valid(n) and n.is_inside_tree() and _tocca(li, n))
		var chi := dentro.filter(func(n): return volte.has(n))
		var t := 0
		for n in dentro:
			t += _triangoli(n)
		print("O %-48s r%.0f  %4d mesh %8d tri | si muovono: %s" % [String(l.get_path_to(li)).right(48), li.get_param(Light3D.PARAM_RANGE),
				dentro.size(), t, ", ".join(chi.slice(0, 7).map(func(n): return "%s×%d" % [String(l.get_path_to(n)).right(60), volte[n]]))])
	print("O -- tutti quelli che si muovono: ")
	for n in volte:
		if is_instance_valid(n):
			print("O    ×%d %7d tri %s" % [volte[n], _triangoli(n), l.get_path_to(n)])
	get_tree().quit()


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _stato(n: GeometryInstance3D) -> Array:
	var r := [n.global_transform]
	if n is MeshInstance3D and not (n as MeshInstance3D).skeleton.is_empty():
		var sk := n.get_node_or_null((n as MeshInstance3D).skeleton) as Skeleton3D
		if sk:
			for i in sk.get_bone_count():
				r.append(sk.get_bone_pose(i))
	return r


func _animato(n: GeometryInstance3D) -> bool:
	var mm := []
	if n.material_override:
		mm = [n.material_override]
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			mm.append((n as MeshInstance3D).get_active_material(i))
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
		var me := (n as MultiMeshInstance3D).multimesh.mesh
		for i in me.get_surface_count():
			mm.append(me.surface_get_material(i))
	return mm.any(func(m): return m is ShaderMaterial and m.shader and _tempo_nel_vertice(m.shader))


func _tempo_nel_vertice(s: Shader) -> bool:
	if not _shader.has(s):
		var c := s.code
		var i := c.find("void vertex")
		var f := c.find("void fragment")
		_shader[s] = i >= 0 and c.substr(i, (f - i) if f > i else -1).contains("TIME")
	return _shader[s]


func _tocca(li: Light3D, n: GeometryInstance3D) -> bool:
	if li is DirectionalLight3D:
		return true
	if (li.shadow_caster_mask & n.layers) == 0:
		return false
	var b := n.global_transform * n.get_aabb()
	var p := li.global_position
	return p.distance_to(p.clamp(b.position, b.end)) < li.get_param(Light3D.PARAM_RANGE)


func _triangoli(n: GeometryInstance3D) -> int:
	var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
	if m == null:
		return 0
	if not _tri.has(m):
		_tri[m] = DietaSala._triangoli(m) if m is ArrayMesh else m.get_faces().size() / 3
	return _tri[m] * (1 if n is MeshInstance3D else maxi(n.multimesh.instance_count, 0))
