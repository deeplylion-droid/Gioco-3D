extends Node
## Chi fa ombra alla luna, gruppo per gruppo (OmbreFerme.STRATO_LUNA): triangoli, mesh, dove sta, il più pesante. Stampa e basta.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	OmbreFerme.attesa = 0.1
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	for i in 80:
		await get_tree().process_frame
	var l := get_tree().current_scene
	var c := {}
	for x: GeometryInstance3D in l.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree() or not (x.layers & OmbreFerme.STRATO_LUNA) or x.cast_shadow == 0:
			continue
		var p := String(l.get_path_to(x))
		var k := p.get_slice("/", 0) + "/" + p.get_slice("/", 1)
		var me: Mesh = x.mesh if x is MeshInstance3D else (x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null)
		var t := DietaSala._triangoli(me) if me is ArrayMesh else 0
		if x is MultiMeshInstance3D:
			t *= x.multimesh.instance_count
		var b := x.global_transform * x.get_aabb()
		if not c.has(k):
			c[k] = [0, 0, b, "", 0]
		c[k][0] += t
		c[k][1] += 1
		c[k][2] = (c[k][2] as AABB).merge(b)
		if t > c[k][4]:
			c[k][3] = p
			c[k][4] = t
	for x: GeometryInstance3D in l.find_children("*", "GeometryInstance3D", true, false):
		if x.cast_shadow != 0 and not (x.layers & 96) and (x.global_transform * x.get_aabb()).get_longest_axis_size() > 2.2 and not String(l.get_path_to(x)).get_slice("/", 0) in ["Interni", "Tecnici", "Risalita"]:
			var b := x.global_transform * x.get_aabb()
			print("Z fuori: ", l.get_path_to(x), " ", b.position.snappedf(0.1), " ", b.end.snappedf(0.1), " strati ", x.layers, " ombra ", x.cast_shadow, " vis ", x.is_visible_in_tree())
	var ks := c.keys()
	ks.sort_custom(func(a, b): return c[a][0] > c[b][0])
	for k in ks.slice(0, 16):
		print("Z %8d tri %4d mesh %-24s %s -> %s | %s %d" % [c[k][0], c[k][1], k, c[k][2].position.snappedf(0.1), c[k][2].end.snappedf(0.1), c[k][3], c[k][4]])
	get_tree().quit()
